using System.Collections.Concurrent;
using System.Security.Claims;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;
using Microsoft.Extensions.Options;
using Bite.Application.DTOs;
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

    public async Task InvokeAsync(HttpContext context, IErrorLogService errorLogService)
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

            try
            {
                var entry = await BuildErrorLogEntryAsync(context, ex, correlationId, _env.EnvironmentName);
                await errorLogService.LogAsync(entry, CancellationToken.None);
            }
            catch (Exception logEx)
            {
                _logger.LogWarning(logEx, "Secondary failure while capturing API error log. CorrelationId={CorrelationId}", correlationId);
            }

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

    private static readonly string[] SafeHeaders =
    [
        "Accept", "Content-Type", "Content-Length", "Host", "Origin", "Referer",
        "X-Requested-With", AppConstants.CorrelationIdHeader, AppConstants.ServiceEncryptedHeader
    ];

    private static async Task<ErrorLogCreateDto> BuildErrorLogEntryAsync(
        HttpContext context,
        Exception ex,
        string correlationId,
        string environmentName)
    {
        var routeValues = context.Request.RouteValues;
        var user = context.User;
        int? adminUserId = int.TryParse(user?.FindFirstValue(ClaimTypes.NameIdentifier), out var uid) ? uid : null;
        int? restaurantId = int.TryParse(user?.FindFirstValue("restaurant_id"), out var rid) ? rid : null;
        var username = user?.FindFirstValue(ClaimTypes.Name) ?? user?.FindFirstValue("unique_name");

        var headers = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        foreach (var headerName in SafeHeaders)
        {
            var value = context.Request.Headers[headerName].FirstOrDefault();
            if (!string.IsNullOrEmpty(value))
            {
                headers[headerName] = value.Length > 500 ? value[..500] : value;
            }
        }

        string? sanitizedBody = null;
        if (context.Request.Body.CanSeek && context.Request.ContentLength is > 0 and <= 16_384)
        {
            try
            {
                context.Request.Body.Position = 0;
                using var reader = new StreamReader(context.Request.Body, Encoding.UTF8, leaveOpen: true);
                var raw = await reader.ReadToEndAsync(CancellationToken.None);
                context.Request.Body.Position = 0;
                sanitizedBody = SanitizeSensitiveJson(raw);
            }
            catch
            {
                sanitizedBody = null;
            }
        }

        return new ErrorLogCreateDto
        {
            CorrelationId = correlationId,
            SourceApp = "Bite.API",
            Environment = environmentName,
            Severity = "Error",
            ErrorCode = ErrorCodes.InternalError,
            RestaurantId = restaurantId,
            AdminUserId = adminUserId,
            Username = username,
            HttpMethod = context.Request.Method,
            RequestPath = context.Request.Path.Value,
            QueryString = context.Request.QueryString.HasValue ? context.Request.QueryString.Value : null,
            StatusCode = StatusCodes.Status500InternalServerError,
            ControllerName = routeValues.TryGetValue("controller", out var c) ? c?.ToString() : null,
            ActionName = routeValues.TryGetValue("action", out var a) ? a?.ToString() : null,
            ExceptionType = ex.GetType().FullName ?? ex.GetType().Name,
            Message = ex.Message,
            InnerExceptionType = ex.InnerException?.GetType().FullName ?? ex.InnerException?.GetType().Name,
            InnerExceptionMessage = ex.InnerException?.Message,
            StackTrace = ex.ToString(),
            RequestBody = sanitizedBody,
            HeadersJson = headers.Count > 0 ? JsonSerializer.Serialize(headers, JsonOptions) : null,
            IpAddress = context.Connection.RemoteIpAddress?.ToString(),
            UserAgent = context.Request.Headers.UserAgent.FirstOrDefault(),
            MachineName = System.Environment.MachineName,
            AdditionalDataJson = JsonSerializer.Serialize(new
            {
                protocol = context.Request.Protocol,
                scheme = context.Request.Scheme,
                endpoint = context.GetEndpoint()?.DisplayName
            }, JsonOptions)
        };
    }

    private static string? SanitizeSensitiveJson(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return null;
        var redacted = Regex.Replace(
            raw,
            "(\"(?:password|currentPassword|newPassword|confirmPassword|otp|otpCode|token|accessToken|refreshToken|secret|signingKey|apiKey|resetTicket|qrToken|mobile|phone)\"\\s*:\\s*)\"[^\"]*\"",
            "$1\"[REDACTED]\"",
            RegexOptions.IgnoreCase);
        return redacted.Length > 4000 ? redacted[..4000] : redacted;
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

