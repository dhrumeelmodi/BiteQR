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
using Bite.Web.Models;

namespace Bite.Web.Controllers;

public sealed class AdminController : Controller
{
    private readonly ICommonApiService _api;
    private readonly CacheSettings _cacheSettings;

    public AdminController(ICommonApiService api, IOptions<CacheSettings> cacheSettings)
    {
        _api = api;
        _cacheSettings = cacheSettings.Value;
    }

    [HttpGet]
    [AllowAnonymous]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Login()
    {
        if (User.Identity?.IsAuthenticated == true && !string.IsNullOrWhiteSpace(HttpContext.Session.GetString(AppConstants.AdminSessionAccessToken)))
        {
            return RedirectToAction(nameof(Dashboard));
        }

        return View(new AdminLoginViewModel());
    }

    [HttpPost]
    [AllowAnonymous]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public async Task<IActionResult> Login(AdminLoginViewModel model, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(model.UsernameOrEmail) || string.IsNullOrWhiteSpace(model.Password))
        {
            model.ErrorMessage = "Please enter your username/email and password.";
            return View(model);
        }

        var res = await _api.PostAsync<AdminLoginRequestDto, AdminLoginResponseDto>(
            $"{AppConstants.ApiV1Prefix}/auth/login",
            new AdminLoginRequestDto
            {
                UsernameOrEmail = model.UsernameOrEmail.Trim(),
                Password = model.Password,
                ClientIpAddress = HttpContext.Connection.RemoteIpAddress?.ToString()
            },
            cancellationToken: ct);

        if (!res.Success || res.Data is null)
        {
            model.ErrorMessage = res.Message;
            model.Password = string.Empty;
            return View(model);
        }

        // Store JWT tokens strictly server-side in session (never exposed to browser JS)
        HttpContext.Session.SetString(AppConstants.AdminSessionAccessToken, res.Data.AccessToken);
        HttpContext.Session.SetString(AppConstants.AdminSessionRefreshToken, res.Data.RefreshToken);
        HttpContext.Session.SetString(AppConstants.AdminSessionTokenExpiryUtc, res.Data.AccessTokenExpiresAtUtc.ToString("O"));
        HttpContext.Session.SetInt32(AppConstants.AdminSessionRestaurantId, res.Data.RestaurantId);
        HttpContext.Session.SetInt32(AppConstants.AdminSessionUserId, res.Data.AdminUserId);
        HttpContext.Session.SetString(AppConstants.AdminSessionDisplayName, res.Data.FullName);
        HttpContext.Session.SetString(AppConstants.AdminSessionRole, res.Data.RoleName);

        var claims = new List<Claim>
        {
            new(ClaimTypes.NameIdentifier, res.Data.AdminUserId.ToString()),
            new(ClaimTypes.Name, res.Data.FullName),
            new(ClaimTypes.Role, res.Data.RoleName),
            new("username", res.Data.Username),
            new("restaurant_id", res.Data.RestaurantId.ToString())
        };

        var identity = new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme);
        await HttpContext.SignInAsync(
            CookieAuthenticationDefaults.AuthenticationScheme,
            new ClaimsPrincipal(identity),
            new AuthenticationProperties { IsPersistent = false });

        return RedirectToAction(nameof(Dashboard));
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> Logout(CancellationToken ct)
    {
        var refreshToken = HttpContext.Session.GetString(AppConstants.AdminSessionRefreshToken);
        if (!string.IsNullOrWhiteSpace(refreshToken))
        {
            await _api.PostAsync<LogoutRequestDto, object?>(
                $"{AppConstants.ApiV1Prefix}/auth/logout",
                new LogoutRequestDto { RefreshToken = refreshToken },
                cancellationToken: ct);
        }

        HttpContext.Session.Clear();
        await HttpContext.SignOutAsync(CookieAuthenticationDefaults.AuthenticationScheme);
        Response.Headers["Cache-Control"] = "no-store, no-cache, must-revalidate, max-age=0, private";
        Response.Headers["Pragma"] = "no-cache";
        Response.Headers["Expires"] = "-1";
        Response.Headers["Clear-Site-Data"] = "\"cache\", \"cookies\", \"storage\"";
        return RedirectToAction(nameof(Login));
    }

    [HttpGet]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Dashboard()
    {
        if (string.IsNullOrWhiteSpace(HttpContext.Session.GetString(AppConstants.AdminSessionAccessToken)))
        {
            return RedirectToAction(nameof(Login));
        }

        ViewData["PollIntervalSeconds"] = Math.Max(5, _cacheSettings.LiveOrderPollIntervalSeconds);
        return View();
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public async Task<IActionResult> GetDashboardSummary(CancellationToken ct)
    {
        var token = HttpContext.Session.GetString(AppConstants.AdminSessionAccessToken);
        var restaurantId = HttpContext.Session.GetInt32(AppConstants.AdminSessionRestaurantId) ?? 1;
        if (string.IsNullOrWhiteSpace(token))
        {
            return Unauthorized(ApiResponse.Fail("Session expired. Please sign in again.", ErrorCodes.Unauthorized));
        }

        var res = await _api.PostAsync<DashboardRequestDto, DashboardSummaryDto>(
            $"{AppConstants.ApiV1Prefix}/dashboard/summary",
            new DashboardRequestDto { RestaurantId = restaurantId },
            bearerToken: token,
            cancellationToken: ct);

        return res.Success ? Ok(res) : StatusCode(StatusCodes.Status502BadGateway, res);
    }
}

