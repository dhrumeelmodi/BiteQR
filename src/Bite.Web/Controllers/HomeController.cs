using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Options;
using Bite.Shared.Options;

namespace Bite.Web.Controllers;

public sealed class HomeController : Controller
{
    private readonly ApplicationSettings _appSettings;

    public HomeController(IOptions<ApplicationSettings> appSettings)
    {
        _appSettings = appSettings.Value;
    }

    [HttpGet]
    public IActionResult Index()
    {
        ViewData["AppName"] = _appSettings.ApplicationName;
        return View();
    }

    [HttpGet]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Error()
    {
        ViewData["CorrelationId"] = HttpContext.TraceIdentifier;
        return View();
    }

    [HttpGet]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult AccessDenied() => View();
}
