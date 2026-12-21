using System.Collections.Concurrent;
using System.Text;
using System.Text.Json;
using Microsoft.Extensions.Options;
using Bite.Application.Interfaces;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Responses;

namespace Bite.API.Middleware;

public sealed class CorrelationIdMiddleware
{
    private readonly RequestDelegate _next;

    public CorrelationIdMiddleware(RequestDelegate next) => _next = next;

    public async Task InvokeAsync(HttpContext context)
    {
        var correlationId = context.Request.Headers[AppConstants.CorrelationIdHeader].FirstOrDefault();
        if (string.IsNullOrWhiteSpace(correlationId) || correlationId.Length > 64)
        {
            correlationId = Guid.NewGuid().ToString("N");
        }

        context.TraceIdentifier = correlationId;
        context.Items[AppConstants.CorrelationIdHeader] = correlationId;
        context.Response.OnStarting(() =>
        {
            context.Response.Headers[AppConstants.CorrelationIdHeader] = correlationId;
            return Task.CompletedTask;
        });

        await _next(context);
    }
}

public sealed class SecurityHeadersMiddleware
{
    private readonly RequestDelegate _next;

    public SecurityHeadersMiddleware(RequestDelegate next) => _next = next;

    public async Task InvokeAsync(HttpContext context)
    {
        context.Response.OnStarting(() =>
        {
            var h = context.Response.Headers;
            h.Remove("Server");
            h.Remove("X-Powered-By");
            h["X-Content-Type-Options"] = "nosniff";
            h["X-Frame-Options"] = "DENY";
            h["Referrer-Policy"] = "no-referrer";
            h["Cache-Control"] = "no-store, no-cache, must-revalidate, private";
            h["Pragma"] = "no-cache";
            h["Expires"] = "0";
            return Task.CompletedTask;
        });

        await _next(context);
    }
}

public sealed class GlobalExceptionMiddleware
{
    private static readonly JsonSerializerOptions JsonOptions = new() { PropertyNamingPolicy = JsonNamingPolicy.CamelCase };
    private readonly RequestDelegate _next;
    private readonly ILogger<GlobalExceptionMiddleware> _logger;
    private readonly IHostEnvironment _env;

    public GlobalExceptionMiddleware(RequestDelegate next, ILogger<GlobalExceptionMiddleware> logger, IHostEnvironment env)
    {
        _next = next;
        _logger = logger;
        _env = env;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await _next(context);
        }
        catch (OperationCanceledException) when (context.RequestAborted.IsCancellationRequested)
        {
            if (!context.Response.HasStarted)
            {
                context.Response.StatusCode = 499;
            }
        }
        catch (Exception ex)
        {
            var correlationId = context.TraceIdentifier;
            _logger.LogError(ex, "Unhandled API exception. CorrelationId={CorrelationId} Path={Path}", correlationId, context.Request.Path);

            if (context.Response.HasStarted)
            {
                throw;
            }

            context.Response.Clear();
            context.Response.StatusCode = StatusCodes.Status500InternalServerError;
            context.Response.ContentType = "application/json; charset=utf-8";

            var message = _env.IsDevelopment()
                ? $"Internal error: {ex.Message}"
                : "An unexpected error occurred while processing your request. Please quote the correlation ID if contacting support.";

            var payload = ApiResponse.Fail(message, ErrorCodes.InternalError, correlationId: correlationId);
            await context.Response.WriteAsync(JsonSerializer.Serialize(payload, JsonOptions));
        }
    }
}

/// <summary>
/// Authenticates service-to-service calls from Bite.Web using HMAC-SHA512 signatures,
/// timestamp replay protection, nonce deduplication, and optional AES-256-GCM body decryption.
/// </summary>
public sealed class ServiceRequestAuthMiddleware
{
    private static readonly ConcurrentDictionary<string, DateTimeOffset> SeenNonces = new(StringComparer.Ordinal);
    private static readonly JsonSerializerOptions JsonOptions = new() { PropertyNamingPolicy = JsonNamingPolicy.CamelCase };

    private readonly RequestDelegate _next;
    private readonly ILogger<ServiceRequestAuthMiddleware> _logger;

    public ServiceRequestAuthMiddleware(RequestDelegate next, ILogger<ServiceRequestAuthMiddleware> logger)
    {
        _next = next;
        _logger = logger;
    }

    public async Task InvokeAsync(
        HttpContext context,
        IOptions<EncryptionSettings> encryptionOptions,
        IHmacSigner hmacSigner,
        IAesGcmProtector aesProtector)
    {
        var path = context.Request.Path.Value ?? string.Empty;
        if (!path.StartsWith("/api/", StringComparison.OrdinalIgnoreCase))
        {
            await _next(context);
            return;
        }

        // Strict no-query-string enforcement at the API boundary
        if (context.Request.QueryString.HasValue && context.Request.QueryString.Value!.Length > 1)
        {
            await WriteJsonErrorAsync(context, StatusCodes.Status400BadRequest,
                "Query string parameters are not allowed. Pass parameters in the request body or route segment.",
                ErrorCodes.ValidationFailed);
            return;
        }

        var settings = encryptionOptions.Value;
        if (!settings.RequireServiceSignature)
        {
            await _next(context);
            return;
        }

        var timestampRaw = context.Request.Headers[AppConstants.ServiceTimestampHeader].FirstOrDefault();
        var nonce = context.Request.Headers[AppConstants.ServiceNonceHeader].FirstOrDefault();
        var signature = context.Request.Headers[AppConstants.ServiceSignatureHeader].FirstOrDefault();

        if (string.IsNullOrWhiteSpace(timestampRaw) || string.IsNullOrWhiteSpace(nonce) || string.IsNullOrWhiteSpace(signature)
            || !long.TryParse(timestampRaw, out var unixSeconds))
        {
            await WriteJsonErrorAsync(context, StatusCodes.Status401Unauthorized, "Missing service authentication headers.", ErrorCodes.ServiceAuthFailed);
            return;
        }

        var now = DateTimeOffset.UtcNow;
        var windowSeconds = Math.Max(30, settings.ServiceSignatureReplayWindowSeconds);
        if (Math.Abs(now.ToUnixTimeSeconds() - unixSeconds) > windowSeconds)
        {
            await WriteJsonErrorAsync(context, StatusCodes.Status401Unauthorized, "Service request timestamp is outside the allowed window.", ErrorCodes.ServiceAuthFailed);
            return;
        }

        SweepNonces(now);
        if (!SeenNonces.TryAdd(nonce, now.AddSeconds(windowSeconds)))
        {
            await WriteJsonErrorAsync(context, StatusCodes.Status401Unauthorized, "Replay request detected.", ErrorCodes.ServiceAuthFailed);
            return;
        }

        context.Request.EnableBuffering();
        string rawBody;
        using (var reader = new StreamReader(context.Request.Body, Encoding.UTF8, leaveOpen: true))
        {
            rawBody = await reader.ReadToEndAsync(context.RequestAborted);
            context.Request.Body.Position = 0;
        }

        var bodyHash = hmacSigner.ComputeSha256Hex(rawBody);
        var canonical = $"{context.Request.Method.ToUpperInvariant()}|{path.ToLowerInvariant()}|{timestampRaw}|{nonce}|{bodyHash}";

        if (string.IsNullOrWhiteSpace(settings.ServiceHmacKey) || !hmacSigner.VerifySignature(settings.ServiceHmacKey, canonical, signature))
        {
            _logger.LogWarning("Service HMAC signature validation failed for {Path}. CorrelationId={CorrelationId}", path, context.TraceIdentifier);
            await WriteJsonErrorAsync(context, StatusCodes.Status401Unauthorized, "Invalid service signature.", ErrorCodes.ServiceAuthFailed);
            return;
        }

        // Optional authenticated AES-256-GCM payload decryption (never logs decrypted body)
        var isEncrypted = string.Equals(context.Request.Headers[AppConstants.ServiceEncryptedHeader].FirstOrDefault(), "true", StringComparison.OrdinalIgnoreCase);
        if (isEncrypted && !string.IsNullOrWhiteSpace(rawBody))
        {
            if (!aesProtector.IsConfigured)
            {
                await WriteJsonErrorAsync(context, StatusCodes.Status400BadRequest, "Payload encryption is not configured on the API server.", ErrorCodes.ServiceAuthFailed);
                return;
            }

            try
            {
                var wrapper = JsonSerializer.Deserialize<EncryptedEnvelope>(rawBody, JsonOptions);
                if (wrapper is null || string.IsNullOrWhiteSpace(wrapper.Payload))
                {
                    await WriteJsonErrorAsync(context, StatusCodes.Status400BadRequest, "Malformed encrypted envelope.", ErrorCodes.ValidationFailed);
                    return;
                }

                var decryptedJson = aesProtector.Decrypt(wrapper.Payload);
                var bytes = Encoding.UTF8.GetBytes(decryptedJson);
                context.Request.Body = new MemoryStream(bytes);
                context.Request.ContentLength = bytes.Length;
                context.Request.ContentType = "application/json; charset=utf-8";
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Failed to decrypt AES-256-GCM service payload. CorrelationId={CorrelationId}", context.TraceIdentifier);
                await WriteJsonErrorAsync(context, StatusCodes.Status400BadRequest, "Unable to decrypt request payload.", ErrorCodes.ServiceAuthFailed);
                return;
            }
        }

        await _next(context);
    }

    private static void SweepNonces(DateTimeOffset now)
    {
        if (SeenNonces.Count < 2000) return;
        foreach (var pair in SeenNonces)
        {
            if (pair.Value < now) SeenNonces.TryRemove(pair.Key, out _);
        }
    }

    private static async Task WriteJsonErrorAsync(HttpContext context, int statusCode, string message, string errorCode)
    {
        context.Response.StatusCode = statusCode;
        context.Response.ContentType = "application/json; charset=utf-8";
        var payload = ApiResponse.Fail(message, errorCode, correlationId: context.TraceIdentifier);
        await context.Response.WriteAsync(JsonSerializer.Serialize(payload, JsonOptions));
    }

    private sealed class EncryptedEnvelope
    {
        public string Payload { get; set; } = string.Empty;
    }
}

