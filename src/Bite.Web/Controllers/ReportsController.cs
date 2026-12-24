using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Options;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Enums;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Web.Models;
using Bite.Web.Services;

namespace Bite.Web.Controllers;

public sealed class ReportsController : AdminControllerBase
{
    private readonly ICommonApiService _api;
    private readonly IReportExportService _exportService;
    private readonly IBrandingService _branding;
    private readonly ApplicationSettings _appSettings;

    public ReportsController(
        ICommonApiService api,
        IReportExportService exportService,
        IBrandingService branding,
        IOptions<ApplicationSettings> appSettings)
    {
        _api = api;
        _exportService = exportService;
        _branding = branding;
        _appSettings = appSettings.Value;
    }

    [HttpGet]
    public IActionResult Index()
    {
        var guard = EnsureAdminToken();
        if (guard is not null) return guard;
        return View(new AdminReportPageViewModel());
    }

    [HttpPost]
    public async Task<IActionResult> Run([FromBody] ReportFilterRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<ReportFilterRequestDto, TabularReportDto>(
            $"{AppConstants.ApiV1Prefix}/reports/run",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    public async Task<IActionResult> Export([FromBody] ReportExportRequestDto request, CancellationToken ct)
    {
        var res = await _api.PostAsync<ReportFilterRequestDto, TabularReportDto>(
            $"{AppConstants.ApiV1Prefix}/reports/run",
            new ReportFilterRequestDto
            {
                RestaurantId = GetRestaurantId(),
                ReportType = request.ReportType,
                ReportDate = request.ReportDate,
                FromDate = request.FromDate,
                ToDate = request.ToDate,
                Year = request.Year
            },
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        if (!res.Success || res.Data is null)
        {
            return BadRequest(res);
        }

        var safeType = (request.ReportType ?? "report").Replace(" ", "-").ToLowerInvariant();
        var stamp = Bite.Shared.Utilities.TimeZoneHelper.NowIst.ToString("yyyyMMdd-HHmm");

        var brandName = (await _branding.GetCurrentAsync(ct)).Name;
        var appName = string.IsNullOrWhiteSpace(_appSettings.ApplicationName) ? "Bite" : _appSettings.ApplicationName;
        var credit = string.IsNullOrWhiteSpace(_appSettings.DevelopedBy) ? _appSettings.DesignedBy : _appSettings.DevelopedBy;
        var footerBrand = string.IsNullOrWhiteSpace(credit) ? appName : $"{appName} • Developed and Designed By {credit}";

        return request.Format switch
        {
            ReportExportFormat.Excel => File(
                _exportService.ExportToExcel(res.Data, brandName, footerBrand),
                "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                $"{safeType}-{stamp}.xlsx"),
            ReportExportFormat.Pdf => File(
                _exportService.ExportToPdf(res.Data, brandName, footerBrand),
                "application/pdf",
                $"{safeType}-{stamp}.pdf"),
            _ => File(
                _exportService.ExportToCsv(res.Data, brandName, footerBrand),
                "text/csv; charset=utf-8",
                $"{safeType}-{stamp}.csv")
        };
    }
}

