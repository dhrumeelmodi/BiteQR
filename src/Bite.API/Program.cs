using System.Security.Claims;
using System.Text;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.IdentityModel.Tokens;
using Bite.API.Data;
using Bite.API.Middleware;
using Bite.API.Security;
using Bite.Application.Interfaces;
using Bite.Application.Services;
using Bite.Domain.Constants;
using Bite.Infrastructure.Email;
using Bite.Infrastructure.Notifications;
using Bite.Infrastructure.Security;
using Bite.Shared.Options;

var builder = WebApplication.CreateBuilder(args);

// Suppress Server header disclosure
builder.WebHost.ConfigureKestrel(options =>
{
    options.AddServerHeader = false;
    options.Limits.MaxRequestBodySize = 2 * 1024 * 1024; // 2 MB strict API body limit
});

// Bind strongly typed configuration sections
builder.Services.Configure<JwtSettings>(builder.Configuration.GetSection(JwtSettings.SectionName));
builder.Services.Configure<EncryptionSettings>(builder.Configuration.GetSection(EncryptionSettings.SectionName));
builder.Services.Configure<OtpSettings>(builder.Configuration.GetSection(OtpSettings.SectionName));
builder.Services.Configure<EmailSettings>(builder.Configuration.GetSection(EmailSettings.SectionName));
builder.Services.Configure<ApiSettings>(builder.Configuration.GetSection(ApiSettings.SectionName));
builder.Services.Configure<CacheSettings>(builder.Configuration.GetSection(CacheSettings.SectionName));
builder.Services.Configure<ApplicationSettings>(builder.Configuration.GetSection(ApplicationSettings.SectionName));

// Controllers & OpenAPI
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

// Centralized database executor (ONLY class allowed to open MySqlConnection)
builder.Services.AddScoped<IDatabaseExecutor, SecureDatabaseExecutor>();

// Security & Infrastructure DI
builder.Services.AddSingleton<IPasswordHasher, PasswordHasher>();
builder.Services.AddSingleton<IAesGcmProtector, AesGcmProtector>();
builder.Services.AddSingleton<IHmacSigner, HmacSigner>();
builder.Services.AddSingleton<IQrTokenService, QrTokenService>();
builder.Services.AddSingleton<IJwtTokenService, JwtTokenService>();
builder.Services.AddSingleton<IOrderNotificationBroadcaster, InProcessOrderNotificationBroadcaster>();

// Email Provider selection strictly via configuration (used for Admin Forgot-Password OTP).
// Never silently falls back to Mock; missing/invalid provider fails fast at startup.
var emailProviderName = builder.Configuration[$"{EmailSettings.SectionName}:Provider"]?.Trim();
if (string.Equals(emailProviderName, "Smtp", StringComparison.OrdinalIgnoreCase))
{
    var smtpHost = builder.Configuration[$"{EmailSettings.SectionName}:SmtpHost"];
    var fromEmail = builder.Configuration[$"{EmailSettings.SectionName}:FromEmail"];
    if (string.IsNullOrWhiteSpace(smtpHost) || string.IsNullOrWhiteSpace(fromEmail))
    {
        throw new InvalidOperationException("EmailSettings:SmtpHost and EmailSettings:FromEmail must be configured when EmailSettings:Provider is 'Smtp'.");
    }
    builder.Services.AddScoped<IEmailSender, SmtpEmailSender>();
}
else if (string.Equals(emailProviderName, "Mock", StringComparison.OrdinalIgnoreCase))
{
    if (!builder.Environment.IsDevelopment())
    {
        throw new InvalidOperationException("Mock email provider is permitted ONLY in Development environment. Configure EmailSettings:Provider='Smtp' for production.");
    }
    builder.Services.AddScoped<IEmailSender, MockEmailSender>();
}
else
{
    throw new InvalidOperationException("EmailSettings:Provider must be explicitly set to 'Smtp' (or 'Mock' in Development only).");
}

// Application Services DI
builder.Services.AddScoped<IAuditLogService, AuditLogService>();
builder.Services.AddScoped<IErrorLogService, ErrorLogService>();
builder.Services.AddScoped<IAuthService, AuthService>();
builder.Services.AddScoped<IAdminAccountService, AdminAccountService>();
builder.Services.AddScoped<IAdminPasswordResetService, AdminPasswordResetService>();
builder.Services.AddScoped<IRestaurantService, RestaurantService>();
builder.Services.AddScoped<ITableService, TableService>();
builder.Services.AddScoped<IFoodCategoryService, FoodCategoryService>();
builder.Services.AddScoped<IFoodItemService, FoodItemService>();
builder.Services.AddScoped<IOrderService, OrderService>();
builder.Services.AddScoped<IQueueService, QueueService>();
builder.Services.AddScoped<IOpenMenuService, OpenMenuService>();
builder.Services.AddScoped<IDashboardService, DashboardService>();
builder.Services.AddScoped<IReportService, ReportService>();

// JWT Bearer Authentication (HMAC-SHA512 strictly enforced)
var jwtSection = builder.Configuration.GetSection(JwtSettings.SectionName).Get<JwtSettings>() ?? new JwtSettings();
if (string.IsNullOrWhiteSpace(jwtSection.SigningKey) || jwtSection.SigningKey.Length < 64)
{
    throw new InvalidOperationException("JwtSettings:SigningKey must be configured (via User Secrets or env var) with at least 64 characters for HMAC-SHA512.");
}

builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.RequireHttpsMetadata = !builder.Environment.IsDevelopment();
        options.SaveToken = false;
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidIssuer = jwtSection.Issuer,
            ValidateAudience = true,
            ValidAudience = jwtSection.Audience,
            ValidateIssuerSigningKey = true,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSection.SigningKey)),
            ValidAlgorithms = [SecurityAlgorithms.HmacSha512],
            ValidateLifetime = true,
            ClockSkew = TimeSpan.FromSeconds(30),
            RoleClaimType = ClaimTypes.Role,
            NameClaimType = ClaimTypes.Name
        };
    });

builder.Services.AddAuthorizationBuilder()
    .AddPolicy(PolicyNames.RequireAdmin, p => p.RequireRole(RoleNames.SuperAdmin, RoleNames.Admin))
    .AddPolicy(PolicyNames.RequireSuperAdmin, p => p.RequireRole(RoleNames.SuperAdmin));

// Rate Limiting
builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    options.AddFixedWindowLimiter("auth", o =>
    {
        o.PermitLimit = 10;
        o.Window = TimeSpan.FromMinutes(1);
        o.QueueLimit = 0;
    });
    options.AddFixedWindowLimiter("otp", o =>
    {
        o.PermitLimit = 15;
        o.Window = TimeSpan.FromMinutes(1);
        o.QueueLimit = 0;
    });
    options.AddFixedWindowLimiter("orders", o =>
    {
        o.PermitLimit = 12;
        o.Window = TimeSpan.FromMinutes(1);
        o.QueueLimit = 0;
    });
});

builder.Services.AddHealthChecks();

var app = builder.Build();

app.UseMiddleware<CorrelationIdMiddleware>();
app.UseMiddleware<SecurityHeadersMiddleware>();
app.UseMiddleware<GlobalExceptionMiddleware>();

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
}
else
{
    app.UseHsts();
}

app.UseHttpsRedirection();
app.UseRateLimiter();
app.UseMiddleware<ServiceRequestAuthMiddleware>();
app.UseAuthentication();
app.UseAuthorization();

app.MapHealthChecks("/health");
app.MapControllers();

app.Run();
