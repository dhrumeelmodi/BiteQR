using System.Security.Claims;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Options;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Constants;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Responses;
using Bite.Shared.Utilities;
using Bite.Web.Services;

namespace Bite.Web.Controllers;

public sealed class AccountController : Controller
{
    private const string ResetEmailSessionKey = "Account.ResetEmail";
    private const string ResetTicketSessionKey = "Account.ResetTicket";

    private readonly ICommonApiService _api;
    private readonly IBrandingService _branding;
    private readonly IFileSecurityValidator _fileValidator;
    private readonly IWebHostEnvironment _env;
    private readonly ApplicationSettings _appSettings;

    public AccountController(
        ICommonApiService api,
        IBrandingService branding,
        IFileSecurityValidator fileValidator,
        IWebHostEnvironment env,
        IOptions<ApplicationSettings> appSettings)
    {
        _api = api;
        _branding = branding;
        _fileValidator = fileValidator;
        _env = env;
        _appSettings = appSettings.Value;
    }

    // ------------------ ADMIN PROFILE & BRANDING ------------------
    [HttpGet]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Profile()
    {
        if (string.IsNullOrWhiteSpace(GetAccessToken())) return RedirectToAction("Login", "Admin");
        ViewData["IsSuperAdmin"] = User.IsInRole(RoleNames.SuperAdmin);
        return View();
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> GetMyProfile(CancellationToken ct)
    {
        var res = await _api.PostAsync<AdminByIdRequestDto, AdminUserDto>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/my-profile",
            new AdminByIdRequestDto { RestaurantId = GetRestaurantId(), AdminUserId = GetAdminUserId() },
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> UpdateMyProfile([FromBody] UpdateAdminProfileRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        request.AdminUserId = GetAdminUserId();
        var res = await _api.PostAsync<UpdateAdminProfileRequestDto, AdminUserDto>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/update-my-profile",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        if (res.Success && res.Data is not null)
        {
            HttpContext.Session.SetString(AppConstants.AdminSessionDisplayName, res.Data.FullName);
            // Refresh authentication cookie claims so sidebar reflects new name immediately
            var claims = new List<Claim>
            {
                new(ClaimTypes.NameIdentifier, res.Data.AdminUserId.ToString()),
                new(ClaimTypes.Name, res.Data.FullName),
                new(ClaimTypes.Role, res.Data.RoleName),
                new("username", res.Data.Username),
                new("restaurant_id", res.Data.RestaurantId.ToString())
            };
            await HttpContext.SignInAsync(
                CookieAuthenticationDefaults.AuthenticationScheme,
                new ClaimsPrincipal(new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme)),
                new AuthenticationProperties { IsPersistent = false });
        }

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> ChangePassword([FromBody] ChangeAdminPasswordRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        request.AdminUserId = GetAdminUserId();
        var res = await _api.PostAsync<ChangeAdminPasswordRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/change-password",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> GetBranding(CancellationToken ct)
    {
        var brand = await _branding.GetCurrentAsync(ct);
        return Ok(ApiResponse<RestaurantInfoDto>.Ok(brand));
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> UploadLogo(IFormFile? file, CancellationToken ct)
    {
        if (file is null || file.Length == 0)
            return BadRequest(ApiResponse.Fail("Please choose a logo image file.", ErrorCodes.FileValidationFailed));

        await using var stream = file.OpenReadStream();
        var (isValid, error) = await _fileValidator.ValidateImageAsync(stream, file.FileName, file.Length, _appSettings.MaxImageUploadBytes, ct);
        if (!isValid)
            return BadRequest(ApiResponse.Fail(error ?? "Invalid logo image.", ErrorCodes.FileValidationFailed));

        var safeFileName = SafeFileNameHelper.GenerateSafeImageFileName(file.FileName);
        var uploadDir = Path.Combine(_env.WebRootPath, "uploads", "branding");
        Directory.CreateDirectory(uploadDir);
        var targetPath = Path.Combine(uploadDir, safeFileName);

        stream.Position = 0;
        await using (var fs = new FileStream(targetPath, FileMode.CreateNew, FileAccess.Write, FileShare.None, 8192, useAsync: true))
        {
            await stream.CopyToAsync(fs, ct);
        }

        return Ok(ApiResponse<object>.Ok(new { logoPath = $"/uploads/branding/{safeFileName}" }, "Logo uploaded securely. Click Save Restaurant Branding to apply."));
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> UpdateBranding([FromBody] UpdateRestaurantBrandingRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<UpdateRestaurantBrandingRequestDto, RestaurantInfoDto>(
            $"{AppConstants.ApiV1Prefix}/restaurant/update-branding",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        if (res.Success)
        {
            _branding.Invalidate();
        }
        return res.Success ? Ok(res) : BadRequest(res);
    }

    // ------------------ ADMIN TEAM MANAGEMENT ------------------
    [HttpGet]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Admins()
    {
        if (string.IsNullOrWhiteSpace(GetAccessToken())) return RedirectToAction("Login", "Admin");
        ViewData["IsSuperAdmin"] = User.IsInRole(RoleNames.SuperAdmin);
        ViewData["CurrentAdminUserId"] = GetAdminUserId();
        return View();
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> ListAdmins(CancellationToken ct)
    {
        var res = await _api.PostAsync<AdminListRequestDto, List<AdminUserDto>>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/get-all",
            new AdminListRequestDto { RestaurantId = GetRestaurantId() },
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> CreateAdmin([FromBody] CreateAdminRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<CreateAdminRequestDto, AdminUserDto>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/create",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> UpdateAdmin([FromBody] UpdateAdminBySuperAdminRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<UpdateAdminBySuperAdminRequestDto, AdminUserDto>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/update",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> SetAdminActive([FromBody] AdminSetActiveRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<AdminSetActiveRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/set-active",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> UnlockAdmin([FromBody] AdminByIdRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<AdminByIdRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/unlock",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> DeleteAdmin([FromBody] AdminByIdRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<AdminByIdRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/delete",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : Conflict(res);
    }

    // ------------------ FORGOT PASSWORD (EMAIL OTP) ------------------
    [HttpGet]
    [AllowAnonymous]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult ForgotPassword() => View();

    [HttpPost]
    [AllowAnonymous]
    public async Task<IActionResult> SendResetOtp([FromBody] ForgotPasswordSendOtpRequestDto request, CancellationToken ct)
    {
        var email = (request.Email ?? string.Empty).Trim().ToLowerInvariant();
        var res = await _api.PostAsync<ForgotPasswordSendOtpRequestDto, ForgotPasswordSendOtpResponseDto>(
            $"{AppConstants.ApiV1Prefix}/auth/forgot-password/send-otp",
            new ForgotPasswordSendOtpRequestDto
            {
                Email = email,
                SessionBindingId = HttpContext.Session.Id,
                ClientIpAddress = HttpContext.Connection.RemoteIpAddress?.ToString()
            },
            cancellationToken: ct);

        if (res.Success)
        {
            HttpContext.Session.SetString(ResetEmailSessionKey, email);
            HttpContext.Session.Remove(ResetTicketSessionKey);
        }

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [AllowAnonymous]
    public async Task<IActionResult> VerifyResetOtp([FromBody] ForgotPasswordVerifyOtpRequestDto request, CancellationToken ct)
    {
        var email = HttpContext.Session.GetString(ResetEmailSessionKey) ?? (request.Email ?? string.Empty).Trim().ToLowerInvariant();
        var res = await _api.PostAsync<ForgotPasswordVerifyOtpRequestDto, ForgotPasswordVerifyOtpResponseDto>(
            $"{AppConstants.ApiV1Prefix}/auth/forgot-password/verify-otp",
            new ForgotPasswordVerifyOtpRequestDto
            {
                Email = email,
                OtpCode = request.OtpCode?.Trim() ?? string.Empty,
                SessionBindingId = HttpContext.Session.Id
            },
            cancellationToken: ct);

        if (res.Success && res.Data is { Verified: true, ResetTicket.Length: > 0 })
        {
            HttpContext.Session.SetString(ResetTicketSessionKey, res.Data.ResetTicket);
        }

        return res.Success ? Ok(ApiResponse<object>.Ok(new { verified = true }, res.Message)) : BadRequest(res);
    }

    [HttpPost]
    [AllowAnonymous]
    public async Task<IActionResult> ResetPassword([FromBody] ForgotPasswordResetRequestDto request, CancellationToken ct)
    {
        var email = HttpContext.Session.GetString(ResetEmailSessionKey) ?? string.Empty;
        var ticket = HttpContext.Session.GetString(ResetTicketSessionKey) ?? string.Empty;

        var res = await _api.PostAsync<ForgotPasswordResetRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/auth/forgot-password/reset",
            new ForgotPasswordResetRequestDto
            {
                Email = email,
                ResetTicket = ticket,
                SessionBindingId = HttpContext.Session.Id,
                NewPassword = request.NewPassword
            },
            cancellationToken: ct);

        if (res.Success)
        {
            HttpContext.Session.Remove(ResetEmailSessionKey);
            HttpContext.Session.Remove(ResetTicketSessionKey);
        }

        return res.Success ? Ok(res) : BadRequest(res);
    }

    private string? GetAccessToken() => HttpContext.Session.GetString(AppConstants.AdminSessionAccessToken);
    private int GetRestaurantId() => HttpContext.Session.GetInt32(AppConstants.AdminSessionRestaurantId) ?? 1;
    private int GetAdminUserId() => HttpContext.Session.GetInt32(AppConstants.AdminSessionUserId)
        ?? (int.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : 0);
}

