using System.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Constants;
using Bite.Shared.Constants;
using Bite.Shared.Responses;

namespace Bite.Web.Controllers;

public sealed class ApiHealthController : AdminControllerBase
{
    private readonly ICommonApiService _api;

    public ApiHealthController(ICommonApiService api)
    {
        _api = api;
    }

    [HttpPost]
    public async Task<IActionResult> Catalog(CancellationToken ct)
    {
        var token = GetAccessToken();
        if (string.IsNullOrWhiteSpace(token))
        {
            return Unauthorized(ApiResponse.Fail("Session expired. Please sign in again.", ErrorCodes.Unauthorized));
        }

        var res = await _api.PostAsync<object, List<ApiEndpointCatalogItemDto>>(
            $"/{AppConstants.ApiV1Prefix}/system/api-catalog",
            new { },
            bearerToken: token,
            cancellationToken: ct);

        return res.Success ? Ok(res) : StatusCode(StatusCodes.Status502BadGateway, res);
    }

    [HttpPost]
    public async Task<IActionResult> Check([FromBody] ApiHealthCheckRequestDto request, CancellationToken ct)
    {
        var token = GetAccessToken();
        if (string.IsNullOrWhiteSpace(token))
        {
            return Unauthorized(ApiResponse.Fail("Session expired. Please sign in again.", ErrorCodes.Unauthorized));
        }

        if (request is null || string.IsNullOrWhiteSpace(request.Path))
        {
            return BadRequest(ApiResponse.Fail("API path is required.", ErrorCodes.ValidationFailed));
        }

        var path = request.Path.Trim();
        var method = string.IsNullOrWhiteSpace(request.HttpMethod) ? "POST" : request.HttpMethod.Trim().ToUpperInvariant();
        var restaurantId = GetRestaurantId();
        var adminUserId = GetAdminUserId() ?? 0;
        var isSuperAdmin = User.IsInRole(RoleNames.SuperAdmin);

        if (!path.StartsWith("/", StringComparison.Ordinal))
        {
            path = "/" + path;
        }

        // Strict allow-list: only check local API or /health routes (zero SSRF)
        if (!string.Equals(path, "/health", StringComparison.OrdinalIgnoreCase)
            && !path.StartsWith("/api/", StringComparison.OrdinalIgnoreCase))
        {
            return BadRequest(ApiResponse.Fail("Only internal API endpoints can be health-checked.", ErrorCodes.ValidationFailed));
        }

        var sw = Stopwatch.StartNew();
        try
        {
            var result = await ExecuteProbeAsync(path, method, restaurantId, adminUserId, token, isSuperAdmin, sw, ct);
            return Ok(ApiResponse<ApiHealthCheckResultDto>.Ok(result, result.Message));
        }
        catch (Exception ex)
        {
            sw.Stop();
            var fail = new ApiHealthCheckResultDto
            {
                Path = path,
                HttpMethod = method,
                Status = "Unhealthy",
                IsHealthy = false,
                CheckMode = "Live Probe",
                HttpStatusCode = 0,
                LatencyMs = sw.ElapsedMilliseconds,
                Message = Bite.Shared.Utilities.FriendlyErrorMessage.ForException(ex),
                CheckedAtUtc = DateTime.UtcNow
            };
            return Ok(ApiResponse<ApiHealthCheckResultDto>.Ok(fail, fail.Message));
        }
    }

    private async Task<ApiHealthCheckResultDto> ExecuteProbeAsync(
        string path,
        string method,
        int restaurantId,
        int adminUserId,
        string token,
        bool isSuperAdmin,
        Stopwatch sw,
        CancellationToken ct)
    {
        var normalized = path.ToLowerInvariant();
        var today = DateTime.UtcNow.Date;

        // Safe live read probes — zero side effects
        switch (normalized)
        {
            case "/health":
            {
                var r = await _api.GetAsync<object>("/health", bearerToken: null, ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success, r.Success ? 200 : 503, sw.ElapsedMilliseconds,
                    r.Success ? "API host is alive and responding." : r.Message);
            }
            case "/api/v1/restaurant/branding":
            {
                var r = await _api.PostAsync<RestaurantBrandingRequestDto, RestaurantInfoDto>(
                    path, new RestaurantBrandingRequestDto { RestaurantId = restaurantId }, bearerToken: token, ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success, r.Success ? 200 : 500, sw.ElapsedMilliseconds,
                    r.Success ? $"Branding loaded ({r.Data?.Name ?? "OK"})." : r.Message);
            }
            case "/api/v1/customer/menu":
            {
                var r = await _api.PostAsync<PublicMenuRequestDto, PublicMenuDto>(
                    path, new PublicMenuRequestDto { RestaurantId = restaurantId }, bearerToken: null, ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success, r.Success ? 200 : 500, sw.ElapsedMilliseconds,
                    r.Success ? $"Menu OK ({r.Data?.Items.Count ?? 0} items)." : r.Message);
            }
            case "/api/v1/dashboard/summary":
            {
                var r = await _api.PostAsync<DashboardRequestDto, DashboardSummaryDto>(
                    path, new DashboardRequestDto { RestaurantId = restaurantId }, bearerToken: token, ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success, r.Success ? 200 : 500, sw.ElapsedMilliseconds,
                    r.Success ? $"Dashboard OK ({r.Data?.TotalOrdersToday ?? 0} orders today)." : r.Message);
            }
            case "/api/v1/orders/get-by-status":
            {
                var r = await _api.PostAsync<OrderFilterRequestDto, PagedResult<OrderDto>>(
                    path, new OrderFilterRequestDto { RestaurantId = restaurantId, PageNumber = 1, PageSize = 1 }, bearerToken: token, ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success, r.Success ? 200 : 500, sw.ElapsedMilliseconds,
                    r.Success ? $"Orders OK ({r.Data?.TotalCount ?? 0} total)." : r.Message);
            }
            case "/api/v1/tables/get-all":
            {
                var r = await _api.PostAsync<TableFilterRequestDto, List<TableDto>>(
                    path, new TableFilterRequestDto { RestaurantId = restaurantId }, bearerToken: token, ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success, r.Success ? 200 : 500, sw.ElapsedMilliseconds,
                    r.Success ? $"Tables OK ({r.Data?.Count ?? 0} tables)." : r.Message);
            }
            case "/api/v1/food-categories/get-all":
            {
                var r = await _api.PostAsync<CategoryFilterRequestDto, List<CategoryDto>>(
                    path, new CategoryFilterRequestDto { RestaurantId = restaurantId }, bearerToken: token, ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success, r.Success ? 200 : 500, sw.ElapsedMilliseconds,
                    r.Success ? $"Categories OK ({r.Data?.Count ?? 0} categories)." : r.Message);
            }
            case "/api/v1/food-items/get-all":
            {
                var r = await _api.PostAsync<FoodItemFilterRequestDto, PagedResult<FoodItemDto>>(
                    path, new FoodItemFilterRequestDto { RestaurantId = restaurantId, PageNumber = 1, PageSize = 1 }, bearerToken: token, ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success, r.Success ? 200 : 500, sw.ElapsedMilliseconds,
                    r.Success ? $"Food items OK ({r.Data?.TotalCount ?? 0} items)." : r.Message);
            }
            case "/api/v1/admin-accounts/get-all":
            {
                var r = await _api.PostAsync<AdminListRequestDto, List<AdminUserDto>>(
                    path, new AdminListRequestDto { RestaurantId = restaurantId }, bearerToken: token, ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success, r.Success ? 200 : 500, sw.ElapsedMilliseconds,
                    r.Success ? $"Admin accounts OK ({r.Data?.Count ?? 0} users)." : r.Message);
            }
            case "/api/v1/admin-accounts/my-profile":
            {
                var r = await _api.PostAsync<AdminByIdRequestDto, AdminUserDto>(
                    path, new AdminByIdRequestDto { RestaurantId = restaurantId, AdminUserId = adminUserId }, bearerToken: token, ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success, r.Success ? 200 : 500, sw.ElapsedMilliseconds,
                    r.Success ? $"Profile OK ({r.Data?.Username ?? "OK"})." : r.Message);
            }
            case "/api/v1/reports/daily":
            case "/api/v1/reports/monthly":
            case "/api/v1/reports/yearly":
            case "/api/v1/reports/run":
            {
                var reportType = normalized.EndsWith("/monthly") ? "monthly"
                    : normalized.EndsWith("/yearly") ? "yearly"
                    : "daily";
                var r = await _api.PostAsync<ReportFilterRequestDto, TabularReportDto>(
                    path,
                    new ReportFilterRequestDto
                    {
                        RestaurantId = restaurantId,
                        ReportType = reportType,
                        FromDate = today.AddDays(-7),
                        ToDate = today
                    },
                    bearerToken: token,
                    ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success, r.Success ? 200 : 500, sw.ElapsedMilliseconds,
                    r.Success ? $"Report OK ({r.Data?.Rows.Count ?? 0} rows)." : r.Message);
            }
            case "/api/v1/audit-logs/list":
            {
                if (!isSuperAdmin)
                {
                    sw.Stop();
                    return BuildRestrictedResult(path, method, sw.ElapsedMilliseconds);
                }
                var r = await _api.PostAsync<AuditLogFilterRequestDto, PagedResult<AuditLogDto>>(
                    path, new AuditLogFilterRequestDto { RestaurantId = restaurantId, PageNumber = 1, PageSize = 1 }, bearerToken: token, ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success, r.Success ? 200 : 500, sw.ElapsedMilliseconds,
                    r.Success ? $"Audit logs OK ({r.Data?.TotalCount ?? 0} rows)." : r.Message);
            }
            case "/api/v1/error-logs/list":
            {
                if (!isSuperAdmin)
                {
                    sw.Stop();
                    return BuildRestrictedResult(path, method, sw.ElapsedMilliseconds);
                }
                var r = await _api.PostAsync<ErrorLogFilterRequestDto, PagedResult<ErrorLogDto>>(
                    path, new ErrorLogFilterRequestDto { RestaurantId = restaurantId, PageNumber = 1, PageSize = 1 }, bearerToken: token, ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success, r.Success ? 200 : 500, sw.ElapsedMilliseconds,
                    r.Success ? $"Error logs OK ({r.Data?.TotalCount ?? 0} rows)." : r.Message);
            }
            case "/api/v1/system/api-catalog":
            {
                var r = await _api.PostAsync<object, List<ApiEndpointCatalogItemDto>>(
                    path, new { }, bearerToken: token, ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success, r.Success ? 200 : 500, sw.ElapsedMilliseconds,
                    r.Success ? $"Catalog OK ({r.Data?.Count ?? 0} endpoints)." : r.Message);
            }
            case "/api/v1/system/ping-db":
            {
                var r = await _api.PostAsync<object, SystemDbPingDto>(
                    path, new { }, bearerToken: token, ct);
                sw.Stop();
                return BuildLiveResult(path, method, r.Success && (r.Data?.IsHealthy ?? false), r.Success ? 200 : 500, sw.ElapsedMilliseconds,
                    r.Data?.Message ?? r.Message);
            }
            default:
            {
                // Mutating, destructive, or credential endpoints: verify route is registered + API & DB are live (zero side effects)
                var ping = await _api.PostAsync<object, SystemDbPingDto>(
                    $"/{AppConstants.ApiV1Prefix}/system/ping-db",
                    new { },
                    bearerToken: token,
                    ct);
                sw.Stop();

                if (!ping.Success || ping.Data is null)
                {
                    return new ApiHealthCheckResultDto
                    {
                        Path = path,
                        HttpMethod = method,
                        Status = "Unhealthy",
                        IsHealthy = false,
                        CheckMode = "Route + DB Ping",
                        HttpStatusCode = 502,
                        LatencyMs = sw.ElapsedMilliseconds,
                        Message = ping.Message,
                        CheckedAtUtc = DateTime.UtcNow
                    };
                }

                var routeRegistered = ping.Data.RegisteredRoutes.Any(x => string.Equals(x, path, StringComparison.OrdinalIgnoreCase));
                var ok = routeRegistered && ping.Data.IsHealthy;
                return new ApiHealthCheckResultDto
                {
                    Path = path,
                    HttpMethod = method,
                    Status = ok ? "Healthy" : "Unhealthy",
                    IsHealthy = ok,
                    CheckMode = "Route + DB Ping",
                    HttpStatusCode = ok ? 200 : 404,
                    LatencyMs = sw.ElapsedMilliseconds,
                    Message = !routeRegistered
                        ? "Route not registered in running API."
                        : ping.Data.IsHealthy
                            ? $"Route registered • DB healthy ({ping.Data.DbLatencyMs} ms) — non-mutating check."
                            : ping.Data.Message,
                    CheckedAtUtc = DateTime.UtcNow
                };
            }
        }
    }

    private static ApiHealthCheckResultDto BuildLiveResult(string path, string method, bool ok, int statusCode, long latencyMs, string message) => new()
    {
        Path = path,
        HttpMethod = method,
        Status = ok ? "Healthy" : "Unhealthy",
        IsHealthy = ok,
        CheckMode = "Live Probe",
        HttpStatusCode = statusCode,
        LatencyMs = latencyMs,
        Message = string.IsNullOrWhiteSpace(message) ? (ok ? "OK" : "Failed") : message,
        CheckedAtUtc = DateTime.UtcNow
    };

    private static ApiHealthCheckResultDto BuildRestrictedResult(string path, string method, long latencyMs) => new()
    {
        Path = path,
        HttpMethod = method,
        Status = "Restricted",
        IsHealthy = true,
        CheckMode = "Role Gate",
        HttpStatusCode = 403,
        LatencyMs = latencyMs,
        Message = "SuperAdmin role required (access correctly restricted).",
        CheckedAtUtc = DateTime.UtcNow
    };
}

