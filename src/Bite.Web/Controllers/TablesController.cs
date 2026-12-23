using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Options;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Web.Models;
using Bite.Web.Services;

namespace Bite.Web.Controllers;

public sealed class TablesController : AdminControllerBase
{
    private readonly ICommonApiService _api;
    private readonly IQrCodeImageService _qrImageService;
    private readonly IBrandingService _branding;
    private readonly ApplicationSettings _appSettings;

    public TablesController(
        ICommonApiService api,
        IQrCodeImageService qrImageService,
        IBrandingService branding,
        IOptions<ApplicationSettings> appSettings)
    {
        _api = api;
        _qrImageService = qrImageService;
        _branding = branding;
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
    public async Task<IActionResult> List(CancellationToken ct)
    {
        var res = await _api.PostAsync<TableFilterRequestDto, List<TableDto>>(
            $"{AppConstants.ApiV1Prefix}/tables/get-all",
            new TableFilterRequestDto { RestaurantId = GetRestaurantId(), IncludeInactive = true },
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] TableCreateRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<TableCreateRequestDto, TableDto>(
            $"{AppConstants.ApiV1Prefix}/tables/create",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    public async Task<IActionResult> Update([FromBody] TableUpdateRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<TableUpdateRequestDto, TableDto>(
            $"{AppConstants.ApiV1Prefix}/tables/update",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    public async Task<IActionResult> ToggleActive([FromBody] TableSetActiveRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<TableSetActiveRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/tables/set-active",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    public async Task<IActionResult> Delete([FromBody] TableByIdRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<TableByIdRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/tables/delete",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : Conflict(res);
    }

    [HttpPost]
    public async Task<IActionResult> RegenerateQr([FromBody] TableGenerateQrRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<TableGenerateQrRequestDto, TableDto>(
            $"{AppConstants.ApiV1Prefix}/tables/generate-qr",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    public async Task<IActionResult> History([FromBody] TableByIdRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<TableByIdRequestDto, List<TableOrderHistoryItemDto>>(
            $"{AppConstants.ApiV1Prefix}/tables/order-history",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpGet("/Tables/PrintQr/{id:int}")]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public async Task<IActionResult> PrintQr(int id, CancellationToken ct)
    {
        var guard = EnsureAdminToken();
        if (guard is not null) return guard;

        var res = await _api.PostAsync<TableByIdRequestDto, TableDto>(
            $"{AppConstants.ApiV1Prefix}/tables/get-by-id",
            new TableByIdRequestDto { RestaurantId = GetRestaurantId(), TableId = id },
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        if (!res.Success || res.Data is null)
        {
            return RedirectToAction(nameof(Index));
        }

        var table = res.Data;
        if (string.IsNullOrWhiteSpace(table.QrToken))
        {
            var gen = await _api.PostAsync<TableGenerateQrRequestDto, TableDto>(
                $"{AppConstants.ApiV1Prefix}/tables/generate-qr",
                new TableGenerateQrRequestDto { RestaurantId = GetRestaurantId(), TableId = id },
                bearerToken: GetAccessToken(),
                cancellationToken: ct);
            if (!gen.Success || gen.Data is null) return RedirectToAction(nameof(Index));
            table = gen.Data;
        }

        var qrUrl = BuildQrUrl(table.QrToken!);
        var brand = await _branding.GetCurrentAsync(ct);
        return View(new TableQrPrintViewModel
        {
            RestaurantName = brand.Name,
            LogoPath = brand.LogoPath ?? _appSettings.DefaultLogoPath,
            TableNumber = table.TableNumber,
            TableLabel = table.TableLabel,
            Capacity = table.Capacity,
            FloorZone = table.FloorZone,
            Version = table.ActiveQrVersion ?? 1,
            QrUrl = qrUrl,
            QrImageDataUri = _qrImageService.GeneratePngDataUri(qrUrl, 520)
        });
    }

    [HttpGet("/Tables/DownloadQr/{id:int}")]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public async Task<IActionResult> DownloadQr(int id, CancellationToken ct)
    {
        var guard = EnsureAdminToken();
        if (guard is not null) return guard;

        var res = await _api.PostAsync<TableByIdRequestDto, TableDto>(
            $"{AppConstants.ApiV1Prefix}/tables/get-by-id",
            new TableByIdRequestDto { RestaurantId = GetRestaurantId(), TableId = id },
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        if (!res.Success || res.Data is null || string.IsNullOrWhiteSpace(res.Data.QrToken))
        {
            return RedirectToAction(nameof(Index));
        }

        var png = _qrImageService.GeneratePng(BuildQrUrl(res.Data.QrToken), 760);
        return File(png, "image/png", $"QR-Table-{res.Data.TableNumber}-v{res.Data.ActiveQrVersion ?? 1}.png");
    }

    private string BuildQrUrl(string token)
    {
        var origin = !string.IsNullOrWhiteSpace(_appSettings.PublicBaseUrl)
            ? _appSettings.PublicBaseUrl.TrimEnd('/')
            : $"{Request.Scheme}://{Request.Host}";
        return $"{origin}/m/{token}";
    }
}

