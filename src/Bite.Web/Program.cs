using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Http.Features;
using Microsoft.AspNetCore.HttpOverrides;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.ResponseCompression;
using System.IO.Compression;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Constants;
using Bite.Infrastructure.Exports;
using Bite.Infrastructure.Files;
using Bite.Infrastructure.QrCode;
using Bite.Infrastructure.Security;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Web.Middleware;
using Bite.Web.Services;

var builder = WebApplication.CreateBuilder(args);

builder.WebHost.ConfigureKestrel(options =>
{
    options.AddServerHeader = false;
    options.Limits.MaxRequestBodySize = 55 * 1024 * 1024; // 55 MB (allows 50 MB recipe videos + multipart overhead)
});

builder.Services.Configure<FormOptions>(options =>
{
    options.MultipartBodyLengthLimit = 55 * 1024 * 1024;
});

// Strongly typed options
builder.Services.Configure<ApiSettings>(builder.Configuration.GetSection(ApiSettings.SectionName));
builder.Services.Configure<EncryptionSettings>(builder.Configuration.GetSection(EncryptionSettings.SectionName));
builder.Services.Configure<CacheSettings>(builder.Configuration.GetSection(CacheSettings.SectionName));
builder.Services.Configure<ApplicationSettings>(builder.Configuration.GetSection(ApplicationSettings.SectionName));

// MVC with strict global antiforgery on unsafe methods
builder.Services.AddControllersWithViews(options =>
{
    options.Filters.Add(new AutoValidateAntiforgeryTokenAttribute());
});

builder.Services.AddAntiforgery(options =>
{
    options.HeaderName = AppConstants.AntiforgeryHeader;
    options.Cookie.Name = "__Host-Bite-AF";
    options.Cookie.HttpOnly = true;
    options.Cookie.SameSite = SameSiteMode.Strict;
    options.Cookie.SecurePolicy = CookieSecurePolicy.Always;
});

// Fast Brotli + Gzip compression for mobile/Cloudflare payloads (~65-80% smaller HTML/CSS/JS/SVG/fonts)
builder.Services.AddResponseCompression(options =>
{
    options.EnableForHttps = true;
    options.Providers.Add<BrotliCompressionProvider>();
    options.Providers.Add<GzipCompressionProvider>();
    options.MimeTypes = ResponseCompressionDefaults.MimeTypes.Concat([
        "image/svg+xml",
        "font/ttf",
        "font/woff2",
        "application/manifest+json",
        "application/javascript",
        "text/javascript"
    ]);
});
builder.Services.Configure<BrotliCompressionProviderOptions>(o => o.Level = CompressionLevel.Fastest);
builder.Services.Configure<GzipCompressionProviderOptions>(o => o.Level = CompressionLevel.Fastest);

builder.Services.AddHttpContextAccessor();
builder.Services.AddMemoryCache();
builder.Services.AddDistributedMemoryCache();

var sessionTimeoutMinutes = builder.Configuration.GetValue<int>($"{ApplicationSettings.SectionName}:SessionTimeoutMinutes", 60);
builder.Services.AddSession(options =>
{
    options.IdleTimeout = TimeSpan.FromMinutes(Math.Max(15, sessionTimeoutMinutes));
    options.Cookie.Name = "__Host-Bite-Sess";
    options.Cookie.HttpOnly = true;
    options.Cookie.IsEssential = true;
    options.Cookie.SameSite = SameSiteMode.Lax;
    options.Cookie.SecurePolicy = CookieSecurePolicy.Always;
});

// Cookie Authentication for Admin panel (NO ?ReturnUrl= query string on redirect!)
builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(options =>
    {
        options.Cookie.Name = "__Host-Bite-Auth";
        options.Cookie.HttpOnly = true;
        options.Cookie.SameSite = SameSiteMode.Strict;
        options.Cookie.SecurePolicy = CookieSecurePolicy.Always;
        options.ExpireTimeSpan = TimeSpan.FromHours(8);
        options.SlidingExpiration = true;
        options.LoginPath = "/Admin/Login";
        options.AccessDeniedPath = "/Home/AccessDenied";
        options.Events = new CookieAuthenticationEvents
        {
            OnRedirectToLogin = ctx =>
            {
                var isAjax = string.Equals(ctx.Request.Headers["X-Requested-With"], "XMLHttpRequest", StringComparison.OrdinalIgnoreCase);
                if (isAjax)
                {
                    ctx.Response.StatusCode = StatusCodes.Status401Unauthorized;
                }
                else
                {
                    // Redirect cleanly WITHOUT appending ?ReturnUrl=
                    ctx.Response.Redirect("/Admin/Login");
                }
                return Task.CompletedTask;
            },
            OnRedirectToAccessDenied = ctx =>
            {
                ctx.Response.Redirect("/Home/AccessDenied");
                return Task.CompletedTask;
            }
        };
    });

builder.Services.AddAuthorizationBuilder()
    .AddPolicy(PolicyNames.RequireAdmin, p => p.RequireRole(RoleNames.SuperAdmin, RoleNames.Admin))
    .AddPolicy(PolicyNames.RequireSuperAdmin, p => p.RequireRole(RoleNames.SuperAdmin));

// Centralized API Client via IHttpClientFactory (reuses keep-alive TLS connections)
builder.Services.AddHttpClient(CommonApiService.NamedClient, (sp, client) =>
{
    var baseUrl = builder.Configuration[$"{ApiSettings.SectionName}:BaseUrl"];
    if (string.IsNullOrWhiteSpace(baseUrl))
    {
        throw new InvalidOperationException("ApiSettings:BaseUrl must be configured in appsettings.json or environment variables.");
    }
    client.BaseAddress = new Uri(baseUrl.TrimEnd('/') + "/");
    var timeout = builder.Configuration.GetValue<int>($"{ApiSettings.SectionName}:TimeoutSeconds", 30);
    client.Timeout = TimeSpan.FromSeconds(Math.Max(5, timeout));
}).ConfigurePrimaryHttpMessageHandler(() => new SocketsHttpHandler
{
    PooledConnectionLifetime = TimeSpan.FromMinutes(5),
    PooledConnectionIdleTimeout = TimeSpan.FromMinutes(2),
    MaxConnectionsPerServer = 64
});

// Free public India Post PIN Code & City lookup API (proxied server-side to preserve strict CSP)
builder.Services.AddHttpClient("PostalPincodeApi", client =>
{
    client.BaseAddress = new Uri("https://api.postalpincode.in/");
    client.Timeout = TimeSpan.FromSeconds(6);
    client.DefaultRequestHeaders.UserAgent.ParseAdd("BiteQR/1.0");
});

// Secondary free PIN Code fallback API (used only if India Post has no record)
builder.Services.AddHttpClient("ZippopotamApi", client =>
{
    client.BaseAddress = new Uri("https://api.zippopotam.us/");
    client.Timeout = TimeSpan.FromSeconds(5);
    client.DefaultRequestHeaders.UserAgent.ParseAdd("BiteQR/1.0");
});

// Shared Infrastructure services used by Web layer
builder.Services.AddSingleton<IHmacSigner, HmacSigner>();
builder.Services.AddSingleton<IAesGcmProtector, AesGcmProtector>();
builder.Services.AddSingleton<IQrCodeImageService, QrCodeImageService>();
builder.Services.AddSingleton<IFileSecurityValidator, FileSecurityValidator>();
builder.Services.AddSingleton<IReportExportService, ReportExportService>();
builder.Services.AddScoped<ICommonApiService, CommonApiService>();
builder.Services.AddSingleton<IBrandingService, BrandingService>();

var app = builder.Build();

// Trust reverse-proxy headers (Cloudflare Tunnel / Nginx) so Scheme=https and client IP resolve accurately
var forwardedHeadersOptions = new ForwardedHeadersOptions
{
    ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto
};
forwardedHeadersOptions.KnownIPNetworks.Clear();
forwardedHeadersOptions.KnownProxies.Clear();
app.UseForwardedHeaders(forwardedHeadersOptions);

app.UseMiddleware<WebExceptionMiddleware>();
app.UseMiddleware<WebSecurityHeadersMiddleware>();
app.UseMiddleware<NoCacheMiddleware>();

if (!app.Environment.IsDevelopment())
{
    app.UseHsts();
}

app.UseResponseCompression();
app.UseHttpsRedirection();
app.UseStaticFiles(new StaticFileOptions
{
    OnPrepareResponse = ctx =>
    {
        var req = ctx.Context.Request;
        var path = req.Path.Value ?? string.Empty;
        var hasVersion = req.Query.ContainsKey("v");

        // Long-cache versioned assets, fonts, vendor libs, and static images for instant mobile navigation
        if (hasVersion
            || path.StartsWith("/assets/fonts/", StringComparison.OrdinalIgnoreCase)
            || path.StartsWith("/assets/images/", StringComparison.OrdinalIgnoreCase)
            || path.EndsWith(".woff2", StringComparison.OrdinalIgnoreCase)
            || path.EndsWith(".ttf", StringComparison.OrdinalIgnoreCase)
            || path.Contains(".min.", StringComparison.OrdinalIgnoreCase))
        {
            ctx.Context.Response.Headers["Cache-Control"] = hasVersion
                ? "public, max-age=31536000, immutable"
                : "public, max-age=604800";
        }
        else if (path.StartsWith("/js/", StringComparison.OrdinalIgnoreCase)
                 || path.StartsWith("/css/", StringComparison.OrdinalIgnoreCase)
                 || path.EndsWith("/site.css", StringComparison.OrdinalIgnoreCase)
                 || path.EndsWith("/app-ajax.js", StringComparison.OrdinalIgnoreCase))
        {
            ctx.Context.Response.Headers["Cache-Control"] = "public, max-age=120, must-revalidate";
        }
    }
});
app.UseRouting();
app.UseSession();
app.UseAuthentication();
app.UseAuthorization();

// Clean route-segment QR entry points (ZERO query strings!)
app.MapControllerRoute(
    name: "open_menu",
    pattern: "menu",
    defaults: new { controller = "OpenMenu", action = "Public" });

app.MapControllerRoute(
    name: "qr_landing",
    pattern: "m/{token}",
    defaults: new { controller = "Customer", action = "ScanQr" });

app.MapControllerRoute(
    name: "queue_qr_landing",
    pattern: "q/{token}",
    defaults: new { controller = "Queue", action = "ScanDoorQr" });

app.MapControllerRoute(
    name: "queue_status",
    pattern: "Queue/Status/{queueCode}",
    defaults: new { controller = "Queue", action = "Status" });

app.MapControllerRoute(
    name: "order_confirmation",
    pattern: "Customer/OrderConfirmation/{orderNumber}",
    defaults: new { controller = "Customer", action = "OrderConfirmation" });

app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}");

app.Run();
