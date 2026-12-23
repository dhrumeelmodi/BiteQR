using System.Data;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Responses;

namespace Bite.Application.Services;

public sealed class AuthService : IAuthService
{
    private readonly IDatabaseExecutor _db;
    private readonly IPasswordHasher _passwordHasher;
    private readonly IJwtTokenService _jwtService;
    private readonly IAuditLogService _audit;
    private readonly JwtSettings _jwtSettings;
    private readonly ILogger<AuthService> _logger;

    public AuthService(
        IDatabaseExecutor db,
        IPasswordHasher passwordHasher,
        IJwtTokenService jwtService,
        IAuditLogService audit,
        IOptions<JwtSettings> jwtSettings,
        ILogger<AuthService> logger)
    {
        _db = db;
        _passwordHasher = passwordHasher;
        _jwtService = jwtService;
        _audit = audit;
        _jwtSettings = jwtSettings.Value;
        _logger = logger;
    }

    public async Task<ApiResponse<AdminLoginResponseDto>> LoginAsync(
        AdminLoginRequestDto request,
        string? correlationId,
        CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.UsernameOrEmail) || string.IsNullOrWhiteSpace(request.Password))
        {
            return ApiResponse<AdminLoginResponseDto>.Fail("Username/email and password are required.", ErrorCodes.ValidationFailed, correlationId: correlationId);
        }

        var result = await _db.ExecuteReaderAsync("sp_Admin_Authenticate",
        [
            DbParam.In("p_UsernameOrEmail", request.UsernameOrEmail.Trim())
        ], cancellationToken).ConfigureAwait(false);

        var row = result.FirstOrDefault;
        if (row is null || !row.GetBoolean("IsActive"))
        {
            await _audit.LogAsync(null, null, "Admin", "LOGIN_FAILED_UNKNOWN", "AdminUser", null, correlationId, request.ClientIpAddress, null, cancellationToken);
            return ApiResponse<AdminLoginResponseDto>.Fail("Invalid credentials.", ErrorCodes.InvalidCredentials, correlationId: correlationId);
        }

        var adminUserId = row.GetInt32("AdminUserId");
        var restaurantId = row.GetInt32("RestaurantId");
        var lockoutEnd = row.GetNullableDateTime("LockoutEndUtc");

        if (_jwtSettings.LockoutMinutes > 0 && lockoutEnd.HasValue && lockoutEnd.Value > DateTime.UtcNow)
        {
            var remainingMins = Math.Max(1, (int)Math.Ceiling((lockoutEnd.Value - DateTime.UtcNow).TotalMinutes));
            return ApiResponse<AdminLoginResponseDto>.Fail(
                $"Account is temporarily locked due to multiple failed attempts. Try again in {remainingMins} minute(s).",
                ErrorCodes.AccountLocked, correlationId: correlationId);
        }

        var storedHash = row.GetString("PasswordHash");
        if (!_passwordHasher.Verify(request.Password, storedHash))
        {
            if (_jwtSettings.MaxFailedLoginAttempts > 0 && _jwtSettings.LockoutMinutes > 0)
            {
                await _db.ExecuteNonQueryAsync("sp_Admin_RecordFailedLogin",
                [
                    DbParam.In("p_AdminUserId", adminUserId),
                    DbParam.In("p_MaxAttempts", _jwtSettings.MaxFailedLoginAttempts),
                    DbParam.In("p_LockoutMinutes", _jwtSettings.LockoutMinutes)
                ], cancellationToken).ConfigureAwait(false);
            }

            await _audit.LogAsync(restaurantId, adminUserId, "Admin", "LOGIN_FAILED_PASSWORD", "AdminUser", adminUserId.ToString(), correlationId, request.ClientIpAddress, null, cancellationToken);
            return ApiResponse<AdminLoginResponseDto>.Fail("Invalid credentials.", ErrorCodes.InvalidCredentials, correlationId: correlationId);
        }

        await _db.ExecuteNonQueryAsync("sp_Admin_ResetLoginFailures",
        [
            DbParam.In("p_AdminUserId", adminUserId)
        ], cancellationToken).ConfigureAwait(false);

        if (_passwordHasher.NeedsRehash(storedHash))
        {
            var upgraded = _passwordHasher.Hash(request.Password);
            await _db.ExecuteNonQueryAsync("sp_Admin_UpdatePasswordHash",
            [
                DbParam.In("p_AdminUserId", adminUserId),
                DbParam.In("p_PasswordHash", upgraded)
            ], cancellationToken).ConfigureAwait(false);
        }

        var username = row.GetString("Username");
        var email = row.GetString("Email");
        var fullName = row.GetString("FullName");
        var roleName = row.GetString("RoleName", "Admin");

        var (accessToken, expiresAtUtc) = _jwtService.GenerateAccessToken(adminUserId, restaurantId, username, fullName, roleName);
        var refreshToken = _jwtService.GenerateRefreshToken();
        var refreshHash = _jwtService.HashToken(refreshToken);

        await _db.ExecuteNonQueryAsync("sp_RefreshToken_Save",
        [
            DbParam.In("p_AdminUserId", adminUserId),
            DbParam.In("p_TokenHash", refreshHash),
            DbParam.In("p_ExpiresAtUtc", DateTime.UtcNow.AddDays(_jwtSettings.RefreshTokenExpiryDays), DbType.DateTime),
            DbParam.In("p_CreatedByIp", request.ClientIpAddress)
        ], cancellationToken).ConfigureAwait(false);

        await _audit.LogAsync(restaurantId, adminUserId, "Admin", "LOGIN_SUCCESS", "AdminUser", adminUserId.ToString(), correlationId, request.ClientIpAddress, null, cancellationToken);
        _logger.LogInformation("Admin user {AdminUserId} logged in successfully.", adminUserId);

        return ApiResponse<AdminLoginResponseDto>.Ok(new AdminLoginResponseDto
        {
            AdminUserId = adminUserId,
            RestaurantId = restaurantId,
            Username = username,
            Email = email,
            FullName = fullName,
            RoleName = roleName,
            AccessToken = accessToken,
            RefreshToken = refreshToken,
            AccessTokenExpiresAtUtc = expiresAtUtc
        }, "Login successful.", correlationId);
    }

    public async Task<ApiResponse<AdminLoginResponseDto>> RefreshAsync(
        RefreshTokenRequestDto request,
        string? correlationId,
        CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.RefreshToken))
        {
            return ApiResponse<AdminLoginResponseDto>.Fail("Refresh token is required.", ErrorCodes.Unauthorized, correlationId: correlationId);
        }

        var tokenHash = _jwtService.HashToken(request.RefreshToken);
        var result = await _db.ExecuteReaderAsync("sp_RefreshToken_GetByHash",
        [
            DbParam.In("p_TokenHash", tokenHash)
        ], cancellationToken).ConfigureAwait(false);

        var row = result.FirstOrDefault;
        if (row is null || row.GetBoolean("IsRevoked") || !row.GetBoolean("IsActive") || row.GetDateTime("ExpiresAtUtc") <= DateTime.UtcNow)
        {
            return ApiResponse<AdminLoginResponseDto>.Fail("Refresh token is invalid or expired.", ErrorCodes.Unauthorized, correlationId: correlationId);
        }

        // Rotate refresh token atomically
        await _db.ExecuteNonQueryAsync("sp_RefreshToken_Revoke", [DbParam.In("p_TokenHash", tokenHash)], cancellationToken).ConfigureAwait(false);

        var adminUserId = row.GetInt32("AdminUserId");
        var restaurantId = row.GetInt32("RestaurantId");
        var username = row.GetString("Username");
        var fullName = row.GetString("FullName");
        var roleName = row.GetString("RoleName", "Admin");

        var (accessToken, expiresAtUtc) = _jwtService.GenerateAccessToken(adminUserId, restaurantId, username, fullName, roleName);
        var newRefreshToken = _jwtService.GenerateRefreshToken();

        await _db.ExecuteNonQueryAsync("sp_RefreshToken_Save",
        [
            DbParam.In("p_AdminUserId", adminUserId),
            DbParam.In("p_TokenHash", _jwtService.HashToken(newRefreshToken)),
            DbParam.In("p_ExpiresAtUtc", DateTime.UtcNow.AddDays(_jwtSettings.RefreshTokenExpiryDays), DbType.DateTime),
            DbParam.In("p_CreatedByIp", request.ClientIpAddress)
        ], cancellationToken).ConfigureAwait(false);

        return ApiResponse<AdminLoginResponseDto>.Ok(new AdminLoginResponseDto
        {
            AdminUserId = adminUserId,
            RestaurantId = restaurantId,
            Username = username,
            FullName = fullName,
            RoleName = roleName,
            AccessToken = accessToken,
            RefreshToken = newRefreshToken,
            AccessTokenExpiresAtUtc = expiresAtUtc
        }, "Token refreshed.", correlationId);
    }

    public async Task<ApiResponse> LogoutAsync(LogoutRequestDto request, CancellationToken cancellationToken = default)
    {
        if (!string.IsNullOrWhiteSpace(request.RefreshToken))
        {
            var tokenHash = _jwtService.HashToken(request.RefreshToken);
            await _db.ExecuteNonQueryAsync("sp_RefreshToken_Revoke", [DbParam.In("p_TokenHash", tokenHash)], cancellationToken).ConfigureAwait(false);
        }

        return ApiResponse.OkMessage("Logged out successfully.");
    }
}

