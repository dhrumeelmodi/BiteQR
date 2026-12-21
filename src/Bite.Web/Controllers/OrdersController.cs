using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Options;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Responses;

namespace Bite.Web.Controllers;

public sealed class OrdersController : AdminControllerBase
{
    private readonly ICommonApiService _api;
    private readonly CacheSettings _cacheSettings;

    public OrdersController(ICommonApiService api, IOptions<CacheSettings> cacheSettings)
    {
        _api = api;
        _cacheSettings = cacheSettings.Value;
    }

    [HttpGet]
    public IActionResult Index()
    {
        var guard = EnsureAdminToken();
        if (guard is not null) return guard;
        ViewData["PollIntervalSeconds"] = Math.Max(5, _cacheSettings.LiveOrderPollIntervalSeconds);
        return View();
    }

    [HttpGet("/Orders/Details/{id:long}")]
    public async Task<IActionResult> Details(long id, CancellationToken ct)
    {
        var guard = EnsureAdminToken();
        if (guard is not null) return guard;

        var res = await _api.PostAsync<OrderByIdRequestDto, OrderDto>(
            $"{AppConstants.ApiV1Prefix}/orders/get-by-id",
            new OrderByIdRequestDto { RestaurantId = GetRestaurantId(), OrderId = id },
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        if (!res.Success || res.Data is null)
        {
            TempData["ErrorMessage"] = res.Message;
            return RedirectToAction(nameof(Index));
        }

        return View(res.Data);
    }

    [HttpPost]
    public async Task<IActionResult> List([FromBody] OrderFilterRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<OrderFilterRequestDto, PagedResult<OrderDto>>(
            $"{AppConstants.ApiV1Prefix}/orders/get-by-status",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    public async Task<IActionResult> UpdateStatus([FromBody] UpdateOrderStatusRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        request.AdminUserId = GetAdminUserId();
        var res = await _api.PostAsync<UpdateOrderStatusRequestDto, OrderDto>(
            $"{AppConstants.ApiV1Prefix}/orders/update-status",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }
}

