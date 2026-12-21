using System.Text.Json;
using Bite.Shared.Constants;
using Bite.Shared.Responses;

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
            || path.StartsWith("/customer/checkout", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/customer/orderconfirmation", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/customer/cart", StringComparison.OrdinalIgnoreCase);

        if (requiresNoCache)
        {
            context.Response.OnStarting(() =>
            {
                context.Response.Headers["Cache-Control"] = "no-store, no-cache, must-revalidate, private";
                context.Response.Headers["Pragma"] = "no-cache";
                context.Response.Headers["Expires"] = "0";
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
            h["X-Frame-Options"] = "DENY";
            h["Referrer-Policy"] = "no-referrer";
            h["Permissions-Policy"] = "camera=(), microphone=(), geolocation=()";
            h["Content-Security-Policy"] =
                "default-src 'self'; " +
                "script-src 'self'; " +
                "style-src 'self' 'unsafe-inline'; " +
                "img-src 'self' data: blob:; " +
                "font-src 'self' data:; " +
                "connect-src 'self'; " +
                "frame-ancestors 'none'; " +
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
            _logger.LogError(ex, "Unhandled Web exception. CorrelationId={CorrelationId} Path={Path}", correlationId, context.Request.Path);

            if (context.Response.HasStarted) throw;

            context.Response.Clear();
            var isAjax = string.Equals(context.Request.Headers["X-Requested-With"], "XMLHttpRequest", StringComparison.OrdinalIgnoreCase)
                         || context.Request.Headers.Accept.Any(a => a != null && a.Contains("application/json", StringComparison.OrdinalIgnoreCase));

            if (isAjax)
            {
                context.Response.StatusCode = StatusCodes.Status500InternalServerError;
                context.Response.ContentType = "application/json; charset=utf-8";
                var msg = _env.IsDevelopment() ? ex.Message : "An unexpected error occurred. Please try again.";
                await context.Response.WriteAsync(JsonSerializer.Serialize(ApiResponse.Fail(msg, ErrorCodes.InternalError, correlationId: correlationId), JsonOptions));
            }
            else
            {
                context.Response.Redirect("/Home/Error");
            }
        }
    }
}

