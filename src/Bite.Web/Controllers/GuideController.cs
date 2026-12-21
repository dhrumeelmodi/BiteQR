using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Bite.Domain.Constants;

namespace Bite.Web.Controllers;

/// <summary>
/// Admin help pages:
/// - /Guide/Index     -> Plain-English non-technical User & Staff Guide (all admins)
/// - /Guide/Developer -> Technical System Design & Architecture Guide (SuperAdmin)
/// </summary>
public sealed class GuideController : AdminControllerBase
{
    [HttpGet]
    public IActionResult Index()
    {
        var guard = EnsureAdminToken();
        if (guard is not null) return guard;

        ViewData["UserRole"] = User.FindFirst(System.Security.Claims.ClaimTypes.Role)?.Value ?? RoleNames.Admin;
        return View();
    }

    [HttpGet]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public IActionResult Developer()
    {
        var guard = EnsureAdminToken();
        if (guard is not null) return guard;

        return View();
    }
}
