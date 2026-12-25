using System.Security.Claims;
using System.Text.Json;
using System.Text.RegularExpressions;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Options;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Constants;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Responses;
using Bite.Shared.Utilities;
using Bite.Web.Services;

namespace Bite.Web.Controllers;

public sealed class AccountController : Controller
{
    private const string ResetEmailSessionKey = "Account.ResetEmail";
    private const string ResetTicketSessionKey = "Account.ResetTicket";
    private const string ResetBindingSessionKey = "Account.ResetBinding";

    private static readonly string[] IndianStatesAndUTs =
    [
        "Andhra Pradesh", "Arunachal Pradesh", "Assam", "Bihar", "Chhattisgarh",
        "Goa", "Gujarat", "Haryana", "Himachal Pradesh", "Jharkhand",
        "Karnataka", "Kerala", "Madhya Pradesh", "Maharashtra", "Manipur",
        "Meghalaya", "Mizoram", "Nagaland", "Odisha", "Punjab",
        "Rajasthan", "Sikkim", "Tamil Nadu", "Telangana", "Tripura",
        "Uttar Pradesh", "Uttarakhand", "West Bengal",
        "Andaman and Nicobar Islands", "Chandigarh",
        "Dadra and Nagar Haveli and Daman and Diu", "Delhi",
        "Jammu and Kashmir", "Ladakh", "Lakshadweep", "Puducherry"
    ];

    private readonly ICommonApiService _api;
    private readonly IBrandingService _branding;
    private readonly IFileSecurityValidator _fileValidator;
    private readonly IWebHostEnvironment _env;
    private readonly ApplicationSettings _appSettings;
    private readonly IHttpClientFactory _httpClientFactory;
    private readonly IMemoryCache _cache;

    public AccountController(
        ICommonApiService api,
        IBrandingService branding,
        IFileSecurityValidator fileValidator,
        IWebHostEnvironment env,
        IOptions<ApplicationSettings> appSettings,
        IHttpClientFactory httpClientFactory,
        IMemoryCache cache)
    {
        _api = api;
        _branding = branding;
        _fileValidator = fileValidator;
        _env = env;
        _appSettings = appSettings.Value;
        _httpClientFactory = httpClientFactory;
        _cache = cache;
    }

    // ------------------ ADMIN PROFILE & BRANDING ------------------
    [HttpGet]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Profile()
    {
        if (string.IsNullOrWhiteSpace(GetAccessToken())) return RedirectToAction("Login", "Admin");
        ViewData["IsSuperAdmin"] = User.IsInRole(RoleNames.SuperAdmin);
        return View();
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> GetMyProfile(CancellationToken ct)
    {
        var res = await _api.PostAsync<AdminByIdRequestDto, AdminUserDto>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/my-profile",
            new AdminByIdRequestDto { RestaurantId = GetRestaurantId(), AdminUserId = GetAdminUserId() },
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> UpdateMyProfile([FromBody] UpdateAdminProfileRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        request.AdminUserId = GetAdminUserId();
        var res = await _api.PostAsync<UpdateAdminProfileRequestDto, AdminUserDto>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/update-my-profile",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        if (res.Success && res.Data is not null)
        {
            HttpContext.Session.SetString(AppConstants.AdminSessionDisplayName, res.Data.FullName);
            // Refresh authentication cookie claims so sidebar reflects new name immediately
            var claims = new List<Claim>
            {
                new(ClaimTypes.NameIdentifier, res.Data.AdminUserId.ToString()),
                new(ClaimTypes.Name, res.Data.FullName),
                new(ClaimTypes.Role, res.Data.RoleName),
                new("username", res.Data.Username),
                new("restaurant_id", res.Data.RestaurantId.ToString())
            };
            await HttpContext.SignInAsync(
                CookieAuthenticationDefaults.AuthenticationScheme,
                new ClaimsPrincipal(new ClaimsIdentity(claims, CookieAuthenticationDefaults.AuthenticationScheme)),
                new AuthenticationProperties { IsPersistent = false });
        }

        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> ChangePassword([FromBody] ChangeAdminPasswordRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        request.AdminUserId = GetAdminUserId();
        var res = await _api.PostAsync<ChangeAdminPasswordRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/change-password",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> GetBranding(CancellationToken ct)
    {
        var brand = await _branding.GetCurrentAsync(ct);
        return Ok(ApiResponse<RestaurantInfoDto>.Ok(brand));
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> UploadLogo(IFormFile? file, CancellationToken ct)
    {
        if (file is null || file.Length == 0)
            return BadRequest(ApiResponse.Fail("Please choose a logo image file.", ErrorCodes.FileValidationFailed));

        await using var stream = file.OpenReadStream();
        var (isValid, error) = await _fileValidator.ValidateImageAsync(stream, file.FileName, file.Length, _appSettings.MaxImageUploadBytes, ct);
        if (!isValid)
            return BadRequest(ApiResponse.Fail(error ?? "Invalid logo image.", ErrorCodes.FileValidationFailed));

        var safeFileName = SafeFileNameHelper.GenerateSafeImageFileName(file.FileName);
        var uploadDir = Path.Combine(_env.WebRootPath, "uploads", "branding");
        Directory.CreateDirectory(uploadDir);
        var targetPath = Path.Combine(uploadDir, safeFileName);

        stream.Position = 0;
        await using (var fs = new FileStream(targetPath, FileMode.CreateNew, FileAccess.Write, FileShare.None, 8192, useAsync: true))
        {
            await stream.CopyToAsync(fs, ct);
        }

        return Ok(ApiResponse<object>.Ok(new { logoPath = $"/uploads/branding/{safeFileName}" }, "Logo uploaded securely. Click Save Restaurant Branding to apply."));
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> UpdateBranding([FromBody] UpdateRestaurantBrandingRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<UpdateRestaurantBrandingRequestDto, RestaurantInfoDto>(
            $"{AppConstants.ApiV1Prefix}/restaurant/update-branding",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);

        if (res.Success)
        {
            _branding.Invalidate();
        }
        return res.Success ? Ok(res) : BadRequest(res);
    }

    // ------------------ FREE LOCATION LOOKUP (INDIA POST PROXY) ------------------
    private static readonly Dictionary<string, string> CityNameAliases = new(StringComparer.OrdinalIgnoreCase)
    {
        ["Gandhi Nagar"] = "Gandhinagar",
        ["Ahmadabad"] = "Ahmedabad",
        ["Bangalore"] = "Bengaluru",
        ["Bombay"] = "Mumbai",
        ["Calcutta"] = "Kolkata",
        ["Madras"] = "Chennai",
        ["Baroda"] = "Vadodara",
        ["Gurgaon"] = "Gurugram",
        ["Allahabad"] = "Prayagraj"
    };

    private static string NormalizeCityName(string? name)
    {
        if (string.IsNullOrWhiteSpace(name)) return string.Empty;
        var trimmed = name.Trim();
        return CityNameAliases.TryGetValue(trimmed, out var canonical) ? canonical : trimmed;
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> LookupPincode([FromBody] PincodeLookupRequestDto? request, CancellationToken ct)
    {
        var pin = Regex.Replace(request?.PostalCode ?? string.Empty, @"\D", "");
        if (pin.Length != 6)
        {
            return BadRequest(ApiResponse.Fail("Enter a valid 6-digit PIN code.", ErrorCodes.ValidationFailed));
        }

        var cacheKey = $"loc:pin:v2:{pin}";
        if (_cache.TryGetValue(cacheKey, out LocationLookupResultDto? cached) && cached is not null)
        {
            return Ok(ApiResponse<LocationLookupResultDto>.Ok(cached));
        }

        try
        {
            // 1. Primary exact lookup: India Post API
            var exact = await TryLookupIndiaPostAsync(pin, ct);
            if (exact is not null)
            {
                _cache.Set(cacheKey, exact, TimeSpan.FromHours(24));
                return Ok(ApiResponse<LocationLookupResultDto>.Ok(exact, $"Found {exact.City}, {exact.State}."));
            }

            // 2. Secondary exact lookup: Zippopotam.us
            var zippo = await TryLookupZippopotamAsync(pin, ct);
            if (zippo is not null)
            {
                _cache.Set(cacheKey, zippo, TimeSpan.FromHours(24));
                return Ok(ApiResponse<LocationLookupResultDto>.Ok(zippo, $"Found {zippo.City}, {zippo.State}."));
            }

            // 3. Nearby fallback for real merged/missing PINs (e.g. 382420 -> 382421 Gandhinagar, Gujarat)
            //    Strictly limited to adjacent digits sharing the exact same 5-digit prefix.
            var prefix = pin[..5];
            var lastDigit = pin[5] - '0';
            foreach (var offset in new[] { 1, -1, 2, -2, 3, -3 })
            {
                var candidateLast = lastDigit + offset;
                if (candidateLast is < 0 or > 9) continue;
                var candidatePin = prefix + candidateLast;
                var nearby = await TryLookupIndiaPostAsync(candidatePin, ct);
                if (nearby is not null)
                {
                    var approx = new LocationLookupResultDto
                    {
                        PostalCode = pin,
                        MatchedPostalCode = candidatePin,
                        IsApproximate = true,
                        City = nearby.City,
                        State = nearby.State,
                        Areas = nearby.Areas
                    };
                    _cache.Set(cacheKey, approx, TimeSpan.FromHours(6));
                    return Ok(ApiResponse<LocationLookupResultDto>.Ok(approx,
                        $"Matched nearby PIN {candidatePin}: {approx.City}, {approx.State}."));
                }
            }

            return Ok(ApiResponse<LocationLookupResultDto>.Fail(
                $"No match found for PIN {pin} — verify the digits or enter City and State manually.",
                ErrorCodes.NotFound));
        }
        catch (Exception)
        {
            return Ok(ApiResponse<LocationLookupResultDto>.Fail(
                "Unable to reach PIN lookup API right now. You can enter City and State manually.",
                ErrorCodes.ApiCommunicationError));
        }
    }

    private async Task<LocationLookupResultDto?> TryLookupIndiaPostAsync(string pin, CancellationToken ct)
    {
        try
        {
            var client = _httpClientFactory.CreateClient("PostalPincodeApi");
            using var response = await client.GetAsync($"pincode/{pin}", ct);
            if (!response.IsSuccessStatusCode) return null;

            var json = await response.Content.ReadAsStringAsync(ct);
            using var doc = JsonDocument.Parse(json);
            if (doc.RootElement.ValueKind != JsonValueKind.Array || doc.RootElement.GetArrayLength() == 0)
            {
                return null;
            }

            var first = doc.RootElement[0];
            var status = first.TryGetProperty("Status", out var sProp) ? sProp.GetString() : null;
            if (!string.Equals(status, "Success", StringComparison.OrdinalIgnoreCase)
                || !first.TryGetProperty("PostOffice", out var poArr)
                || poArr.ValueKind != JsonValueKind.Array
                || poArr.GetArrayLength() == 0)
            {
                return null;
            }

            var po = poArr[0];
            var city = po.TryGetProperty("District", out var dProp) ? dProp.GetString()?.Trim() : null;
            if (string.IsNullOrWhiteSpace(city) && po.TryGetProperty("Name", out var nProp))
            {
                city = nProp.GetString()?.Trim();
            }
            var state = po.TryGetProperty("State", out var stProp) ? stProp.GetString()?.Trim() : null;
            if (string.IsNullOrWhiteSpace(city) && string.IsNullOrWhiteSpace(state)) return null;

            var areas = new List<string>();
            foreach (var item in poArr.EnumerateArray())
            {
                if (item.TryGetProperty("Name", out var areaProp))
                {
                    var areaName = areaProp.GetString()?.Trim();
                    if (!string.IsNullOrWhiteSpace(areaName) && !areas.Contains(areaName, StringComparer.OrdinalIgnoreCase))
                    {
                        areas.Add(areaName);
                    }
                }
                if (areas.Count >= 5) break;
            }

            return new LocationLookupResultDto
            {
                PostalCode = pin,
                MatchedPostalCode = pin,
                IsApproximate = false,
                City = NormalizeCityName(city),
                State = state ?? string.Empty,
                Areas = areas
            };
        }
        catch (Exception)
        {
            return null;
        }
    }

    private async Task<LocationLookupResultDto?> TryLookupZippopotamAsync(string pin, CancellationToken ct)
    {
        try
        {
            var client = _httpClientFactory.CreateClient("ZippopotamApi");
            using var response = await client.GetAsync($"in/{pin}", ct);
            if (!response.IsSuccessStatusCode) return null;

            var json = await response.Content.ReadAsStringAsync(ct);
            using var doc = JsonDocument.Parse(json);
            if (!doc.RootElement.TryGetProperty("places", out var places)
                || places.ValueKind != JsonValueKind.Array
                || places.GetArrayLength() == 0)
            {
                return null;
            }

            var first = places[0];
            var city = first.TryGetProperty("place name", out var pProp) ? pProp.GetString()?.Trim() : null;
            var state = first.TryGetProperty("state", out var stProp) ? stProp.GetString()?.Trim() : null;
            if (string.IsNullOrWhiteSpace(city) && string.IsNullOrWhiteSpace(state)) return null;

            return new LocationLookupResultDto
            {
                PostalCode = pin,
                MatchedPostalCode = pin,
                IsApproximate = false,
                City = NormalizeCityName(city),
                State = state ?? string.Empty
            };
        }
        catch (Exception)
        {
            return null;
        }
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> SuggestCities([FromBody] LocationQueryRequestDto? request, CancellationToken ct)
    {
        var query = Regex.Replace((request?.Query ?? string.Empty).Trim(), @"[^a-zA-Z\s\-]", "");
        if (query.Length < 2)
        {
            return Ok(ApiResponse<List<LocationSuggestionDto>>.Ok([]));
        }

        var cacheKey = $"loc:city:{query.ToLowerInvariant()}";
        if (_cache.TryGetValue(cacheKey, out List<LocationSuggestionDto>? cached) && cached is not null)
        {
            return Ok(ApiResponse<List<LocationSuggestionDto>>.Ok(cached));
        }

        try
        {
            var client = _httpClientFactory.CreateClient("PostalPincodeApi");
            using var response = await client.GetAsync($"postoffice/{Uri.EscapeDataString(query)}", ct);
            if (!response.IsSuccessStatusCode)
            {
                return Ok(ApiResponse<List<LocationSuggestionDto>>.Ok([]));
            }

            var json = await response.Content.ReadAsStringAsync(ct);
            using var doc = JsonDocument.Parse(json);
            if (doc.RootElement.ValueKind != JsonValueKind.Array || doc.RootElement.GetArrayLength() == 0)
            {
                return Ok(ApiResponse<List<LocationSuggestionDto>>.Ok([]));
            }

            var first = doc.RootElement[0];
            var status = first.TryGetProperty("Status", out var sProp) ? sProp.GetString() : null;
            if (!string.Equals(status, "Success", StringComparison.OrdinalIgnoreCase)
                || !first.TryGetProperty("PostOffice", out var poArr)
                || poArr.ValueKind != JsonValueKind.Array)
            {
                return Ok(ApiResponse<List<LocationSuggestionDto>>.Ok([]));
            }

            var suggestions = new List<LocationSuggestionDto>();
            var seen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);

            foreach (var po in poArr.EnumerateArray())
            {
                var district = po.TryGetProperty("District", out var dProp) ? NormalizeCityName(dProp.GetString()) : null;
                var state = po.TryGetProperty("State", out var stProp) ? stProp.GetString()?.Trim() : null;
                var pincode = po.TryGetProperty("Pincode", out var pProp) ? pProp.GetString()?.Trim() : null;

                if (string.IsNullOrWhiteSpace(district) || string.IsNullOrWhiteSpace(state)) continue;
                var key = $"{district}|{state}";
                if (!seen.Add(key)) continue;

                suggestions.Add(new LocationSuggestionDto
                {
                    City = district,
                    State = state,
                    PostalCode = pincode ?? string.Empty
                });

                if (suggestions.Count >= 10) break;
            }

            _cache.Set(cacheKey, suggestions, TimeSpan.FromHours(6));
            return Ok(ApiResponse<List<LocationSuggestionDto>>.Ok(suggestions));
        }
        catch (Exception)
        {
            return Ok(ApiResponse<List<LocationSuggestionDto>>.Ok([]));
        }
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public IActionResult SuggestStates([FromBody] LocationQueryRequestDto? request)
    {
        var query = (request?.Query ?? string.Empty).Trim();
        var matches = string.IsNullOrEmpty(query)
            ? IndianStatesAndUTs.ToList()
            : IndianStatesAndUTs
                .Where(s => s.Contains(query, StringComparison.OrdinalIgnoreCase))
                .OrderByDescending(s => s.StartsWith(query, StringComparison.OrdinalIgnoreCase))
                .ThenBy(s => s)
                .Take(12)
                .ToList();

        return Ok(ApiResponse<List<string>>.Ok(matches));
    }

    public sealed class PincodeLookupRequestDto
    {
        public string? PostalCode { get; set; }
    }

    public sealed class LocationQueryRequestDto
    {
        public string? Query { get; set; }
    }

    public sealed class LocationLookupResultDto
    {
        public string PostalCode { get; set; } = string.Empty;
        public string MatchedPostalCode { get; set; } = string.Empty;
        public bool IsApproximate { get; set; }
        public string City { get; set; } = string.Empty;
        public string State { get; set; } = string.Empty;
        public List<string> Areas { get; set; } = [];
    }

    public sealed class LocationSuggestionDto
    {
        public string City { get; set; } = string.Empty;
        public string State { get; set; } = string.Empty;
        public string PostalCode { get; set; } = string.Empty;
    }

    // ------------------ ADMIN TEAM MANAGEMENT ------------------
    [HttpGet]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Admins()
    {
        if (string.IsNullOrWhiteSpace(GetAccessToken())) return RedirectToAction("Login", "Admin");
        ViewData["IsSuperAdmin"] = User.IsInRole(RoleNames.SuperAdmin);
        ViewData["CurrentAdminUserId"] = GetAdminUserId();
        return View();
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireAdmin)]
    public async Task<IActionResult> ListAdmins(CancellationToken ct)
    {
        var res = await _api.PostAsync<AdminListRequestDto, List<AdminUserDto>>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/get-all",
            new AdminListRequestDto { RestaurantId = GetRestaurantId() },
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> CreateAdmin([FromBody] CreateAdminRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<CreateAdminRequestDto, AdminUserDto>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/create",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> UpdateAdmin([FromBody] UpdateAdminBySuperAdminRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<UpdateAdminBySuperAdminRequestDto, AdminUserDto>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/update",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> SetAdminActive([FromBody] AdminSetActiveRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<AdminSetActiveRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/set-active",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> UnlockAdmin([FromBody] AdminByIdRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<AdminByIdRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/unlock",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : BadRequest(res);
    }

    [HttpPost]
    [Authorize(Policy = PolicyNames.RequireSuperAdmin)]
    public async Task<IActionResult> DeleteAdmin([FromBody] AdminByIdRequestDto request, CancellationToken ct)
    {
        request.RestaurantId = GetRestaurantId();
        var res = await _api.PostAsync<AdminByIdRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/admin-accounts/delete",
            request,
            bearerToken: GetAccessToken(),
            cancellationToken: ct);
        return res.Success ? Ok(res) : Conflict(res);
    }

    // ------------------ FORGOT PASSWORD (EMAIL OTP) ------------------
    [HttpGet]
    [AllowAnonymous]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult ForgotPassword() => View();

    [HttpPost]
    [AllowAnonymous]
    public async Task<IActionResult> SendResetOtp([FromBody] ForgotPasswordSendOtpRequestDto request, CancellationToken ct)
    {
        var email = (request.Email ?? string.Empty).Trim().ToLowerInvariant();
        if (string.IsNullOrWhiteSpace(email) || !ValidationPatterns.EmailRegex().IsMatch(email))
        {
            return BadRequest(ApiResponse.Fail("Please enter a valid email address.", ErrorCodes.ValidationFailed));
        }

        // Dedicated cryptographic session binding (never relies on uninitialized Session.Id)
        var binding = HttpContext.Session.GetString(ResetBindingSessionKey);
        if (string.IsNullOrWhiteSpace(binding))
        {
            binding = Convert.ToBase64String(System.Security.Cryptography.RandomNumberGenerator.GetBytes(32));
            HttpContext.Session.SetString(ResetBindingSessionKey, binding);
        }

        var res = await _api.PostAsync<ForgotPasswordSendOtpRequestDto, ForgotPasswordSendOtpResponseDto>(
            $"{AppConstants.ApiV1Prefix}/auth/forgot-password/send-otp",
            new ForgotPasswordSendOtpRequestDto
            {
                Email = email,
                SessionBindingId = binding,
                ClientIpAddress = HttpContext.Connection.RemoteIpAddress?.ToString()
            },
            cancellationToken: ct);

        if (res.Success && res.Data is not null)
        {
            HttpContext.Session.SetString(ResetEmailSessionKey, email);
            HttpContext.Session.Remove(ResetTicketSessionKey);
            return Ok(ApiResponse<object>.Ok(new
            {
                maskedEmail = res.Data.MaskedEmail,
                expiresInSeconds = res.Data.ExpiresInSeconds,
                resendCooldownSeconds = res.Data.ResendCooldownSeconds
            }, res.Message));
        }

        return BadRequest(ApiResponse.Fail(res.Message ?? "Unable to send OTP right now.", res.ErrorCode ?? ErrorCodes.InternalError));
    }

    [HttpPost]
    [AllowAnonymous]
    public async Task<IActionResult> VerifyResetOtp([FromBody] ForgotPasswordVerifyOtpRequestDto request, CancellationToken ct)
    {
        var email = HttpContext.Session.GetString(ResetEmailSessionKey) ?? string.Empty;
        var binding = HttpContext.Session.GetString(ResetBindingSessionKey) ?? string.Empty;
        if (string.IsNullOrWhiteSpace(email) || string.IsNullOrWhiteSpace(binding))
        {
            return BadRequest(ApiResponse.Fail("Your reset session expired. Please request a new verification code.", ErrorCodes.OtpExpired));
        }

        var res = await _api.PostAsync<ForgotPasswordVerifyOtpRequestDto, ForgotPasswordVerifyOtpResponseDto>(
            $"{AppConstants.ApiV1Prefix}/auth/forgot-password/verify-otp",
            new ForgotPasswordVerifyOtpRequestDto
            {
                Email = email,
                OtpCode = request.OtpCode?.Trim() ?? string.Empty,
                SessionBindingId = binding
            },
            cancellationToken: ct);

        if (res.Success && res.Data is { Verified: true, ResetTicket.Length: > 0 })
        {
            HttpContext.Session.SetString(ResetTicketSessionKey, res.Data.ResetTicket);
            return Ok(ApiResponse<object>.Ok(new { verified = true }, res.Message));
        }

        return BadRequest(ApiResponse.Fail(res.Message ?? "Invalid OTP.", res.ErrorCode ?? ErrorCodes.OtpInvalid));
    }

    [HttpPost]
    [AllowAnonymous]
    public async Task<IActionResult> ResetPassword([FromBody] ForgotPasswordResetRequestDto request, CancellationToken ct)
    {
        var email = HttpContext.Session.GetString(ResetEmailSessionKey) ?? string.Empty;
        var ticket = HttpContext.Session.GetString(ResetTicketSessionKey) ?? string.Empty;
        var binding = HttpContext.Session.GetString(ResetBindingSessionKey) ?? string.Empty;

        if (string.IsNullOrWhiteSpace(email) || string.IsNullOrWhiteSpace(ticket) || string.IsNullOrWhiteSpace(binding))
        {
            ClearResetSession();
            return BadRequest(ApiResponse.Fail("Your password reset session expired. Please request a new OTP.", ErrorCodes.Unauthorized));
        }

        var res = await _api.PostAsync<ForgotPasswordResetRequestDto, object?>(
            $"{AppConstants.ApiV1Prefix}/auth/forgot-password/reset",
            new ForgotPasswordResetRequestDto
            {
                Email = email,
                ResetTicket = ticket,
                SessionBindingId = binding,
                NewPassword = request.NewPassword
            },
            cancellationToken: ct);

        if (res.Success || res.ErrorCode is ErrorCodes.OtpExpired or ErrorCodes.Unauthorized)
        {
            ClearResetSession();
        }

        return res.Success ? Ok(res) : BadRequest(res);
    }

    private void ClearResetSession()
    {
        HttpContext.Session.Remove(ResetEmailSessionKey);
        HttpContext.Session.Remove(ResetTicketSessionKey);
        HttpContext.Session.Remove(ResetBindingSessionKey);
    }

    private string? GetAccessToken() => HttpContext.Session.GetString(AppConstants.AdminSessionAccessToken);
    private int GetRestaurantId() => HttpContext.Session.GetInt32(AppConstants.AdminSessionRestaurantId) ?? 1;
    private int GetAdminUserId() => HttpContext.Session.GetInt32(AppConstants.AdminSessionUserId)
        ?? (int.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : 0);
}

