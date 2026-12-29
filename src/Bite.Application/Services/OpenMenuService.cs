using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Shared.Constants;
using Bite.Shared.Responses;

namespace Bite.Application.Services;

public sealed class OpenMenuService : IOpenMenuService
{
    private const string OpenMenuEnabledKey = "OpenMenuEnabled";

    private readonly IDatabaseExecutor _db;
    private readonly IFoodItemService _foodItemService;
    private readonly IAuditLogService _audit;

    public OpenMenuService(
        IDatabaseExecutor db,
        IFoodItemService foodItemService,
        IAuditLogService audit)
    {
        _db = db;
        _foodItemService = foodItemService;
        _audit = audit;
    }

    public async Task<ApiResponse<OpenMenuSettingsDto>> GetSettingsAsync(int restaurantId, CancellationToken cancellationToken = default)
    {
        var enabled = await IsEnabledInternalAsync(restaurantId, cancellationToken).ConfigureAwait(false);
        return ApiResponse<OpenMenuSettingsDto>.Ok(new OpenMenuSettingsDto
        {
            RestaurantId = restaurantId,
            IsEnabled = enabled
        });
    }

    public async Task<ApiResponse<OpenMenuSettingsDto>> UpdateSettingsAsync(
        UpdateOpenMenuSettingsRequestDto request,
        string? correlationId,
        CancellationToken cancellationToken = default)
    {
        await _db.ExecuteNonQueryAsync("sp_Setting_Upsert",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_SettingKey", OpenMenuEnabledKey),
            DbParam.In("p_SettingValue", request.IsEnabled ? "1" : "0"),
            DbParam.In("p_Description", "Controls whether the public shareable Open Menu (/menu) is visible to anyone.")
        ], cancellationToken).ConfigureAwait(false);

        var details = System.Text.Json.JsonSerializer.Serialize(new { isEnabled = request.IsEnabled });
        await _audit.LogAsync(
            request.RestaurantId,
            request.AdminUserId,
            "Admin",
            request.IsEnabled ? "OPEN_MENU_ENABLED" : "OPEN_MENU_DISABLED",
            "RestaurantSetting",
            OpenMenuEnabledKey,
            correlationId,
            null,
            details,
            cancellationToken).ConfigureAwait(false);

        return ApiResponse<OpenMenuSettingsDto>.Ok(new OpenMenuSettingsDto
        {
            RestaurantId = request.RestaurantId,
            IsEnabled = request.IsEnabled
        }, request.IsEnabled ? "Open Menu is now live and shareable." : "Open Menu is now paused.");
    }

    public async Task<ApiResponse<OpenMenuResponseDto>> GetPublicOpenMenuAsync(int restaurantId, CancellationToken cancellationToken = default)
    {
        var enabled = await IsEnabledInternalAsync(restaurantId, cancellationToken).ConfigureAwait(false);
        if (!enabled)
        {
            return ApiResponse<OpenMenuResponseDto>.Ok(new OpenMenuResponseDto
            {
                IsEnabled = false,
                Menu = null
            }, "Public menu viewing is currently paused.");
        }

        var menuRes = await _foodItemService.GetPublicMenuAsync(new PublicMenuRequestDto
        {
            RestaurantId = restaurantId
        }, cancellationToken).ConfigureAwait(false);

        if (!menuRes.Success || menuRes.Data is null)
        {
            return ApiResponse<OpenMenuResponseDto>.Fail(menuRes.Message ?? "Menu could not be loaded.", menuRes.ErrorCode ?? ErrorCodes.NotFound);
        }

        return ApiResponse<OpenMenuResponseDto>.Ok(new OpenMenuResponseDto
        {
            IsEnabled = true,
            Menu = menuRes.Data
        });
    }

    private async Task<bool> IsEnabledInternalAsync(int restaurantId, CancellationToken cancellationToken)
    {
        var settings = await _db.ExecuteReaderAsync("sp_Setting_GetAll",
        [
            DbParam.In("p_RestaurantId", restaurantId)
        ], cancellationToken).ConfigureAwait(false);

        var row = settings.Rows.FirstOrDefault(r =>
            string.Equals(r.GetString("SettingKey"), OpenMenuEnabledKey, StringComparison.OrdinalIgnoreCase));

        if (row is null) return true; // Enabled by default so admins can share right away.
        var raw = row.GetNullableString("SettingValue")?.Trim();
        return raw is null or "1" || string.Equals(raw, "true", StringComparison.OrdinalIgnoreCase);
    }
}

