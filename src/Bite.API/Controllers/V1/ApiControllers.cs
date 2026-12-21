using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Constants;
using Bite.Shared.Constants;
using Bite.Shared.Responses;

namespace Bite.API.Controllers.V1;

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/auth")]
public sealed class AuthController : ControllerBase
{
    private readonly IAuthService _authService;

    public AuthController(IAuthService authService) => _authService = authService;

    [HttpPost("login")]
    [AllowAnonymous]
    [EnableRateLimiting("auth")]
    public async Task<IActionResult> Login([FromBody] AdminLoginRequestDto request, CancellationToken ct)
    {
        request.ClientIpAddress ??= HttpContext.Connection.RemoteIpAddress?.ToString();
        var result = await _authService.LoginAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : Unauthorized(result);
    }

    [HttpPost("refresh")]
    [AllowAnonymous]
    [EnableRateLimiting("auth")]
    public async Task<IActionResult> Refresh([FromBody] RefreshTokenRequestDto request, CancellationToken ct)
    {
        request.ClientIpAddress ??= HttpContext.Connection.RemoteIpAddress?.ToString();
        var result = await _authService.RefreshAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : Unauthorized(result);
    }

    [HttpPost("logout")]
    [AllowAnonymous]
    public async Task<IActionResult> Logout([FromBody] LogoutRequestDto request, CancellationToken ct)
    {
        var result = await _authService.LogoutAsync(request, ct);
        return Ok(result);
    }
}

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/customer")]
public sealed class CustomerController : ControllerBase
{
    private readonly ITableService _tableService;
    private readonly IFoodItemService _foodItemService;

    public CustomerController(
        ITableService tableService,
        IFoodItemService foodItemService)
    {
        _tableService = tableService;
        _foodItemService = foodItemService;
    }

    [HttpPost("validate-qr")]
    [AllowAnonymous]
    public async Task<IActionResult> ValidateQr([FromBody] ValidateQrRequestDto request, CancellationToken ct)
    {
        var result = await _tableService.ValidateQrTokenAsync(request, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("menu")]
    [AllowAnonymous]
    public async Task<IActionResult> GetPublicMenu([FromBody] PublicMenuRequestDto request, CancellationToken ct)
    {
        var result = await _foodItemService.GetPublicMenuAsync(request, ct);
        return result.Success ? Ok(result) : NotFound(result);
    }
}

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/orders")]
public sealed class OrdersController : ControllerBase
{
    private readonly IOrderService _orderService;

    public OrdersController(IOrderService orderService) => _orderService = orderService;

    [HttpPost("create")]
    [AllowAnonymous]
    [EnableRateLimiting("orders")]
    public async Task<IActionResult> Create([FromBody] CreateOrderRequestDto request, CancellationToken ct)
    {
        request.ClientIpAddress ??= HttpContext.Connection.RemoteIpAddress?.ToString();
        var result = await _orderService.CreateOrderAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("get-by-number")]
    [AllowAnonymous]
    public async Task<IActionResult> GetByNumber([FromBody] OrderByNumberRequestDto request, CancellationToken ct)
    {
        var result = await _orderService.GetByNumberAsync(request, ct);
        return result.Success ? Ok(result) : NotFound(result);
    }

    [HttpPost("get-by-id")]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> GetById([FromBody] OrderByIdRequestDto request, CancellationToken ct)
    {
        var result = await _orderService.GetByIdAsync(request, ct);
        return result.Success ? Ok(result) : NotFound(result);
    }

    [HttpPost("get-by-status")]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> GetByStatus([FromBody] OrderFilterRequestDto request, CancellationToken ct)
    {
        var result = await _orderService.GetByStatusAsync(request, ct);
        return Ok(result);
    }

    [HttpPost("update-status")]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> UpdateStatus([FromBody] UpdateOrderStatusRequestDto request, CancellationToken ct)
    {
        request.AdminUserId = GetAdminUserId(User);
        var result = await _orderService.UpdateStatusAsync(request, HttpContext.TraceIdentifier, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    private static int? GetAdminUserId(ClaimsPrincipal user) =>
        int.TryParse(user.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : null;
}

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/tables")]
[Authorize(Policy = PolicyNames.RequireAdmin)]
public sealed class TablesController : ControllerBase
{
    private readonly ITableService _tableService;

    public TablesController(ITableService tableService) => _tableService = tableService;

    [HttpPost("get-all")]
    public async Task<IActionResult> GetAll([FromBody] TableFilterRequestDto request, CancellationToken ct) =>
        Ok(await _tableService.GetAllAsync(request, ct));

    [HttpPost("get-by-id")]
    public async Task<IActionResult> GetById([FromBody] TableByIdRequestDto request, CancellationToken ct)
    {
        var result = await _tableService.GetByIdAsync(request, ct);
        return result.Success ? Ok(result) : NotFound(result);
    }

    [HttpPost("create")]
    public async Task<IActionResult> Create([FromBody] TableCreateRequestDto request, CancellationToken ct)
    {
        request.AdminUserId = GetAdminUserId(User);
        var result = await _tableService.CreateAsync(request, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("update")]
    public async Task<IActionResult> Update([FromBody] TableUpdateRequestDto request, CancellationToken ct)
    {
        request.AdminUserId = GetAdminUserId(User);
        var result = await _tableService.UpdateAsync(request, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("set-active")]
    public async Task<IActionResult> SetActive([FromBody] TableSetActiveRequestDto request, CancellationToken ct)
    {
        request.AdminUserId = GetAdminUserId(User);
        return Ok(await _tableService.SetActiveAsync(request, ct));
    }

    [HttpPost("delete")]
    public async Task<IActionResult> Delete([FromBody] TableByIdRequestDto request, CancellationToken ct)
    {
        var result = await _tableService.DeleteAsync(request, GetAdminUserId(User), ct);
        return result.Success ? Ok(result) : Conflict(result);
    }

    [HttpPost("generate-qr")]
    public async Task<IActionResult> GenerateQr([FromBody] TableGenerateQrRequestDto request, CancellationToken ct)
    {
        request.AdminUserId = GetAdminUserId(User);
        var result = await _tableService.GenerateOrRegenerateQrAsync(request, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("order-history")]
    public async Task<IActionResult> OrderHistory([FromBody] TableByIdRequestDto request, CancellationToken ct) =>
        Ok(await _tableService.GetOrderHistoryAsync(request, ct));

    private static int? GetAdminUserId(ClaimsPrincipal user) =>
        int.TryParse(user.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : null;
}

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/food-categories")]
[Authorize(Policy = PolicyNames.RequireAdmin)]
public sealed class FoodCategoriesController : ControllerBase
{
    private readonly IFoodCategoryService _service;

    public FoodCategoriesController(IFoodCategoryService service) => _service = service;

    [HttpPost("get-all")]
    public async Task<IActionResult> GetAll([FromBody] CategoryFilterRequestDto request, CancellationToken ct) =>
        Ok(await _service.GetAllAsync(request, ct));

    [HttpPost("get-by-id")]
    public async Task<IActionResult> GetById([FromBody] CategoryByIdRequestDto request, CancellationToken ct)
    {
        var result = await _service.GetByIdAsync(request, ct);
        return result.Success ? Ok(result) : NotFound(result);
    }

    [HttpPost("create")]
    public async Task<IActionResult> Create([FromBody] CategorySaveRequestDto request, CancellationToken ct)
    {
        var result = await _service.CreateAsync(request, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("update")]
    public async Task<IActionResult> Update([FromBody] CategorySaveRequestDto request, CancellationToken ct)
    {
        var result = await _service.UpdateAsync(request, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("delete")]
    public async Task<IActionResult> Delete([FromBody] CategoryByIdRequestDto request, CancellationToken ct)
    {
        var result = await _service.DeleteAsync(request, ct);
        return result.Success ? Ok(result) : Conflict(result);
    }
}

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/food-items")]
[Authorize(Policy = PolicyNames.RequireAdmin)]
public sealed class FoodItemsController : ControllerBase
{
    private readonly IFoodItemService _service;

    public FoodItemsController(IFoodItemService service) => _service = service;

    [HttpPost("get-all")]
    public async Task<IActionResult> GetAll([FromBody] FoodItemFilterRequestDto request, CancellationToken ct) =>
        Ok(await _service.GetAllAsync(request, ct));

    [HttpPost("get-by-id")]
    public async Task<IActionResult> GetById([FromBody] FoodItemByIdRequestDto request, CancellationToken ct)
    {
        var result = await _service.GetByIdAsync(request, ct);
        return result.Success ? Ok(result) : NotFound(result);
    }

    [HttpPost("create")]
    public async Task<IActionResult> Create([FromBody] FoodItemSaveRequestDto request, CancellationToken ct)
    {
        var result = await _service.CreateAsync(request, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("update")]
    public async Task<IActionResult> Update([FromBody] FoodItemSaveRequestDto request, CancellationToken ct)
    {
        var result = await _service.UpdateAsync(request, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("set-availability")]
    public async Task<IActionResult> SetAvailability([FromBody] FoodItemAvailabilityRequestDto request, CancellationToken ct) =>
        Ok(await _service.SetAvailabilityAsync(request, ct));

    [HttpPost("delete")]
    public async Task<IActionResult> Delete([FromBody] FoodItemByIdRequestDto request, CancellationToken ct) =>
        Ok(await _service.DeleteAsync(request, ct));
}

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/dashboard")]
[Authorize(Policy = PolicyNames.RequireAdmin)]
public sealed class DashboardController : ControllerBase
{
    private readonly IDashboardService _service;

    public DashboardController(IDashboardService service) => _service = service;

    [HttpPost("summary")]
    public async Task<IActionResult> Summary([FromBody] DashboardRequestDto request, CancellationToken ct) =>
        Ok(await _service.GetSummaryAsync(request, ct));
}

[ApiController]
[Route(AppConstants.ApiV1Prefix + "/reports")]
[Authorize(Policy = PolicyNames.RequireAdmin)]
public sealed class ReportsController : ControllerBase
{
    private readonly IReportService _service;

    public ReportsController(IReportService service) => _service = service;

    [HttpPost("run")]
    public async Task<IActionResult> Run([FromBody] ReportFilterRequestDto request, CancellationToken ct)
    {
        var result = await _service.GetReportAsync(request, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("daily")]
    public async Task<IActionResult> Daily([FromBody] ReportFilterRequestDto request, CancellationToken ct)
    {
        request.ReportType = "daily";
        var result = await _service.GetReportAsync(request, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("monthly")]
    public async Task<IActionResult> Monthly([FromBody] ReportFilterRequestDto request, CancellationToken ct)
    {
        request.ReportType = "monthly";
        var result = await _service.GetReportAsync(request, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }

    [HttpPost("yearly")]
    public async Task<IActionResult> Yearly([FromBody] ReportFilterRequestDto request, CancellationToken ct)
    {
        request.ReportType = "yearly";
        var result = await _service.GetReportAsync(request, ct);
        return result.Success ? Ok(result) : BadRequest(result);
    }
}

