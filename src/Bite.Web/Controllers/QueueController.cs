using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Options;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Constants;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Responses;
using Bite.Web.Services;

namespace Bite.Web.Controllers;

public sealed class QueueController : Controller
{
    private readonly ICommonApiService _api;
    private readonly IQrCodeImageService _qrImageService;
    private readonly IBrandingService _branding;
    private readonly ApplicationSettings _appSettings;

    public QueueController(
        ICommonApiService api,
        IQrCodeImageService qrImageService,
        IBrandingService branding,
        IOptions<ApplicationSettings> appSettings)
    {
        _api = api;
        _qrImageService = qrImageService;
        _branding = branding;
        _appSettings = appSettings.Value;
    }

    // ─── PUBLIC / CUSTOMER DOOR QR FLOW ──────────────────────────────────────

    /// <summary>Cafe entrance QR landing route (/q/{token}).</summary>
    [HttpGet]
    [AllowAnonymous]
    public async Task<IActionResult> ScanDoorQr(string token, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(token))
        {
            ViewData["ErrorMessage"] = "Missing waitlist QR token. Please scan the QR code at the cafe entrance.";
            return View("~/Views/Customer/InvalidQr.cshtml");
        }

        var res = await _api.PostAsync<ValidateQueueQrRequestDto, QueueDoorInfoDto>(
            $"{AppConstants.ApiV1Prefix}/queue/validate-qr",
            new ValidateQueueQrRequestDto { Token = token.Trim() },
            cancellationToken: ct);

        if (!res.Success || res.Data is null)
        {
            ViewData["ErrorMessage"] = res.Message;
            return View("~/Views/Customer/InvalidQr.cshtml");
        }

        HttpContext.Session.SetInt32(AppConstants.CustomerSessionQueueRestaurantId, res.Data.RestaurantId);
        return RedirectToAction(nameof(Join));
    }

    [HttpGet]
    [AllowAnonymous]
    public async Task<IActionResult> Join(CancellationToken ct)
    {
        var brand = await _branding.GetCurrentAsync(ct);
        ViewData["RestaurantName"] = brand.Name;
        ViewData["LogoPath"] = string.IsNullOrWhiteSpace(brand.LogoPath) ? "/assets/images/restaurant-logo.svg" : brand.LogoPath;
        ViewData["Tagline"] = brand.Tagline;
        ViewData["ExistingQueueCode"] = HttpContext.Session.GetString(AppConstants.CustomerSessionQueueCode);

        return View();
    }

    [HttpPost]
    [AllowAnonymous]
    public async Task<IActionResult> SubmitJoin([FromBody] QueueJoinRequestDto request, CancellationToken ct)
    {
        var restaurantId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionQueueRestaurantId)
            ?? _appSettings.DefaultRestaurantId;

        if (request is null)
        {
            return BadRequest(ApiResponse.Fail("Invalid request.", ErrorCodes.ValidationFailed));
        }

        request.RestaurantId = restaurantId;
        request.ClientIpAddress = HttpContext.Connection.RemoteIpAddress?.ToString();

        var res = await _api.PostAsync<QueueJoinRequestDto, QueueEntryDto>(
            $"{AppConstants.ApiV1Prefix}/queue/join",
            request,
            cancellationToken: ct);

        if (res.Success && res.Data is not null)
        {
            HttpContext.Session.SetInt32(AppConstants.CustomerSessionQueueRestaurantId, restaurantId);
            HttpContext.Session.SetString(AppConstants.CustomerSessionQueueCode, res.Data.QueueCode);
        }

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpGet]
    [AllowAnonymous]
    public async Task<IActionResult> Status(string queueCode, CancellationToken ct)
    {
        var restaurantId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionQueueRestaurantId)
            ?? _appSettings.DefaultRestaurantId;

        if (string.IsNullOrWhiteSpace(queueCode))
        {
            queueCode = HttpContext.Session.GetString(AppConstants.CustomerSessionQueueCode) ?? string.Empty;
        }
        if (string.IsNullOrWhiteSpace(queueCode))
        {
            return RedirectToAction(nameof(Join));
        }

        var res = await _api.PostAsync<QueueByCodeRequestDto, QueueEntryDto>(
            $"{AppConstants.ApiV1Prefix}/queue/status",
            new QueueByCodeRequestDto { RestaurantId = restaurantId, QueueCode = queueCode.Trim() },
            cancellationToken: ct);

        if (!res.Success || res.Data is null)
        {
            ViewData["ErrorMessage"] = "We could not find that waitlist ticket. Please scan the entrance QR again.";
            return View("~/Views/Customer/InvalidQr.cshtml");
        }

        return View(res.Data);
    }

    [HttpPost]
    [AllowAnonymous]
    public async Task<IActionResult> CheckStatus([FromBody] QueueByCodeRequestDto request, CancellationToken ct)
    {
        var restaurantId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionQueueRestaurantId)
            ?? _appSettings.DefaultRestaurantId;

        var res = await _api.PostAsync<QueueByCodeRequestDto, QueueEntryDto>(
            $"{AppConstants.ApiV1Prefix}/queue/status",
            new QueueByCodeRequestDto { RestaurantId = restaurantId, QueueCode = request?.QueueCode ?? string.Empty },
            cancellationToken: ct);

        return res.Success ? Ok(res) : NotFound(res);
    }

    // ─── ADMIN QUEUE MANAGEMENT ──────────────────────────────────────────────

    [HttpGet]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> Index(CancellationToken ct)
    {
        var token = GetAdminAccessToken();
        if (string.IsNullOrWhiteSpace(token)) return RedirectToAction("Login", "Admin");

        var qrRes = await _api.PostAsync<QueueQrRequestDto, QueueQrTokenDto>(
            $"{AppConstants.ApiV1Prefix}/queue/qr-token",
            new QueueQrRequestDto { RestaurantId = GetAdminRestaurantId() },
            bearerToken: token,
            cancellationToken: ct);

        var baseUrl = ResolvePublicBaseUrl();
        var doorUrl = qrRes.Success && qrRes.Data is not null ? $"{baseUrl}/q/{qrRes.Data.Token}" : string.Empty;
        ViewData["DoorQrUrl"] = doorUrl;
        ViewData["DoorQrVersion"] = qrRes.Data?.Version ?? 1;
        ViewData["DoorQrDataUri"] = string.IsNullOrEmpty(doorUrl) ? string.Empty : _qrImageService.GeneratePngDataUri(doorUrl, 280);
        return View();
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> RegenerateQr(CancellationToken ct)
    {
        var token = GetAdminAccessToken();
        if (string.IsNullOrWhiteSpace(token)) return Unauthorized(ApiResponse.Fail("Session expired.", ErrorCodes.Unauthorized));

        var res = await _api.PostAsync<QueueQrRequestDto, QueueQrTokenDto>(
            $"{AppConstants.ApiV1Prefix}/queue/regenerate-qr",
            new QueueQrRequestDto { RestaurantId = GetAdminRestaurantId() },
            bearerToken: token,
            cancellationToken: ct);

        if (!res.Success || res.Data is null) return BadRequest(res);

        var doorUrl = $"{ResolvePublicBaseUrl()}/q/{res.Data.Token}";
        var dataUri = _qrImageService.GeneratePngDataUri(doorUrl, 280);
        return Ok(ApiResponse<object>.Ok(new
        {
            version = res.Data.Version,
            doorQrUrl = doorUrl,
            doorQrDataUri = dataUri
        }, res.Message));
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> List(CancellationToken ct)
    {
        var res = await _api.PostAsync<QueueListRequestDto, QueueBoardDto>(
            $"{AppConstants.ApiV1Prefix}/queue/list",
            new QueueListRequestDto { RestaurantId = GetAdminRestaurantId() },
            bearerToken: GetAdminAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> UpdateStatus([FromBody] QueueUpdateStatusRequestDto request, CancellationToken ct)
    {
        if (request is null) return BadRequest(ApiResponse.Fail("Invalid request.", ErrorCodes.ValidationFailed));
        request.RestaurantId = GetAdminRestaurantId();

        var res = await _api.PostAsync<QueueUpdateStatusRequestDto, QueueBoardDto>(
            $"{AppConstants.ApiV1Prefix}/queue/update-status",
            request,
            bearerToken: GetAdminAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpGet]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> PrintQr(CancellationToken ct)
    {
        var token = GetAdminAccessToken();
        if (string.IsNullOrWhiteSpace(token)) return RedirectToAction("Login", "Admin");

        var qrRes = await _api.PostAsync<QueueQrRequestDto, QueueQrTokenDto>(
            $"{AppConstants.ApiV1Prefix}/queue/qr-token",
            new QueueQrRequestDto { RestaurantId = GetAdminRestaurantId() },
            bearerToken: token,
            cancellationToken: ct);

        if (!qrRes.Success || qrRes.Data is null) return RedirectToAction(nameof(Index));

        var doorUrl = $"{ResolvePublicBaseUrl()}/q/{qrRes.Data.Token}";
        ViewData["RestaurantName"] = qrRes.Data.RestaurantName;
        ViewData["LogoPath"] = string.IsNullOrWhiteSpace(qrRes.Data.LogoPath) ? "/assets/images/restaurant-logo.svg" : qrRes.Data.LogoPath;
        ViewData["DoorQrUrl"] = doorUrl;
        ViewData["DoorQrDataUri"] = _qrImageService.GeneratePngDataUri(doorUrl, 420);
        return View();
    }

    [HttpGet]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> DownloadQr(CancellationToken ct)
    {
        var token = GetAdminAccessToken();
        if (string.IsNullOrWhiteSpace(token)) return RedirectToAction("Login", "Admin");

        var qrRes = await _api.PostAsync<QueueQrRequestDto, QueueQrTokenDto>(
            $"{AppConstants.ApiV1Prefix}/queue/qr-token",
            new QueueQrRequestDto { RestaurantId = GetAdminRestaurantId() },
            bearerToken: token,
            cancellationToken: ct);

        if (!qrRes.Success || qrRes.Data is null) return NotFound();

        var doorUrl = $"{ResolvePublicBaseUrl()}/q/{qrRes.Data.Token}";
        var png = _qrImageService.GeneratePng(doorUrl, 600);
        return File(png, "image/png", "Waitlist-Door-QR.png");
    }

    private string? GetAdminAccessToken() => HttpContext.Session.GetString(AppConstants.AdminSessionAccessToken);

    private int GetAdminRestaurantId() =>
        HttpContext.Session.GetInt32(AppConstants.AdminSessionRestaurantId) ?? _appSettings.DefaultRestaurantId;

    private string ResolvePublicBaseUrl()
    {
        if (!string.IsNullOrWhiteSpace(_appSettings.PublicBaseUrl))
        {
            return _appSettings.PublicBaseUrl.TrimEnd('/');
        }
        return $"{Request.Scheme}://{Request.Host}".TrimEnd('/');
    }
}
