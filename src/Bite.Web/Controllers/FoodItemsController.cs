using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Options;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Responses;
using Bite.Shared.Utilities;

namespace Bite.Web.Controllers;

public sealed class FoodItemsController : AdminControllerBase
{
    private readonly ICommonApiService _api;
    private readonly IFileSecurityValidator _fileValidator;
    private readonly IWebHostEnvironment _env;
    private readonly ApplicationSettings _appSettings;

    public FoodItemsController(
        ICommonApiService api,
        IFileSecurityValidator fileValidator,
        IWebHostEnvironment env,
        IOptions<ApplicationSettings> appSettings)
    {
        _api = api;
        _fileValidator = fileValidator;
        _env = env;
        _appSettings = appSettings.Value;
    }

    [HttpGet]
    public IActionResult Index()
    {
        var guard = EnsureAdminToken();
        if (guard is not null) return guard;
        return View();
    }

    [HttpPost]
    public async Task<IActionResult> List([FromBody] FoodItemFilterRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<FoodItemFilterRequestDto, PagedResult<FoodItemDto>>(
            $"{AppConstants.ApiV1Prefix}/food-items/get-all",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    public async Task<IActionResult> UploadImage(IFormFile? file, CancellationToken ct)
    {
        if (file is null || file.Length == 0)
        {
            return BadRequest(ApiResponse.Fail("Please choose an image file.", ErrorCodes.FileValidationFailed));
        }

        await using var stream = file.OpenReadStream();
        var (isValid, error) = await _fileValidator.ValidateImageAsync(stream, file.FileName, file.Length, _appSettings.MaxImageUploadBytes, ct);
        if (!isValid)
        {
            return BadRequest(ApiResponse.Fail(error ?? "Invalid image file.", ErrorCodes.FileValidationFailed));
        }

        var safeFileName = SafeFileNameHelper.GenerateSafeImageFileName(file.FileName);
        var uploadDir = Path.Combine(_env.WebRootPath, "uploads", "food-items");
        Directory.CreateDirectory(uploadDir);
        var targetPath = Path.Combine(uploadDir, safeFileName);

        stream.Position = 0;
        await using (var fs = new FileStream(targetPath, FileMode.CreateNew, FileAccess.Write, FileShare.None, 8192, useAsync: true))
        {
            await stream.CopyToAsync(fs, ct);
        }

        return Ok(ApiResponse<object>.Ok(new { imagePath = $"/uploads/food-items/{safeFileName}" }, "Image uploaded securely."));
    }

    [HttpPost]
    [RequestSizeLimit(55 * 1024 * 1024)]
    public async Task<IActionResult> UploadVideo(IFormFile? file, CancellationToken ct)
    {
        if (file is null || file.Length == 0)
        {
            return BadRequest(ApiResponse.Fail("Please choose a video file (MP4 or WEBM).", ErrorCodes.FileValidationFailed));
        }

        await using var stream = file.OpenReadStream();
        var (isValid, error) = await _fileValidator.ValidateVideoAsync(stream, file.FileName, file.Length, _appSettings.MaxVideoUploadBytes, ct);
        if (!isValid)
        {
            return BadRequest(ApiResponse.Fail(error ?? "Invalid video file.", ErrorCodes.FileValidationFailed));
        }

        var safeFileName = SafeFileNameHelper.GenerateSafeVideoFileName(file.FileName);
        var uploadDir = Path.Combine(_env.WebRootPath, "uploads", "food-videos");
        Directory.CreateDirectory(uploadDir);
        var targetPath = Path.Combine(uploadDir, safeFileName);

        stream.Position = 0;
        await using (var fs = new FileStream(targetPath, FileMode.CreateNew, FileAccess.Write, FileShare.None, 81920, useAsync: true))
        {
            await stream.CopyToAsync(fs, ct);
        }

        return Ok(ApiResponse<object>.Ok(new { videoPath = $"/uploads/food-videos/{safeFileName}" }, "Recipe video uploaded securely."));
    }

    [HttpPost]
    public async Task<IActionResult> Save([FromBody] FoodItemSaveRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var endpoint = request.FoodItemId > 0
            ? $"{AppConstants.ApiV1Prefix}/food-items/update"
            : $"{AppConstants.ApiV1Prefix}/food-items/create";

        var res = await _api.PostAsync<FoodItemSaveRequestDto, FoodItemDto>(endpoint, request, GetAccessToken(), ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    public async Task<IActionResult> SetAvailability([FromBody] FoodItemAvailabilityRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<FoodItemAvailabilityRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/food-items/set-availability",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    public async Task<IActionResult> Delete([FromBody] FoodItemByIdRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<FoodItemByIdRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/food-items/delete",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }
}

