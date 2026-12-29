using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Constants;
using Bite.Shared.Constants;

namespace Bite.API.Controllers.V1;

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/open-menu")]
public sealed class OpenMenuController : ControllerBase
{
    private readonly IOpenMenuService _openMenuService;

    public OpenMenuController(IOpenMenuService openMenuService) => _openMenuService = openMenuService;

    [HttpPost("menu")]
    [AllowAnonymous]
    public async Task<IActionResult> GetPublicMenu([FromBody] OpenMenuRequestDto request, CancellationToken ct)
    {
        var result = await _openMenuService.GetPublicOpenMenuAsync(request.RestaurantId, ct);
        return result.Success ? Ok(result) : NotFound(result);
    }

    [HttpPost("settings")]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> GetSettings([FromBody] OpenMenuRequestDto request, CancellationToken ct)
    {
        var result = await _openMenuService.GetSettingsAsync(request.RestaurantId, ct);
        return Ok(result);
    }

    [HttpPost("update-settings")]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> UpdateSettings([FromBody] UpdateOpenMenuSettingsRequestDto request, CancellationToken ct)
    {
        request.AdminUserId = int.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : null;
        var result = await _openMenuService.UpdateSettingsAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }
}

