using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Bite.Domain.Constants;
using Bite.Shared.Constants;

namespace Bite.Web.Controllers;

[Authorize(Policy = PolicyNames.RequireAdmin)]
[ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
public abstract class AdminControllerBase : Controller
{
    protected string? GetAccessToken() =>
        HttpContext.Session.GetString(AppConstants.AdminSessionAccessToken);

    protected int GetRestaurantId() =>
        HttpContext.Session.GetInt32(AppConstants.AdminSessionRestaurantId)
        ?? (int.TryParse(User.FindFirst("restaurant_id")?.Value, out var rid) ? rid : 1);

    protected int? GetAdminUserId() =>
        HttpContext.Session.GetInt32(AppConstants.AdminSessionUserId)
        ?? (int.TryParse(User.FindFirst(System.Security.Claims.ClaimTypes.NameIdentifier)?.Value, out var uid) ? uid : null);

    protected IActionResult? EnsureAdminToken()
    {
        if (string.IsNullOrWhiteSpace(GetAccessToken()))
        {
            return RedirectToAction("Login", "Admin");
        }
        return null;
    }
}

