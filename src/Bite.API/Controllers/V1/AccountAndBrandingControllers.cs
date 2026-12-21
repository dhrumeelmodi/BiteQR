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

