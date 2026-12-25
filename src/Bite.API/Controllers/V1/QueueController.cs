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
[Route(AppConstants.ApiV1Prefix + "/queue")]
public sealed class QueueController : ControllerBase
{
    private readonly IQueueService _queueService;

    public QueueController(IQueueService queueService) => _queueService = queueService;

    [HttpPost("validate-qr")]
    [AllowAnonymous]
    public async Task<IActionResult> ValidateQr([FromBody] ValidateQueueQrRequestDto request, CancellationToken ct)
    {
        var result = await _queueService.ValidateDoorQrTokenAsync(request, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("join")]
    [AllowAnonymous]
    [EnableRateLimiting("orders")]
    public async Task<IActionResult> Join([FromBody] QueueJoinRequestDto request, CancellationToken ct)
    {
        request.ClientIpAddress ??= HttpContext.Connection.RemoteIpAddress?.ToString();
        var result = await _queueService.JoinAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("status")]
    [AllowAnonymous]
    public async Task<IActionResult> Status([FromBody] QueueByCodeRequestDto request, CancellationToken ct)
    {
        var result = await _queueService.GetByCodeAsync(request, ct);
        return result.Success ? Ok(result) : NotFound(result);
    }

    [HttpPost("qr-token")]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> GetQrToken([FromBody] QueueQrRequestDto request, CancellationToken ct)
    {
        var result = await _queueService.GetDoorQrTokenAsync(request.RestaurantId, ct);
        return result.Success ? Ok(result) : NotFound(result);
    }

    [HttpPost("regenerate-qr")]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> RegenerateQr([FromBody] QueueQrRequestDto request, CancellationToken ct)
    {
        request.AdminUserId = int.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : null;
        var result = await _queueService.RegenerateDoorQrTokenAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("list")]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> List([FromBody] QueueListRequestDto request, CancellationToken ct) =>
        Ok(await _queueService.GetTodayBoardAsync(request.RestaurantId, ct));

    [HttpPost("update-status")]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> UpdateStatus([FromBody] QueueUpdateStatusRequestDto request, CancellationToken ct)
    {
        request.AdminUserId = int.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : null;
        var result = await _queueService.UpdateStatusAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }
}

