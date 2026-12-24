using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Options;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Shared.Constants;
using Bite.Shared.Options;

namespace Bite.Web.Services;

public interface IBrandingService
{
    Task<RestaurantInfoDto> GetCurrentAsync(CancellationToken cancellationToken = default);
    void Invalidate();
}

/// <summary>
/// Resolves restaurant branding dynamically from MySQL (Restaurants table) via CommonApiService,
/// cached briefly in memory for speed, and falls back to appsettings.json ApplicationSettings.
/// Zero hardcoded restaurant names anywhere in views or controllers.
/// </summary>
public sealed class BrandingService : IBrandingService
{
    private const string CacheKey = "Bite.RestaurantBranding";
    private readonly IServiceProvider _serviceProvider;
    private readonly IMemoryCache _cache;
    private readonly ApplicationSettings _appSettings;
    private readonly CacheSettings _cacheSettings;

    public BrandingService(
        IServiceProvider serviceProvider,
        IMemoryCache cache,
        IOptions<ApplicationSettings> appSettings,
        IOptions<CacheSettings> cacheSettings)
    {
        _serviceProvider = serviceProvider;
        _cache = cache;
        _appSettings = appSettings.Value;
        _cacheSettings = cacheSettings.Value;
    }

    public async Task<RestaurantInfoDto> GetCurrentAsync(CancellationToken cancellationToken = default)
    {
        if (_cache.TryGetValue(CacheKey, out RestaurantInfoDto? cached) && cached is not null)
        {
            return cached;
        }

        try
        {
            using var scope = _serviceProvider.CreateScope();
            var api = scope.ServiceProvider.GetRequiredService<ICommonApiService>();
            var res = await api.PostAsync<RestaurantBrandingRequestDto, RestaurantInfoDto>(
                $"{AppConstants.ApiV1Prefix}/restaurant/branding",
                new RestaurantBrandingRequestDto { RestaurantId = _appSettings.DefaultRestaurantId },
                cancellationToken: cancellationToken).ConfigureAwait(false);

            if (res.Success && res.Data is not null)
            {
                if (!string.IsNullOrWhiteSpace(_appSettings.RestaurantName))
                {
                    res.Data.Name = _appSettings.RestaurantName.Trim();
                }
                else if (string.IsNullOrWhiteSpace(res.Data.Name))
                {
                    res.Data.Name = _appSettings.ApplicationName;
                }
                var ttl = TimeSpan.FromSeconds(Math.Max(15, _cacheSettings.RestaurantInfoCacheSeconds));
                _cache.Set(CacheKey, res.Data, ttl);
                return res.Data;
            }
        }
        catch
        {
            // Fall through to appsettings.json fallback so UI never crashes if API is warming up
        }

        return new RestaurantInfoDto
        {
            RestaurantId = _appSettings.DefaultRestaurantId,
            Name = !string.IsNullOrWhiteSpace(_appSettings.RestaurantName)
                ? _appSettings.RestaurantName.Trim()
                : _appSettings.ApplicationName,
            Tagline = _appSettings.ApplicationTagline,
            LogoPath = _appSettings.DefaultLogoPath,
            CurrencySymbol = _appSettings.CurrencySymbol,
            CurrencyCode = _appSettings.CurrencyCode,
            TaxRatePercent = 5.00m
        };
    }

    public void Invalidate() => _cache.Remove(CacheKey);
}

