using Microsoft.AspNetCore.Mvc;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Shared.Constants;

namespace Bite.Web.Controllers;

public sealed class FoodCategoriesController : AdminControllerBase
{
    private readonly ICommonApiService _api;

    public FoodCategoriesController(ICommonApiService api) => _api = api;

    [HttpGet]
    public IActionResult Index()
    {
        var guard = EnsureAdminToken();
        if (guard is not null) return guard;
        return View();
    }

    [HttpPost]
    public async Task<IActionResult> List(CancellationToken ct)
    {
        var res = await _api.PostAsync<CategoryFilterRequestDto, List<CategoryDto>>(
            $"{AppConstants.ApiV1Prefix}/food-categories/get-all",
            new CategoryFilterRequestDto { RestaurantId = GetRestaurantId(), IncludeInactive = true },
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    public async Task<IActionResult> Save([FromBody] CategorySaveRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var endpoint = request.CategoryId > 0
            ? $"{AppConstants.ApiV1Prefix}/food-categories/update"
            : $"{AppConstants.ApiV1Prefix}/food-categories/create";

        var res = await _api.PostAsync<CategorySaveRequestDto, CategoryDto>(endpoint, request, GetAccessToken(), ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    public async Task<IActionResult> Delete([FromBody] CategoryByIdRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<CategoryByIdRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/food-categories/delete",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : Conflict(res);
    }
}

