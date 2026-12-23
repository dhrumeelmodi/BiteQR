using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using Microsoft.Extensions.Options;
using Bite.Application.Interfaces;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Responses;

namespace Bite.Web.Services;

/// <summary>
/// Centralized MVC-to-WebAPI communication service.
/// All MVC controllers call the Web API strictly through this class.
/// Browser JavaScript NEVER calls the Web API directly.
/// Features: IHttpClientFactory, HMAC-SHA512 request signing, timestamp/nonce replay protection,
/// optional AES-256-GCM payload encryption, correlation IDs, Bearer token injection, CancellationToken.
/// </summary>
public sealed class CommonApiService : ICommonApiService
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        PropertyNameCaseInsensitive = true
    };

    private readonly IHttpClientFactory _httpClientFactory;
    private readonly IHttpContextAccessor _httpContextAccessor;
    private readonly IHmacSigner _hmacSigner;
    private readonly IAesGcmProtector _aesProtector;
    private readonly EncryptionSettings _encryptionSettings;
    private readonly ApiSettings _apiSettings;
    private readonly ILogger<CommonApiService> _logger;

    public const string NamedClient = "RestaurantApi";

    public CommonApiService(
        IHttpClientFactory httpClientFactory,
        IHttpContextAccessor httpContextAccessor,
        IHmacSigner hmacSigner,
        IAesGcmProtector aesProtector,
        IOptions<EncryptionSettings> encryptionSettings,
        IOptions<ApiSettings> apiSettings,
        ILogger<CommonApiService> logger)
    {
        _httpClientFactory = httpClientFactory;
        _httpContextAccessor = httpContextAccessor;
        _hmacSigner = hmacSigner;
        _aesProtector = aesProtector;
        _encryptionSettings = encryptionSettings.Value;
        _apiSettings = apiSettings.Value;
        _logger = logger;
    }

    public Task<ApiResponse<TResponse>> PostAsync<TRequest, TResponse>(
        string relativeEndpoint,
        TRequest payload,
        string? bearerToken = null,
        CancellationToken cancellationToken = default) =>
        SendAsync<TResponse>(HttpMethod.Post, relativeEndpoint, payload, bearerToken, cancellationToken);

    public Task<ApiResponse<TResponse>> GetAsync<TResponse>(
        string relativeEndpoint,
        string? bearerToken = null,
        CancellationToken cancellationToken = default) =>
        SendAsync<TResponse>(HttpMethod.Get, relativeEndpoint, null, bearerToken, cancellationToken);

    private async Task<ApiResponse<TResponse>> SendAsync<TResponse>(
        HttpMethod method,
        string relativeEndpoint,
        object? payload,
        string? bearerToken,
        CancellationToken cancellationToken)
    {
        // Enforce strict no-query-string rule on MVC-to-API calls too
        if (relativeEndpoint.Contains('?'))
        {
            throw new InvalidOperationException("Query strings are prohibited on internal API calls.");
        }

        var normalizedPath = relativeEndpoint.StartsWith('/') ? relativeEndpoint : "/" + relativeEndpoint;
        var correlationId = _httpContextAccessor.HttpContext?.TraceIdentifier ?? Guid.NewGuid().ToString("N");

        try
        {
            var client = _httpClientFactory.CreateClient(NamedClient);
            if (client.BaseAddress is null)
            {
                if (string.IsNullOrWhiteSpace(_apiSettings.BaseUrl))
                {
                    throw new InvalidOperationException("ApiSettings:BaseUrl must be configured in appsettings.json or environment variables.");
                }
                client.BaseAddress = new Uri(_apiSettings.BaseUrl.TrimEnd('/') + "/");
            }
            client.Timeout = TimeSpan.FromSeconds(Math.Max(5, _apiSettings.TimeoutSeconds));

            using var request = new HttpRequestMessage(method, normalizedPath.TrimStart('/'));
            request.Headers.Accept.Add(new MediaTypeWithQualityHeaderValue("application/json"));
            request.Headers.TryAddWithoutValidation(AppConstants.CorrelationIdHeader, correlationId);

            if (!string.IsNullOrWhiteSpace(bearerToken))
            {
                request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", bearerToken);
            }

            var rawBody = string.Empty;
            var encrypted = false;
            if (payload is not null)
            {
                var plainJson = JsonSerializer.Serialize(payload, JsonOptions);
                if (_encryptionSettings.EnablePayloadEncryption && _aesProtector.IsConfigured)
                {
                    var cipherPayload = _aesProtector.Encrypt(plainJson);
                    rawBody = JsonSerializer.Serialize(new { payload = cipherPayload }, JsonOptions);
                    encrypted = true;
                }
                else
                {
                    rawBody = plainJson;
                }

                request.Content = new StringContent(rawBody, Encoding.UTF8, "application/json");
            }

            if (encrypted)
            {
                request.Headers.TryAddWithoutValidation(AppConstants.ServiceEncryptedHeader, "true");
            }

            if (!string.IsNullOrWhiteSpace(_encryptionSettings.ServiceHmacKey))
            {
                var timestamp = DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString();
                var nonce = Guid.NewGuid().ToString("N");
                var bodyHash = _hmacSigner.ComputeSha256Hex(rawBody);
                var canonical = $"{method.Method.ToUpperInvariant()}|{normalizedPath.ToLowerInvariant()}|{timestamp}|{nonce}|{bodyHash}";
                var signature = _hmacSigner.ComputeSignature(_encryptionSettings.ServiceHmacKey, canonical);

                request.Headers.TryAddWithoutValidation(AppConstants.ServiceTimestampHeader, timestamp);
                request.Headers.TryAddWithoutValidation(AppConstants.ServiceNonceHeader, nonce);
                request.Headers.TryAddWithoutValidation(AppConstants.ServiceSignatureHeader, signature);
            }

            using var response = await client.SendAsync(request, cancellationToken).ConfigureAwait(false);
            var responseJson = await response.Content.ReadAsStringAsync(cancellationToken).ConfigureAwait(false);

            if (!string.IsNullOrWhiteSpace(responseJson))
            {
                try
                {
                    var parsed = JsonSerializer.Deserialize<ApiResponse<TResponse>>(responseJson, JsonOptions);
                    if (parsed is not null)
                    {
                        parsed.CorrelationId ??= correlationId;
                        return parsed;
                    }
                }
                catch (JsonException jsonEx)
                {
                    _logger.LogWarning(jsonEx, "Non-standard JSON response from API {Endpoint} (HTTP {StatusCode}). CorrelationId={CorrelationId}",
                        normalizedPath, (int)response.StatusCode, correlationId);
                }
            }

            return response.IsSuccessStatusCode
                ? ApiResponse<TResponse>.Ok(default!, "Request completed.", correlationId)
                : ApiResponse<TResponse>.Fail(Bite.Shared.Utilities.FriendlyErrorMessage.ForHttpStatus((int)response.StatusCode), ErrorCodes.ApiCommunicationError, correlationId: correlationId);
        }
        catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
        {
            _logger.LogDebug("API request canceled by caller: {Endpoint}. CorrelationId={CorrelationId}", normalizedPath, correlationId);
            return ApiResponse<TResponse>.Fail("The request was stopped before finishing.", ErrorCodes.ApiCommunicationError, correlationId: correlationId);
        }
        catch (TaskCanceledException)
        {
            _logger.LogWarning("API request timed out: {Endpoint}. CorrelationId={CorrelationId}", normalizedPath, correlationId);
            return ApiResponse<TResponse>.Fail("This is taking longer than usual. Please try again in a moment.", ErrorCodes.ApiCommunicationError, correlationId: correlationId);
        }
        catch (HttpRequestException ex)
        {
            _logger.LogError(ex, "API communication error calling {Endpoint}. CorrelationId={CorrelationId}", normalizedPath, correlationId);
            return ApiResponse<TResponse>.Fail("We couldn't reach our ordering service right now. Please try again in a few seconds.", ErrorCodes.ApiCommunicationError, correlationId: correlationId);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Unexpected error calling API {Endpoint}. CorrelationId={CorrelationId}", normalizedPath, correlationId);
            return ApiResponse<TResponse>.Fail(Bite.Shared.Utilities.FriendlyErrorMessage.ForException(ex), ErrorCodes.InternalError, correlationId: correlationId);
        }
    }
}

