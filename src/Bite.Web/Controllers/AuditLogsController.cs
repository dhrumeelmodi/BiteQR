using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Constants;
using Bite.Shared.Constants;
using Bite.Shared.Responses;

namespace Bite.Web.Controllers;

[Authorize(Policy = PolicyNames.RequireSuperAdmin)]
[ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
public sealed class AuditLogsController : AdminControllerBase
{
    private readonly ICommonApiService _api;

    public AuditLogsController(ICommonApiService api) => _api = api;

    [HttpGet]
    public IActionResult Index()
    {
        var guard = EnsureAdminToken();
        if (guard is not null) return guard;
        return View();
    }

    [HttpPost]
    public async Task<IActionResult> List([FromBody] AuditLogFilterRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<AuditLogFilterRequestDto, PagedResult<AuditLogDto>>(
            $"{AppConstants.ApiV1Prefix}/audit-logs/list",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    public async Task<IActionResult> Admins(CancellationToken ct)
    {
        var res = await _api.PostAsync<AdminListRequestDto, List<AdminUserDto>>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/get-all",
            new AdminListRequestDto { RestaurantId = GetRestaurantId() },
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }
}

