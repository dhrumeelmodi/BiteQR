using System.Security.Claims;
using System.Text.Json;
using System.Text.RegularExpressions;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Shared.Constants;
using Bite.Shared.Responses;
using Bite.Shared.Utilities;

namespace Bite.Web.Middleware;

/// <summary>
/// Strong browser cache prevention middleware for authenticated Admin pages
/// and sensitive Customer checkout / OTP / order confirmation pages.
/// </summary>
public sealed class NoCacheMiddleware
{
    private readonly RequestDelegate _next;

    public NoCacheMiddleware(RequestDelegate next) => _next = next;

    public async Task InvokeAsync(HttpContext context)
    {
        var path = context.Request.Path.Value ?? string.Empty;
        var requiresNoCache =
            path.StartsWith("/admin", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/orders", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/tables", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/foodcategories", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/fooditems", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/reports", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/guide", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/account", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/auditlogs", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/customer/menu", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/customer/checkout", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/customer/orderconfirmation", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/customer/cart", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/m/", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/q/", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/queue", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/openmenu", StringComparison.OrdinalIgnoreCase);

        if (requiresNoCache)
        {
            context.Response.OnStarting(() =>
            {
                context.Response.Headers["Cache-Control"] = "no-store, no-cache, must-revalidate, max-age=0, private, proxy-revalidate";
                context.Response.Headers["Pragma"] = "no-cache";
                context.Response.Headers["Expires"] = "-1";
                context.Response.Headers["Surrogate-Control"] = "no-store";
                context.Response.Headers["Vary"] = "Cookie";
                return Task.CompletedTask;
            });
        }

        await _next(context);
    }
}

/// <summary>
/// Strict offline-only CSP and HTTP security hardening headers.
/// </summary>
public sealed class WebSecurityHeadersMiddleware
{
    private readonly RequestDelegate _next;

    public WebSecurityHeadersMiddleware(RequestDelegate next) => _next = next;

    public async Task InvokeAsync(HttpContext context)
    {
        context.Response.OnStarting(() =>
        {
            var h = context.Response.Headers;
            h.Remove("Server");
            h.Remove("X-Powered-By");
            h["X-Content-Type-Options"] = "nosniff";
            h["X-Frame-Options"] = "SAMEORIGIN";
            h["Referrer-Policy"] = "no-referrer";
            h["Permissions-Policy"] = "camera=(), microphone=(), geolocation=()";
            h["Content-Security-Policy"] =
                "default-src 'self'; " +
                "script-src 'self'; " +
                "style-src 'self' 'unsafe-inline'; " +
                "img-src 'self' data: blob:; " +
                "media-src 'self' blob:; " +
                "font-src 'self' data:; " +
                "connect-src 'self'; " +
                "frame-src 'self'; " +
                "frame-ancestors 'self'; " +
                "base-uri 'self'; " +
                "form-action 'self';";
            return Task.CompletedTask;
        });

        await _next(context);
    }
}

public sealed class WebExceptionMiddleware
{
    private static readonly JsonSerializerOptions JsonOptions = new() { PropertyNamingPolicy = JsonNamingPolicy.CamelCase };
    private readonly RequestDelegate _next;
    private readonly ILogger<WebExceptionMiddleware> _logger;
    private readonly IHostEnvironment _env;

    public WebExceptionMiddleware(RequestDelegate next, ILogger<WebExceptionMiddleware> logger, IHostEnvironment env)
    {
        _next = next;
        _logger = logger;
        _env = env;
    }

    public async Task InvokeAsync(HttpContext context, ICommonApiService apiService)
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
            _logger.LogError(ex, "Unhandled Web exception. CorrelationId={CorrelationId} Path={Path}", correlationId, context.Request.Path);

            try
            {
                var entry = BuildErrorLogEntry(context, ex, correlationId, _env.EnvironmentName);
                using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(5));
                await apiService.PostAsync<ErrorLogCreateDto, long?>("/api/v1/error-logs/log", entry, bearerToken: null, cts.Token);
            }
            catch (Exception logEx)
            {
                _logger.LogWarning(logEx, "Failed to forward Web error log to API. CorrelationId={CorrelationId}", correlationId);
            }

            if (context.Response.HasStarted) throw;

            context.Response.Clear();
            var isAjax = string.Equals(context.Request.Headers["X-Requested-With"], "XMLHttpRequest", StringComparison.OrdinalIgnoreCase)
                         || context.Request.Headers.Accept.Any(a => a != null && a.Contains("application/json", StringComparison.OrdinalIgnoreCase));

            if (isAjax)
            {
                context.Response.StatusCode = StatusCodes.Status500InternalServerError;
                context.Response.ContentType = "application/json; charset=utf-8";
                var msg = FriendlyErrorMessage.ForException(ex);
                await context.Response.WriteAsync(JsonSerializer.Serialize(ApiResponse.Fail(msg, ErrorCodes.InternalError, correlationId: correlationId), JsonOptions));
            }
            else
            {
                context.Response.Redirect("/Home/Error");
            }
        }
    }

    private static readonly string[] SafeHeaders =
    [
        "Accept", "Content-Type", "Content-Length", "Host", "Origin", "Referer",
        "X-Requested-With", AppConstants.CorrelationIdHeader
    ];

    private static ErrorLogCreateDto BuildErrorLogEntry(
        HttpContext context,
        Exception ex,
        string correlationId,
        string environmentName)
    {
        var routeValues = context.Request.RouteValues;
        var user = context.User;
        int? adminUserId = int.TryParse(user?.FindFirstValue(ClaimTypes.NameIdentifier), out var uid) ? uid : null;
        int? restaurantId = int.TryParse(user?.FindFirstValue("restaurant_id"), out var rid) ? rid : null;
        var username = user?.FindFirstValue(ClaimTypes.Name) ?? user?.Identity?.Name;

        var session = context.Features.Get<Microsoft.AspNetCore.Http.Features.ISessionFeature>()?.Session;
        if (session is not null && session.IsAvailable)
        {
            adminUserId ??= session.GetInt32(AppConstants.AdminSessionUserId);
            restaurantId ??= session.GetInt32(AppConstants.AdminSessionRestaurantId)
                             ?? session.GetInt32(AppConstants.CustomerSessionRestaurantId);
            username ??= session.GetString(AppConstants.AdminSessionDisplayName);
        }

        var headers = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        foreach (var headerName in SafeHeaders)
        {
            var value = context.Request.Headers[headerName].FirstOrDefault();
            if (!string.IsNullOrEmpty(value))
            {
                headers[headerName] = value.Length > 500 ? value[..500] : value;
            }
        }

        string? sanitizedQuery = context.Request.QueryString.HasValue
            ? Regex.Replace(
                context.Request.QueryString.Value!,
                "((?:password|otp|token|secret|key)=)[^&]*",
                "$1[REDACTED]",
                RegexOptions.IgnoreCase)
            : null;

        return new ErrorLogCreateDto
        {
            CorrelationId = correlationId,
            SourceApp = "Bite.Web",
            Environment = environmentName,
            Severity = "Error",
            ErrorCode = ErrorCodes.InternalError,
            RestaurantId = restaurantId,
            AdminUserId = adminUserId,
            Username = username,
            HttpMethod = context.Request.Method,
            RequestPath = context.Request.Path.Value,
            QueryString = sanitizedQuery,
            StatusCode = StatusCodes.Status500InternalServerError,
            ControllerName = routeValues.TryGetValue("controller", out var c) ? c?.ToString() : null,
            ActionName = routeValues.TryGetValue("action", out var a) ? a?.ToString() : null,
            ExceptionType = ex.GetType().FullName ?? ex.GetType().Name,
            Message = ex.Message,
            InnerExceptionType = ex.InnerException?.GetType().FullName ?? ex.InnerException?.GetType().Name,
            InnerExceptionMessage = ex.InnerException?.Message,
            StackTrace = ex.ToString(),
            HeadersJson = headers.Count > 0 ? JsonSerializer.Serialize(headers, JsonOptions) : null,
            IpAddress = context.Connection.RemoteIpAddress?.ToString(),
            UserAgent = context.Request.Headers.UserAgent.FirstOrDefault(),
            MachineName = System.Environment.MachineName,
            AdditionalDataJson = JsonSerializer.Serialize(new
            {
                protocol = context.Request.Protocol,
                scheme = context.Request.Scheme,
                endpoint = context.GetEndpoint()?.DisplayName,
                isAuthenticated = user?.Identity?.IsAuthenticated ?? false
            }, JsonOptions)
        };
    }
}

