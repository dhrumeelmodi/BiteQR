using System.Data;
using System.Security.Cryptography;
using System.Text;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Constants;
using Bite.Domain.Enums;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Responses;
using Bite.Shared.Utilities;

namespace Bite.Application.Services;

public sealed class AdminAccountService : IAdminAccountService
{
    private readonly IDatabaseExecutor _db;
    private readonly IPasswordHasher _passwordHasher;
    private readonly IAuditLogService _audit;

    public AdminAccountService(IDatabaseExecutor db, IPasswordHasher passwordHasher, IAuditLogService audit)
    {
        _db = db;
        _passwordHasher = passwordHasher;
        _audit = audit;
    }

    public async Task<ApiResponse<List<AdminUserDto>>> GetAllAsync(AdminListRequestDto request, CancellationToken cancellationToken = default)
    {
        var set = await _db.ExecuteReaderAsync("sp_Admin_GetAllByRestaurant",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId)
        ], cancellationToken).ConfigureAwait(false);

        return ApiResponse<List<AdminUserDto>>.Ok(set.Rows.Select(MapAdmin).ToList());
    }

    public async Task<ApiResponse<AdminUserDto>> GetProfileAsync(AdminByIdRequestDto request, CancellationToken cancellationToken = default)
    {
        var set = await _db.ExecuteReaderAsync("sp_Admin_GetById",
        [
            DbParam.In("p_AdminUserId", request.AdminUserId)
        ], cancellationToken).ConfigureAwait(false);

        var row = set.FirstOrDefault;
        if (row is null || row.GetInt32("RestaurantId") != request.RestaurantId)
        {
            return ApiResponse<AdminUserDto>.Fail("Admin account not found.", ErrorCodes.NotFound);
        }

        return ApiResponse<AdminUserDto>.Ok(MapAdmin(row));
    }

    public async Task<ApiResponse<AdminUserDto>> CreateAsync(CreateAdminRequestDto request, string? correlationId, CancellationToken cancellationToken = default)
    {
        var errors = new List<string>();
        if (string.IsNullOrWhiteSpace(request.Username) || request.Username.Trim().Length < 3 || request.Username.Trim().Length > 80)
            errors.Add("Username must be between 3 and 80 characters.");
        if (string.IsNullOrWhiteSpace(request.FullName) || request.FullName.Trim().Length > 120)
            errors.Add("Full name is required (max 120 characters).");
        if (string.IsNullOrWhiteSpace(request.Email) || !ValidationPatterns.EmailRegex().IsMatch(request.Email.Trim()))
            errors.Add("A valid email address is required.");
        if (request.RoleName is not (RoleNames.Admin or RoleNames.SuperAdmin))
            errors.Add("Role must be Admin or SuperAdmin.");

        var (pwdOk, pwdErr) = PasswordPolicyValidator.Validate(request.Password);
        if (!pwdOk) errors.Add(pwdErr!);

        if (errors.Count > 0)
            return ApiResponse<AdminUserDto>.Fail("Validation failed.", ErrorCodes.ValidationFailed, errors, correlationId);

        var passwordHash = _passwordHasher.Hash(request.Password);
        int newId;
        try
        {
            var res = await _db.ExecuteNonQueryAsync("sp_Admin_Create",
            [
                DbParam.In("p_RestaurantId", request.RestaurantId),
                DbParam.In("p_Username", request.Username.Trim()),
                DbParam.In("p_Email", request.Email.Trim()),
                DbParam.In("p_FullName", request.FullName.Trim()),
                DbParam.In("p_PasswordHash", passwordHash),
                DbParam.In("p_RoleName", request.RoleName),
                DbParam.Out("p_NewAdminUserId", DbType.Int32)
            ], cancellationToken).ConfigureAwait(false);
            newId = res.GetOutput<int>("p_NewAdminUserId");
        }
        catch (Exception ex) when (ex.Message.Contains("Duplicate", StringComparison.OrdinalIgnoreCase))
        {
            return ApiResponse<AdminUserDto>.Fail("An admin with this username or email already exists.", ErrorCodes.Conflict, correlationId: correlationId);
        }

        await _audit.LogAsync(request.RestaurantId, request.ActorAdminUserId, "Admin", "ADMIN_CREATED",
            "AdminUser", newId.ToString(), correlationId, null, null, cancellationToken);

        var created = await GetProfileAsync(new AdminByIdRequestDto { RestaurantId = request.RestaurantId, AdminUserId = newId }, cancellationToken).ConfigureAwait(false);
        created.Message = "Admin account created successfully.";
        return created;
    }

    public async Task<ApiResponse<AdminUserDto>> UpdateProfileAsync(UpdateAdminProfileRequestDto request, string? correlationId, CancellationToken cancellationToken = default)
    {
        var errors = new List<string>();
        if (string.IsNullOrWhiteSpace(request.FullName) || request.FullName.Trim().Length > 120)
            errors.Add("Full name is required (max 120 characters).");
        if (string.IsNullOrWhiteSpace(request.Email) || !ValidationPatterns.EmailRegex().IsMatch(request.Email.Trim()))
            errors.Add("A valid email address is required.");
        if (errors.Count > 0)
            return ApiResponse<AdminUserDto>.Fail("Validation failed.", ErrorCodes.ValidationFailed, errors, correlationId);

        try
        {
            await _db.ExecuteNonQueryAsync("sp_Admin_UpdateProfile",
            [
                DbParam.In("p_RestaurantId", request.RestaurantId),
                DbParam.In("p_AdminUserId", request.AdminUserId),
                DbParam.In("p_FullName", request.FullName.Trim()),
                DbParam.In("p_Email", request.Email.Trim())
            ], cancellationToken).ConfigureAwait(false);
        }
        catch (Exception ex) when (ex.Message.Contains("Duplicate", StringComparison.OrdinalIgnoreCase))
        {
            return ApiResponse<AdminUserDto>.Fail("That email address is already registered to another admin account.", ErrorCodes.Conflict, correlationId: correlationId);
        }

        await _audit.LogAsync(request.RestaurantId, request.AdminUserId, "Admin", "ADMIN_PROFILE_UPDATED",
            "AdminUser", request.AdminUserId.ToString(), correlationId, null, null, cancellationToken);

        var updated = await GetProfileAsync(new AdminByIdRequestDto { RestaurantId = request.RestaurantId, AdminUserId = request.AdminUserId }, cancellationToken).ConfigureAwait(false);
        updated.Message = "Profile updated successfully.";
        return updated;
    }

    public async Task<ApiResponse<AdminUserDto>> UpdateBySuperAdminAsync(UpdateAdminBySuperAdminRequestDto request, string? correlationId, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.FullName) || string.IsNullOrWhiteSpace(request.Email)
            || !ValidationPatterns.EmailRegex().IsMatch(request.Email.Trim())
            || request.RoleName is not (RoleNames.Admin or RoleNames.SuperAdmin))
        {
            return ApiResponse<AdminUserDto>.Fail("Please provide valid name, email, and role.", ErrorCodes.ValidationFailed, correlationId: correlationId);
        }

        if (request.ActorAdminUserId == request.AdminUserId && !request.IsActive)
        {
            return ApiResponse<AdminUserDto>.Fail("You cannot deactivate your own active account.", ErrorCodes.Conflict, correlationId: correlationId);
        }

        try
        {
            await _db.ExecuteNonQueryAsync("sp_Admin_UpdateBySuperAdmin",
            [
                DbParam.In("p_RestaurantId", request.RestaurantId),
                DbParam.In("p_AdminUserId", request.AdminUserId),
                DbParam.In("p_FullName", request.FullName.Trim()),
                DbParam.In("p_Email", request.Email.Trim()),
                DbParam.In("p_RoleName", request.RoleName),
                DbParam.In("p_IsActive", request.IsActive ? 1 : 0)
            ], cancellationToken).ConfigureAwait(false);
        }
        catch (Exception ex) when (ex.Message.Contains("Duplicate", StringComparison.OrdinalIgnoreCase))
        {
            return ApiResponse<AdminUserDto>.Fail("Email address is already in use by another admin.", ErrorCodes.Conflict, correlationId: correlationId);
        }

        if (!request.IsActive)
        {
            await _db.ExecuteNonQueryAsync("sp_Admin_RevokeAllRefreshTokens", [DbParam.In("p_AdminUserId", request.AdminUserId)], cancellationToken).ConfigureAwait(false);
        }

        await _audit.LogAsync(request.RestaurantId, request.ActorAdminUserId, "Admin", "ADMIN_UPDATED",
            "AdminUser", request.AdminUserId.ToString(), correlationId, null, null, cancellationToken);

        var updated = await GetProfileAsync(new AdminByIdRequestDto { RestaurantId = request.RestaurantId, AdminUserId = request.AdminUserId }, cancellationToken).ConfigureAwait(false);
        updated.Message = "Admin account updated successfully.";
        return updated;
    }

    public async Task<ApiResponse> ChangePasswordAsync(ChangeAdminPasswordRequestDto request, string? correlationId, CancellationToken cancellationToken = default)
    {
        var (pwdOk, pwdErr) = PasswordPolicyValidator.Validate(request.NewPassword);
        if (!pwdOk)
            return ApiResponse.Fail(pwdErr!, ErrorCodes.ValidationFailed, correlationId: correlationId);

        var set = await _db.ExecuteReaderAsync("sp_Admin_GetById", [DbParam.In("p_AdminUserId", request.AdminUserId)], cancellationToken).ConfigureAwait(false);
        var row = set.FirstOrDefault;
        if (row is null || row.GetInt32("RestaurantId") != request.RestaurantId)
            return ApiResponse.Fail("Admin account not found.", ErrorCodes.NotFound, correlationId: correlationId);

        var storedHash = row.GetString("PasswordHash");
        if (!_passwordHasher.Verify(request.CurrentPassword, storedHash))
            return ApiResponse.Fail("Current password is incorrect.", ErrorCodes.InvalidCredentials, correlationId: correlationId);

        var newHash = _passwordHasher.Hash(request.NewPassword);
        await _db.ExecuteNonQueryAsync("sp_Admin_UpdatePasswordHash",
        [
            DbParam.In("p_AdminUserId", request.AdminUserId),
            DbParam.In("p_PasswordHash", newHash)
        ], cancellationToken).ConfigureAwait(false);

        await _db.ExecuteNonQueryAsync("sp_Admin_RevokeAllRefreshTokens", [DbParam.In("p_AdminUserId", request.AdminUserId)], cancellationToken).ConfigureAwait(false);
        await _audit.LogAsync(request.RestaurantId, request.AdminUserId, "Admin", "ADMIN_PASSWORD_CHANGED",
            "AdminUser", request.AdminUserId.ToString(), correlationId, null, null, cancellationToken);

        return ApiResponse.OkMessage("Password changed successfully.");
    }

    public async Task<ApiResponse> SetActiveAsync(AdminSetActiveRequestDto request, string? correlationId, CancellationToken cancellationToken = default)
    {
        if (request.ActorAdminUserId == request.AdminUserId && !request.IsActive)
            return ApiResponse.Fail("You cannot deactivate your own account.", ErrorCodes.Conflict, correlationId: correlationId);

        await _db.ExecuteNonQueryAsync("sp_Admin_SetActive",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_AdminUserId", request.AdminUserId),
            DbParam.In("p_IsActive", request.IsActive ? 1 : 0)
        ], cancellationToken).ConfigureAwait(false);

        if (!request.IsActive)
        {
            await _db.ExecuteNonQueryAsync("sp_Admin_RevokeAllRefreshTokens", [DbParam.In("p_AdminUserId", request.AdminUserId)], cancellationToken).ConfigureAwait(false);
        }

        await _audit.LogAsync(request.RestaurantId, request.ActorAdminUserId, "Admin", request.IsActive ? "ADMIN_ACTIVATED" : "ADMIN_DEACTIVATED",
            "AdminUser", request.AdminUserId.ToString(), correlationId, null, null, cancellationToken);

        return ApiResponse.OkMessage(request.IsActive ? "Admin account activated." : "Admin account deactivated.");
    }

    public async Task<ApiResponse> UnlockAccountAsync(AdminByIdRequestDto request, int? actorAdminUserId, string? correlationId, CancellationToken cancellationToken = default)
    {
        await _db.ExecuteNonQueryAsync("sp_Admin_UnlockAccount",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_AdminUserId", request.AdminUserId)
        ], cancellationToken).ConfigureAwait(false);

        await _audit.LogAsync(request.RestaurantId, actorAdminUserId, "Admin", "ADMIN_UNLOCKED",
            "AdminUser", request.AdminUserId.ToString(), correlationId, null, null, cancellationToken);

        return ApiResponse.OkMessage("Admin account unlocked successfully.");
    }

    public async Task<ApiResponse> DeleteAsync(AdminByIdRequestDto request, int? actorAdminUserId, string? correlationId, CancellationToken cancellationToken = default)
    {
        if (actorAdminUserId == request.AdminUserId)
            return ApiResponse.Fail("You cannot delete your own active account.", ErrorCodes.Conflict, correlationId: correlationId);

        await _db.ExecuteNonQueryAsync("sp_Admin_SoftDelete",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_AdminUserId", request.AdminUserId)
        ], cancellationToken).ConfigureAwait(false);

        await _audit.LogAsync(request.RestaurantId, actorAdminUserId, "Admin", "ADMIN_DELETED",
            "AdminUser", request.AdminUserId.ToString(), correlationId, null, null, cancellationToken);

        return ApiResponse.OkMessage("Admin account deleted successfully.");
    }

    private static AdminUserDto MapAdmin(Dictionary<string, object?> r) => new()
    {
        AdminUserId = r.GetInt32("AdminUserId"),
        RestaurantId = r.GetInt32("RestaurantId"),
        Username = r.GetString("Username"),
        Email = r.GetString("Email"),
        FullName = r.GetString("FullName"),
        RoleName = r.GetString("RoleName", RoleNames.Admin),
        FailedLoginAttempts = r.GetInt32("FailedLoginAttempts"),
        LockoutEndUtc = r.GetNullableDateTime("LockoutEndUtc"),
        LastLoginAt = r.GetNullableDateTime("LastLoginAt"),
        IsActive = r.GetBoolean("IsActive"),
        CreatedAt = r.GetDateTime("CreatedAt")
    };
}

public sealed class AdminPasswordResetService : IAdminPasswordResetService
{
    private readonly IDatabaseExecutor _db;
    private readonly IEmailSender _emailSender;
    private readonly IHmacSigner _hmacSigner;
    private readonly IPasswordHasher _passwordHasher;
    private readonly IAuditLogService _audit;
    private readonly OtpSettings _otpSettings;
    private readonly EncryptionSettings _encryptionSettings;
    private readonly EmailSettings _emailSettings;
    private readonly ApplicationSettings _appSettings;
    private readonly ILogger<AdminPasswordResetService> _logger;

    public AdminPasswordResetService(
        IDatabaseExecutor db,
        IEmailSender emailSender,
        IHmacSigner hmacSigner,
        IPasswordHasher passwordHasher,
        IAuditLogService audit,
        IOptions<OtpSettings> otpSettings,
        IOptions<EncryptionSettings> encryptionSettings,
        IOptions<EmailSettings> emailSettings,
        IOptions<ApplicationSettings> appSettings,
        ILogger<AdminPasswordResetService> logger)
    {
        _db = db;
        _emailSender = emailSender;
        _hmacSigner = hmacSigner;
        _passwordHasher = passwordHasher;
        _audit = audit;
        _otpSettings = otpSettings.Value;
        _encryptionSettings = encryptionSettings.Value;
        _emailSettings = emailSettings.Value;
        _appSettings = appSettings.Value;
        _logger = logger;
    }

    public async Task<ApiResponse<ForgotPasswordSendOtpResponseDto>> SendOtpAsync(
        ForgotPasswordSendOtpRequestDto request,
        bool isDevelopment,
        CancellationToken cancellationToken = default)
    {
        var email = (request.Email ?? string.Empty).Trim().ToLowerInvariant();
        if (string.IsNullOrWhiteSpace(email) || !ValidationPatterns.EmailRegex().IsMatch(email))
            return ApiResponse<ForgotPasswordSendOtpResponseDto>.Fail("Please enter a valid email address.", ErrorCodes.ValidationFailed);
        if (string.IsNullOrWhiteSpace(request.SessionBindingId))
            return ApiResponse<ForgotPasswordSendOtpResponseDto>.Fail("Session binding missing. Please reload the page.", ErrorCodes.ValidationFailed);

        var masked = MaskEmail(email);
        var genericResponse = new ForgotPasswordSendOtpResponseDto
        {
            MaskedEmail = masked,
            ExpiresInSeconds = _otpSettings.ExpirySeconds,
            ResendCooldownSeconds = _otpSettings.ResendCooldownSeconds
        };

        var adminSet = await _db.ExecuteReaderAsync("sp_Admin_GetByEmail", [DbParam.In("p_Email", email)], cancellationToken).ConfigureAwait(false);
        var adminRow = adminSet.FirstOrDefault;
        if (adminRow is null || !adminRow.GetBoolean("IsActive"))
        {
            // Prevent email enumeration: return generic success without revealing existence
            return ApiResponse<ForgotPasswordSendOtpResponseDto>.Ok(genericResponse,
                $"If an active account matches {masked}, a verification OTP has been sent to your email.");
        }

        var now = DateTime.UtcNow;
        var latestSet = await _db.ExecuteReaderAsync("sp_AdminOtp_GetLatest",
        [
            DbParam.In("p_Email", email),
            DbParam.In("p_Purpose", (byte)OtpPurpose.AdminPasswordReset)
        ], cancellationToken).ConfigureAwait(false);

        var requestsInWindow = 1;
        var windowStarted = now;
        var latest = latestSet.FirstOrDefault;
        if (latest is not null)
        {
            var lastSent = latest.GetDateTime("LastSentAtUtc");
            var cooldownRemaining = (int)Math.Ceiling(_otpSettings.ResendCooldownSeconds - (now - lastSent).TotalSeconds);
            if (cooldownRemaining > 0)
            {
                return ApiResponse<ForgotPasswordSendOtpResponseDto>.Fail(
                    $"Please wait {cooldownRemaining} second(s) before requesting another OTP.",
                    ErrorCodes.OtpCooldown);
            }

            var prevWindowStart = latest.GetDateTime("WindowStartedAtUtc");
            var prevCount = latest.GetInt32("RequestsInWindow");
            if ((now - prevWindowStart).TotalMinutes < _otpSettings.RequestWindowMinutes)
            {
                if (prevCount >= _otpSettings.MaxRequestsPerWindow)
                {
                    return ApiResponse<ForgotPasswordSendOtpResponseDto>.Fail(
                        $"Too many password reset OTP requests. Please try again after {_otpSettings.RequestWindowMinutes} minutes.",
                        ErrorCodes.OtpRateLimited);
                }
                requestsInWindow = prevCount + 1;
                windowStarted = prevWindowStart;
            }
        }

        var adminUserId = adminRow.GetInt32("AdminUserId");
        var restaurantId = adminRow.GetInt32("RestaurantId");
        var fullName = adminRow.GetString("FullName");

        // Pull dynamic restaurant name for the email template
        var restSet = await _db.ExecuteReaderAsync("sp_Restaurant_GetById", [DbParam.In("p_RestaurantId", restaurantId)], cancellationToken).ConfigureAwait(false);
        var brandName = restSet.FirstOrDefault?.GetString("Name") ?? _appSettings.ApplicationName;

        var otpLength = Math.Clamp(_otpSettings.Length, 4, 8);
        var otpCode = RandomNumberGenerator.GetInt32(0, (int)Math.Pow(10, otpLength)).ToString(new string('0', otpLength));
        var otpHash = ComputeBoundHash(email, request.SessionBindingId, otpCode);
        var sessionHash = _hmacSigner.ComputeSha256Hex(request.SessionBindingId);

        var sent = await _emailSender.SendPasswordResetOtpAsync(email, fullName, brandName, otpCode, _otpSettings.ExpirySeconds, cancellationToken).ConfigureAwait(false);
        if (!sent)
        {
            _logger.LogError("Failed sending admin password reset email to {MaskedEmail}.", masked);
            return ApiResponse<ForgotPasswordSendOtpResponseDto>.Fail(
                "Unable to send the verification email right now. Please check email service configuration or try again later.",
                ErrorCodes.InternalError);
        }

        await _db.ExecuteNonQueryAsync("sp_AdminOtp_Save",
        [
            DbParam.In("p_RestaurantId", restaurantId),
            DbParam.In("p_AdminUserId", adminUserId),
            DbParam.In("p_Email", email),
            DbParam.In("p_Purpose", (byte)OtpPurpose.AdminPasswordReset),
            DbParam.In("p_OtpHash", otpHash),
            DbParam.In("p_SessionBindingHash", sessionHash),
            DbParam.In("p_ExpiresAtUtc", now.AddSeconds(_otpSettings.ExpirySeconds), DbType.DateTime),
            DbParam.In("p_MaxAttempts", _otpSettings.MaxAttempts),
            DbParam.In("p_RequestsInWindow", requestsInWindow),
            DbParam.In("p_WindowStartedAtUtc", windowStarted, DbType.DateTime),
            DbParam.In("p_ClientIpAddress", request.ClientIpAddress),
            DbParam.Out("p_AdminOtpId", DbType.Int64)
        ], cancellationToken).ConfigureAwait(false);

        // Security: Never return OTP codes to the client in any environment.
        return ApiResponse<ForgotPasswordSendOtpResponseDto>.Ok(genericResponse,
            $"If an active account matches {masked}, a verification OTP has been sent to your email.");
    }

    public async Task<ApiResponse<ForgotPasswordVerifyOtpResponseDto>> VerifyOtpAsync(
        ForgotPasswordVerifyOtpRequestDto request,
        CancellationToken cancellationToken = default)
    {
        var email = (request.Email ?? string.Empty).Trim().ToLowerInvariant();
        var code = (request.OtpCode ?? string.Empty).Trim();
        if (string.IsNullOrWhiteSpace(email) || !ValidationPatterns.EmailRegex().IsMatch(email)
            || !ValidationPatterns.OtpRegex().IsMatch(code))
        {
            return ApiResponse<ForgotPasswordVerifyOtpResponseDto>.Fail("Please enter a valid email and numeric OTP.", ErrorCodes.ValidationFailed);
        }

        var latestSet = await _db.ExecuteReaderAsync("sp_AdminOtp_GetLatest",
        [
            DbParam.In("p_Email", email),
            DbParam.In("p_Purpose", (byte)OtpPurpose.AdminPasswordReset)
        ], cancellationToken).ConfigureAwait(false);

        var row = latestSet.FirstOrDefault;
        if (row is null || row.GetBoolean("IsConsumed"))
            return ApiResponse<ForgotPasswordVerifyOtpResponseDto>.Fail("No active reset OTP found. Please request a new code.", ErrorCodes.OtpInvalid);

        var otpId = row.GetInt64("AdminOtpId");
        var expiresAt = row.GetDateTime("ExpiresAtUtc");
        var attempts = row.GetInt32("AttemptCount");
        var maxAttempts = row.GetInt32("MaxAttempts", _otpSettings.MaxAttempts);

        if (expiresAt <= DateTime.UtcNow)
            return ApiResponse<ForgotPasswordVerifyOtpResponseDto>.Fail("This OTP has expired. Please request a new code.", ErrorCodes.OtpExpired);
        if (attempts >= maxAttempts)
            return ApiResponse<ForgotPasswordVerifyOtpResponseDto>.Fail("Maximum verification attempts exceeded. Please request a new code.", ErrorCodes.OtpMaxAttempts);

        var expectedSession = row.GetString("SessionBindingHash");
        var providedSession = _hmacSigner.ComputeSha256Hex(request.SessionBindingId ?? string.Empty);
        if (!CryptographicOperations.FixedTimeEquals(Encoding.UTF8.GetBytes(expectedSession), Encoding.UTF8.GetBytes(providedSession)))
            return ApiResponse<ForgotPasswordVerifyOtpResponseDto>.Fail("This OTP does not match your current browser session.", ErrorCodes.OtpInvalid);

        var expectedHash = row.GetString("OtpHash");
        var providedHash = ComputeBoundHash(email, request.SessionBindingId ?? string.Empty, code);
        if (!CryptographicOperations.FixedTimeEquals(Encoding.UTF8.GetBytes(expectedHash), Encoding.UTF8.GetBytes(providedHash)))
        {
            await _db.ExecuteNonQueryAsync("sp_AdminOtp_RecordAttempt", [DbParam.In("p_AdminOtpId", otpId)], cancellationToken).ConfigureAwait(false);
            var remaining = Math.Max(0, maxAttempts - (attempts + 1));
            return ApiResponse<ForgotPasswordVerifyOtpResponseDto>.Fail(
                remaining > 0 ? $"Invalid OTP. {remaining} attempt(s) remaining." : "Invalid OTP. Maximum attempts reached. Please request a new code.",
                remaining > 0 ? ErrorCodes.OtpInvalid : ErrorCodes.OtpMaxAttempts);
        }

        await _db.ExecuteNonQueryAsync("sp_AdminOtp_MarkConsumed", [DbParam.In("p_AdminOtpId", otpId)], cancellationToken).ConfigureAwait(false);

        // Fetch current password hash fingerprint so the reset ticket is strictly single-use:
        // the instant the password changes, any replay of this ticket fails signature verification.
        var adminSet = await _db.ExecuteReaderAsync("sp_Admin_GetByEmail", [DbParam.In("p_Email", email)], cancellationToken).ConfigureAwait(false);
        var adminRow = adminSet.FirstOrDefault;
        if (adminRow is null || !adminRow.GetBoolean("IsActive"))
            return ApiResponse<ForgotPasswordVerifyOtpResponseDto>.Fail("Account not found or inactive.", ErrorCodes.NotFound);

        var pwdFingerprint = _hmacSigner.ComputeSha256Hex(adminRow.GetString("PasswordHash"));
        var expUnix = DateTimeOffset.UtcNow.AddMinutes(10).ToUnixTimeSeconds();
        var payload = $"{email}|{request.SessionBindingId}|{expUnix}|{pwdFingerprint}";
        var sig = _hmacSigner.ComputeSignature(_encryptionSettings.OtpHashKey, "RESET|" + payload);
        var ticket = Convert.ToBase64String(Encoding.UTF8.GetBytes($"{expUnix}.{sig}"));

        return ApiResponse<ForgotPasswordVerifyOtpResponseDto>.Ok(new ForgotPasswordVerifyOtpResponseDto
        {
            Verified = true,
            ResetTicket = ticket
        }, "OTP verified. You may now set your new password.");
    }

    public async Task<ApiResponse> ResetPasswordAsync(
        ForgotPasswordResetRequestDto request,
        string? correlationId,
        CancellationToken cancellationToken = default)
    {
        var email = (request.Email ?? string.Empty).Trim().ToLowerInvariant();
        var (pwdOk, pwdErr) = PasswordPolicyValidator.Validate(request.NewPassword);
        if (!pwdOk) return ApiResponse.Fail(pwdErr!, ErrorCodes.ValidationFailed, correlationId: correlationId);

        if (string.IsNullOrWhiteSpace(request.ResetTicket) || string.IsNullOrWhiteSpace(request.SessionBindingId))
            return ApiResponse.Fail("Password reset session is invalid or expired.", ErrorCodes.Unauthorized, correlationId: correlationId);

        string decoded;
        try
        {
            decoded = Encoding.UTF8.GetString(Convert.FromBase64String(request.ResetTicket));
        }
        catch
        {
            return ApiResponse.Fail("Invalid reset ticket.", ErrorCodes.Unauthorized, correlationId: correlationId);
        }

        var dot = decoded.IndexOf('.');
        if (dot <= 0 || !long.TryParse(decoded[..dot], out var expUnix))
            return ApiResponse.Fail("Invalid reset ticket.", ErrorCodes.Unauthorized, correlationId: correlationId);
        if (DateTimeOffset.UtcNow.ToUnixTimeSeconds() > expUnix)
            return ApiResponse.Fail("Your reset window expired. Please request a new OTP.", ErrorCodes.OtpExpired, correlationId: correlationId);

        var adminSet = await _db.ExecuteReaderAsync("sp_Admin_GetByEmail", [DbParam.In("p_Email", email)], cancellationToken).ConfigureAwait(false);
        var adminRow = adminSet.FirstOrDefault;
        if (adminRow is null || !adminRow.GetBoolean("IsActive"))
            return ApiResponse.Fail("Account not found or inactive.", ErrorCodes.NotFound, correlationId: correlationId);

        // Verify signature including current password hash fingerprint (prevents ticket replay!)
        var pwdFingerprint = _hmacSigner.ComputeSha256Hex(adminRow.GetString("PasswordHash"));
        var sig = decoded[(dot + 1)..];
        var payload = $"{email}|{request.SessionBindingId}|{expUnix}|{pwdFingerprint}";
        if (!_hmacSigner.VerifySignature(_encryptionSettings.OtpHashKey, "RESET|" + payload, sig))
            return ApiResponse.Fail("This reset link/session is no longer valid. Please request a new OTP.", ErrorCodes.Unauthorized, correlationId: correlationId);

        var adminUserId = adminRow.GetInt32("AdminUserId");
        var restaurantId = adminRow.GetInt32("RestaurantId");
        var newHash = _passwordHasher.Hash(request.NewPassword);

        await _db.ExecuteNonQueryAsync("sp_Admin_UpdatePasswordHash",
        [
            DbParam.In("p_AdminUserId", adminUserId),
            DbParam.In("p_PasswordHash", newHash)
        ], cancellationToken).ConfigureAwait(false);

        await _db.ExecuteNonQueryAsync("sp_Admin_UnlockAccount",
        [
            DbParam.In("p_RestaurantId", restaurantId),
            DbParam.In("p_AdminUserId", adminUserId)
        ], cancellationToken).ConfigureAwait(false);

        await _db.ExecuteNonQueryAsync("sp_Admin_RevokeAllRefreshTokens", [DbParam.In("p_AdminUserId", adminUserId)], cancellationToken).ConfigureAwait(false);
        await _audit.LogAsync(restaurantId, adminUserId, "Admin", "ADMIN_PASSWORD_RESET_VIA_EMAIL_OTP",
            "AdminUser", adminUserId.ToString(), correlationId, null, null, cancellationToken);

        return ApiResponse.OkMessage("Your password has been reset successfully. Please sign in with your new password.");
    }

    private string ComputeBoundHash(string email, string sessionBindingId, string otpCode)
    {
        if (string.IsNullOrWhiteSpace(_encryptionSettings.OtpHashKey))
            throw new InvalidOperationException("EncryptionSettings:OtpHashKey is not configured.");
        return _hmacSigner.ComputeSignature(_encryptionSettings.OtpHashKey, $"ADMIN_RESET|{email}|{sessionBindingId}|{otpCode}");
    }

    private static string MaskEmail(string email)
    {
        var at = email.IndexOf('@');
        if (at <= 1) return "***";
        return email[0] + new string('*', Math.Min(5, at - 1)) + email[at..];
    }
}

