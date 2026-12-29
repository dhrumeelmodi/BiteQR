using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Options;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Constants;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Responses;
using Bite.Web.Services;

namespace Bite.Web.Controllers;

public sealed class OpenMenuController : Controller
{
    private const string OpenMenuCachePrefix = "open_menu_v1:";

    private readonly ICommonApiService _api;
    private readonly IQrCodeImageService _qrImageService;
    private readonly IBrandingService _branding;
    private readonly IMemoryCache _cache;
    private readonly ApplicationSettings _appSettings;

    public OpenMenuController(
        ICommonApiService api,
        IQrCodeImageService qrImageService,
        IBrandingService branding,
        IMemoryCache cache,
        IOptions<ApplicationSettings> appSettings)
    {
        _api = api;
        _qrImageService = qrImageService;
        _branding = branding;
        _cache = cache;
        _appSettings = appSettings.Value;
    }

    // ─── PUBLIC SHAREABLE MENU (/menu) ───────────────────────────────────────

    [HttpGet]
    [AllowAnonymous]
    public async Task<IActionResult> Public(CancellationToken ct)
    {
        var restaurantId = _appSettings.DefaultRestaurantId > 0 ? _appSettings.DefaultRestaurantId : 1;
        var cacheKey = OpenMenuCachePrefix + restaurantId;

        if (!_cache.TryGetValue(cacheKey, out OpenMenuResponseDto? payload) || payload is null)
        {
            var res = await _api.PostAsync<OpenMenuRequestDto, OpenMenuResponseDto>(
                $"{AppConstants.ApiV1Prefix}/open-menu/menu",
                new OpenMenuRequestDto { RestaurantId = restaurantId },
                cancellationToken: ct);

            if (!res.Success || res.Data is null)
            {
                ViewData["ErrorMessage"] = res.Message ?? "We could not load the menu right now. Please try again in a moment.";
                return View("Paused");
            }

            payload = res.Data;
            _cache.Set(cacheKey, payload, TimeSpan.FromSeconds(30));
        }

        if (!payload.IsEnabled || payload.Menu is null)
        {
            var brand = await _branding.GetCurrentAsync(ct);
            ViewData["RestaurantName"] = brand.Name;
            ViewData["ErrorMessage"] = "Our online menu is temporarily paused. Please scan the QR code at your table when you visit us.";
            return View("Paused");
        }

        // Bind Takeaway ordering session so guests on /menu can select items, checkout, and place Takeaway orders.
        // Clear cart only if switching FROM a verified physical dining table INTO Takeaway mode.
        var hadPhysicalTable = HttpContext.Session.GetInt32(AppConstants.CustomerSessionTableId).HasValue;
        if (hadPhysicalTable)
        {
            HttpContext.Session.Remove(AppConstants.CustomerSessionCart);
            HttpContext.Session.Remove(AppConstants.CustomerSessionLastOrderNumber);
        }
        HttpContext.Session.SetInt32(AppConstants.CustomerSessionRestaurantId, restaurantId);
        HttpContext.Session.SetInt32(AppConstants.CustomerSessionIsTakeaway, 1);
        HttpContext.Session.Remove(AppConstants.CustomerSessionTableId);
        HttpContext.Session.SetString(AppConstants.CustomerSessionTableNumber, "TAKEAWAY");
        HttpContext.Session.SetString(AppConstants.CustomerSessionTableLabel, "Takeaway Order");

        var cart = Bite.Web.Helpers.SessionExtensions.GetJson<List<Bite.Web.Models.CartLineItem>>(HttpContext.Session, AppConstants.CustomerSessionCart) ?? [];
        var vm = new Bite.Web.Models.CustomerMenuViewModel
        {
            TableNumber = "TAKEAWAY",
            TableLabel = "Takeaway Order",
            IsTakeaway = true,
            Menu = payload.Menu,
            CartCount = cart.Sum(i => i.Quantity),
            CartTotal = cart.Sum(i => i.LineTotal),
            CartQuantities = cart.GroupBy(i => i.FoodItemId).ToDictionary(g => g.Key, g => g.Sum(x => x.Quantity)),
            CartPreferences = cart.GroupBy(i => i.FoodItemId).ToDictionary(g => g.Key, g => g.First().Preference),
            CartVariants = cart.Where(i => !string.IsNullOrWhiteSpace(i.Variant))
                              .GroupBy(i => i.FoodItemId)
                              .ToDictionary(g => g.Key, g => g.First().Variant!),
            CartNotes = cart.Where(i => !string.IsNullOrWhiteSpace(i.CookingRequest))
                            .GroupBy(i => i.FoodItemId)
                            .ToDictionary(g => g.Key, g => g.First().CookingRequest!)
        };
        return View("~/Views/Customer/Menu.cshtml", vm);
    }

    // ─── ADMIN OPEN MENU MANAGEMENT ──────────────────────────────────────────

    [HttpGet]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> Index(CancellationToken ct)
    {
        var token = GetAdminAccessToken();
        if (string.IsNullOrWhiteSpace(token)) return RedirectToAction("Login", "Admin");

        var settingsRes = await _api.PostAsync<OpenMenuRequestDto, OpenMenuSettingsDto>(
            $"{AppConstants.ApiV1Prefix}/open-menu/settings",
            new OpenMenuRequestDto { RestaurantId = GetAdminRestaurantId() },
            bearerToken: token,
            cancellationToken: ct);

        var openMenuUrl = BuildOpenMenuUrl();
        var brand = await _branding.GetCurrentAsync(ct);
        var shareText = $"Check out the menu for {brand.Name}: {openMenuUrl}";

        ViewData["IsEnabled"] = settingsRes.Success && settingsRes.Data is not null ? settingsRes.Data.IsEnabled : true;
        ViewData["OpenMenuUrl"] = openMenuUrl;
        ViewData["OpenMenuQrDataUri"] = _qrImageService.GeneratePngDataUri(openMenuUrl, 280);
        ViewData["WhatsAppShareUrl"] = $"https://wa.me/?text={Uri.EscapeDataString(shareText)}";
        ViewData["RestaurantName"] = brand.Name;
        return View();
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> SetEnabled([FromBody] UpdateOpenMenuSettingsRequestDto request, CancellationToken ct)
    {
        var token = GetAdminAccessToken();
        if (string.IsNullOrWhiteSpace(token))
            return Unauthorized(ApiResponse.Fail("Session expired. Please sign in again.", ErrorCodes.Unauthorized));

        var restaurantId = GetAdminRestaurantId();
        var res = await _api.PostAsync<UpdateOpenMenuSettingsRequestDto, OpenMenuSettingsDto>(
            $"{AppConstants.ApiV1Prefix}/open-menu/update-settings",
            new UpdateOpenMenuSettingsRequestDto
            {
                RestaurantId = restaurantId,
                IsEnabled = request?.IsEnabled ?? false
            },
            bearerToken: token,
            cancellationToken: ct);

        if (res.Success)
        {
            _cache.Remove(OpenMenuCachePrefix + restaurantId);
            _cache.Remove(OpenMenuCachePrefix + (_appSettings.DefaultRestaurantId > 0 ? _appSettings.DefaultRestaurantId : 1));
        }

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpGet]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> PrintQr(CancellationToken ct)
    {
        var brand = await _branding.GetCurrentAsync(ct);
        var openMenuUrl = BuildOpenMenuUrl();
        ViewData["RestaurantName"] = brand.Name;
        ViewData["LogoPath"] = string.IsNullOrWhiteSpace(brand.LogoPath) ? "/assets/images/restaurant-logo.svg" : brand.LogoPath;
        ViewData["OpenMenuUrl"] = openMenuUrl;
        ViewData["OpenMenuQrDataUri"] = _qrImageService.GeneratePngDataUri(openMenuUrl, 480);
        return View();
    }

    [HttpGet]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public IActionResult DownloadQr()
    {
        var openMenuUrl = BuildOpenMenuUrl();
        var bytes = _qrImageService.GeneratePng(openMenuUrl, 600);
        return File(bytes, "image/png", "bite-open-menu-qr.png");
    }

    private string BuildOpenMenuUrl()
    {
        var configured = _appSettings.PublicBaseUrl?.Trim().TrimEnd('/');
        if (!string.IsNullOrWhiteSpace(configured)
            && !configured.Contains("localhost", StringComparison.OrdinalIgnoreCase))
        {
            return $"{configured}/menu";
        }
        return $"{Request.Scheme}://{Request.Host}/menu";
    }

    private string? GetAdminAccessToken() => HttpContext.Session.GetString(AppConstants.AdminSessionAccessToken);
    private int GetAdminRestaurantId() => HttpContext.Session.GetInt32(AppConstants.AdminSessionRestaurantId) ?? _appSettings.DefaultRestaurantId;
}

