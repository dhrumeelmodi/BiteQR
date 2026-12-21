using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Constants;
using Bite.Shared.Constants;

namespace Bite.API.Controllers.V1;

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/restaurant")]
public sealed class RestaurantController : ControllerBase
{
    private readonly IRestaurantService _service;

    public RestaurantController(IRestaurantService service) => _service = service;

    [HttpPost("branding")]
    [AllowAnonymous]
    public async Task<IActionResult> GetBranding([FromBody] RestaurantBrandingRequestDto request, CancellationToken ct)
    {
        var result = await _service.GetByIdAsync(request.RestaurantId, ct);
        return result.Success ? Ok(result) : NotFound(result);
    }

    [HttpPost("update-branding")]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> UpdateBranding([FromBody] UpdateRestaurantBrandingRequestDto request, CancellationToken ct)
    {
        request.UpdatedByAdminUserId = GetAdminUserId(User);
        var result = await _service.UpdateBrandingAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    private static int? GetAdminUserId(ClaimsPrincipal user) =>
        int.TryParse(user.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : null;
}

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/admin-accounts")]
[Authorize(Policy = PolicyNames.RequireAdmin)]
public sealed class AdminAccountsController : ControllerBase
{
    private readonly IAdminAccountService _service;

    public AdminAccountsController(IAdminAccountService service) => _service = service;

    [HttpPost("get-all")]
    public async Task<IActionResult> GetAll([FromBody] AdminListRequestDto request, CancellationToken ct) =>
        Ok(await _service.GetAllAsync(request, ct));

    [HttpPost("my-profile")]
    public async Task<IActionResult> MyProfile([FromBody] AdminByIdRequestDto request, CancellationToken ct)
    {
        request.AdminUserId = GetAdminUserId(User) ?? request.AdminUserId;
        var result = await _service.GetProfileAsync(request, ct);
        return result.Success ? Ok(result) : NotFound(result);
    }

    [HttpPost("update-my-profile")]
    public async Task<IActionResult> UpdateMyProfile([FromBody] UpdateAdminProfileRequestDto request, CancellationToken ct)
    {
        request.AdminUserId = GetAdminUserId(User) ?? 0;
        var result = await _service.UpdateProfileAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("change-password")]
    public async Task<IActionResult> ChangePassword([FromBody] ChangeAdminPasswordRequestDto request, CancellationToken ct)
    {
        request.AdminUserId = GetAdminUserId(User) ?? 0;
        var result = await _service.ChangePasswordAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("create")]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> Create([FromBody] CreateAdminRequestDto request, CancellationToken ct)
    {
        request.ActorAdminUserId = GetAdminUserId(User);
        var result = await _service.CreateAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("update")]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> Update([FromBody] UpdateAdminBySuperAdminRequestDto request, CancellationToken ct)
    {
        request.ActorAdminUserId = GetAdminUserId(User);
        var result = await _service.UpdateBySuperAdminAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("set-active")]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> SetActive([FromBody] AdminSetActiveRequestDto request, CancellationToken ct)
    {
        request.ActorAdminUserId = GetAdminUserId(User);
        var result = await _service.SetActiveAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("unlock")]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> Unlock([FromBody] AdminByIdRequestDto request, CancellationToken ct) =>
        Ok(await _service.UnlockAccountAsync(request, GetAdminUserId(User), HttpContext.TraceIdentifier, ct));

    [HttpPost("delete")]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> Delete([FromBody] AdminByIdRequestDto request, CancellationToken ct)
    {
        var result = await _service.DeleteAsync(request, GetAdminUserId(User), HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : Conflict(result);
    }

    private static int? GetAdminUserId(ClaimsPrincipal user) =>
        int.TryParse(user.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : null;
}

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/audit-logs")]
[Authorize(Policy = PolicyNames.RequireSuperAdmin)]
public sealed class AuditLogsController : ControllerBase
{
    private readonly IAuditLogService _audit;

    public AuditLogsController(IAuditLogService audit) => _audit = audit;

    [HttpPost("list")]
    public async Task<IActionResult> List([FromBody] AuditLogFilterRequestDto request, CancellationToken ct) =>
        Ok(await _audit.GetPagedAsync(request, ct));
}

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/error-logs")]
public sealed class ErrorLogsController : ControllerBase
{
    private readonly IErrorLogService _errorLogs;

    public ErrorLogsController(IErrorLogService errorLogs) => _errorLogs = errorLogs;

    /// <summary>
    /// Internal service-to-service endpoint used by Bite.Web to persist unhandled exceptions.
    /// Protected by ServiceRequestAuthMiddleware (HMAC-SHA512 signature).
    /// </summary>
    [HttpPost("log")]
    [AllowAnonymous]
    [EnableRateLimiting("orders")]
    public async Task<IActionResult> Log([FromBody] ErrorLogCreateDto request, CancellationToken ct)
    {
        if (request is null)
        {
            return BadRequest(Bite.Shared.Responses.ApiResponse.Fail("Error payload is required.", ErrorCodes.ValidationFailed));
        }

        request.CorrelationId ??= HttpContext.TraceIdentifier;
        request.IpAddress ??= HttpContext.Connection.RemoteIpAddress?.ToString();
        var id = await _errorLogs.LogAsync(request, ct);
        return Ok(Bite.Shared.Responses.ApiResponse<long?>.Ok(id, id.HasValue ? "Error logged." : "Error logging skipped."));
    }

    [HttpPost("list")]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> List([FromBody] ErrorLogFilterRequestDto request, CancellationToken ct) =>
        Ok(await _errorLogs.GetPagedAsync(request, ct));

    [HttpPost("get-by-id")]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> GetById([FromBody] ErrorLogByIdRequestDto request, CancellationToken ct)
    {
        var result = await _errorLogs.GetByIdAsync(request.ErrorLogId, ct);
        return result.Success ? Ok(result) : NotFound(result);
    }
}

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/system")]
[Authorize(Policy = PolicyNames.RequireAdmin)]
public sealed class SystemHealthController : ControllerBase
{
    private static readonly HashSet<string> SafeLiveProbePaths = new(StringComparer.OrdinalIgnoreCase)
    {
        "/health",
        "/api/v1/restaurant/branding",
        "/api/v1/customer/menu",
        "/api/v1/dashboard/summary",
        "/api/v1/orders/get-by-status",
        "/api/v1/tables/get-all",
        "/api/v1/food-categories/get-all",
        "/api/v1/food-items/get-all",
        "/api/v1/admin-accounts/get-all",
        "/api/v1/admin-accounts/my-profile",
        "/api/v1/reports/daily",
        "/api/v1/reports/monthly",
        "/api/v1/reports/yearly",
        "/api/v1/reports/run",
        "/api/v1/audit-logs/list",
        "/api/v1/error-logs/list",
        "/api/v1/system/api-catalog",
        "/api/v1/system/ping-db"
    };

    private readonly EndpointDataSource _endpointDataSource;
    private readonly IRestaurantService _restaurantService;

    public SystemHealthController(EndpointDataSource endpointDataSource, IRestaurantService restaurantService)
    {
        _endpointDataSource = endpointDataSource;
        _restaurantService = restaurantService;
    }

    [HttpPost("api-catalog")]
    public IActionResult GetApiCatalog()
    {
        var items = new List<ApiEndpointCatalogItemDto>
        {
            new()
            {
                Module = "System",
                HttpMethod = "GET",
                Path = "/health",
                ActionName = "HealthChecks",
                AuthPolicy = "Anonymous",
                IsSafeProbe = true,
                Description = "ASP.NET Core API liveness health check"
            }
        };

        var seen = new HashSet<string>(StringComparer.OrdinalIgnoreCase) { "GET|/health" };

        foreach (var endpoint in _endpointDataSource.Endpoints.OfType<RouteEndpoint>())
        {
            var rawPattern = endpoint.RoutePattern.RawText;
            if (string.IsNullOrWhiteSpace(rawPattern)) continue;

            var path = rawPattern.StartsWith('/') ? rawPattern : "/" + rawPattern;
            if (!path.StartsWith("/api/", StringComparison.OrdinalIgnoreCase)) continue;

            var httpMethods = endpoint.Metadata.GetMetadata<HttpMethodMetadata>()?.HttpMethods ?? ["POST"];
            var descriptor = endpoint.Metadata.GetMetadata<Microsoft.AspNetCore.Mvc.Controllers.ControllerActionDescriptor>();
            var allowAnon = endpoint.Metadata.GetMetadata<IAllowAnonymous>() is not null;
            var authData = endpoint.Metadata.GetOrderedMetadata<IAuthorizeData>();

            var requiresSuperAdmin = !allowAnon && authData.Any(a =>
                string.Equals(a.Policy, PolicyNames.RequireSuperAdmin, StringComparison.OrdinalIgnoreCase));
            var requiresAdmin = !allowAnon && authData.Any(a =>
                string.Equals(a.Policy, PolicyNames.RequireAdmin, StringComparison.OrdinalIgnoreCase));

            var authPolicy = requiresSuperAdmin
                ? "SuperAdmin JWT"
                : requiresAdmin
                    ? "Admin JWT"
                    : allowAnon
                        ? "Service HMAC"
                        : "Authenticated";

            var module = FormatModuleName(path);
            var actionName = descriptor?.ActionName ?? path.Split('/').LastOrDefault() ?? "Action";

            foreach (var method in httpMethods)
            {
                var key = $"{method.ToUpperInvariant()}|{path}";
                if (!seen.Add(key)) continue;

                items.Add(new ApiEndpointCatalogItemDto
                {
                    Module = module,
                    HttpMethod = method.ToUpperInvariant(),
                    Path = path,
                    ActionName = actionName,
                    AuthPolicy = authPolicy,
                    IsSafeProbe = SafeLiveProbePaths.Contains(path),
                    RequiresSuperAdmin = requiresSuperAdmin,
                    Description = BuildFriendlyDescription(module, actionName, SafeLiveProbePaths.Contains(path))
                });
            }
        }

        var ordered = items
            .OrderBy(i => i.Module == "System" ? 0 : 1)
            .ThenBy(i => i.Module)
            .ThenBy(i => i.Path)
            .ToList();

        return Ok(Bite.Shared.Responses.ApiResponse<List<ApiEndpointCatalogItemDto>>.Ok(ordered, $"{ordered.Count} API endpoints discovered."));
    }

    [HttpPost("ping-db")]
    public async Task<IActionResult> PingDb(CancellationToken ct)
    {
        var sw = System.Diagnostics.Stopwatch.StartNew();
        var dbResult = await _restaurantService.GetByIdAsync(1, ct);
        sw.Stop();

        var routes = _endpointDataSource.Endpoints
            .OfType<RouteEndpoint>()
            .Select(e =>
            {
                var p = e.RoutePattern.RawText ?? string.Empty;
                return p.StartsWith('/') ? p : "/" + p;
            })
            .Where(p => p.StartsWith("/api/", StringComparison.OrdinalIgnoreCase) || string.Equals(p, "/health", StringComparison.OrdinalIgnoreCase))
            .Distinct(StringComparer.OrdinalIgnoreCase)
            .OrderBy(p => p)
            .ToList();

        var dto = new SystemDbPingDto
        {
            IsHealthy = dbResult.Success,
            DbLatencyMs = sw.ElapsedMilliseconds,
            Message = dbResult.Success
                ? $"Database reachable via stored procedure ({sw.ElapsedMilliseconds} ms)."
                : $"Database check returned: {dbResult.Message}",
            ServerTimeUtc = DateTime.UtcNow,
            RegisteredRoutes = routes
        };

        return Ok(Bite.Shared.Responses.ApiResponse<SystemDbPingDto>.Ok(dto, dto.Message));
    }

    private static string FormatModuleName(string path)
    {
        var parts = path.Split('/', StringSplitOptions.RemoveEmptyEntries);
        // Expected: api / v1 / <module> / ...
        var raw = parts.Length >= 3 ? parts[2] : "System";
        return raw.ToLowerInvariant() switch
        {
            "auth" => parts.Length >= 4 && parts[3].Equals("forgot-password", StringComparison.OrdinalIgnoreCase)
                ? "Forgot Password"
                : "Auth",
            "restaurant" => "Restaurant",
            "customer" => "Customer",
            "orders" => "Orders",
            "tables" => "Tables",
            "food-categories" => "Food Categories",
            "food-items" => "Food Items",
            "dashboard" => "Dashboard",
            "reports" => "Reports",
            "admin-accounts" => "Admin Accounts",
            "audit-logs" => "Audit Logs",
            "error-logs" => "Error Logs",
            "system" => "System",
            _ => System.Globalization.CultureInfo.InvariantCulture.TextInfo.ToTitleCase(raw.Replace('-', ' '))
        };
    }

    private static string BuildFriendlyDescription(string module, string actionName, bool isSafeProbe)
    {
        var spaced = System.Text.RegularExpressions.Regex.Replace(actionName, "([a-z])([A-Z])", "$1 $2");
        return isSafeProbe
            ? $"{module} — {spaced} (live read probe)"
            : $"{module} — {spaced} (safe route + DB check)";
    }
}

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/auth/forgot-password")]
public sealed class ForgotPasswordController : ControllerBase
{
    private readonly IAdminPasswordResetService _service;
    private readonly IHostEnvironment _env;

    public ForgotPasswordController(IAdminPasswordResetService service, IHostEnvironment env)
    {
        _service = service;
        _env = env;
    }

    [HttpPost("send-otp")]
    [AllowAnonymous]
    [EnableRateLimiting("otp")]
    public async Task<IActionResult> SendOtp([FromBody] ForgotPasswordSendOtpRequestDto request, CancellationToken ct)
    {
        request.ClientIpAddress ??= HttpContext.Connection.RemoteIpAddress?.ToString();
        var result = await _service.SendOtpAsync(request, _env.IsDevelopment(), ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("verify-otp")]
    [AllowAnonymous]
    [EnableRateLimiting("otp")]
    public async Task<IActionResult> VerifyOtp([FromBody] ForgotPasswordVerifyOtpRequestDto request, CancellationToken ct)
    {
        var result = await _service.VerifyOtpAsync(request, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("reset")]
    [AllowAnonymous]
    [EnableRateLimiting("auth")]
    public async Task<IActionResult> Reset([FromBody] ForgotPasswordResetRequestDto request, CancellationToken ct)
    {
        var result = await _service.ResetPasswordAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }
}

