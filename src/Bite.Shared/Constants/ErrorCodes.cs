namespace Bite.Shared.Constants;

/// <summary>
/// Canonical machine-readable error codes shared across Web API and MVC.
/// </summary>
public static class ErrorCodes
{
    public const string ValidationFailed = "VALIDATION_FAILED";
    public const string Unauthorized = "UNAUTHORIZED";
    public const string Forbidden = "FORBIDDEN";
    public const string NotFound = "NOT_FOUND";
    public const string Conflict = "CONFLICT";
    public const string InvalidQrToken = "INVALID_QR_TOKEN";
    public const string TableInactive = "TABLE_INACTIVE";
    public const string OtpInvalid = "OTP_INVALID";
    public const string OtpExpired = "OTP_EXPIRED";
    public const string OtpMaxAttempts = "OTP_MAX_ATTEMPTS";
    public const string OtpCooldown = "OTP_COOLDOWN";
    public const string OtpRateLimited = "OTP_RATE_LIMITED";
    public const string OtpNotVerified = "OTP_NOT_VERIFIED";
    public const string AccountLocked = "ACCOUNT_LOCKED";
    public const string InvalidCredentials = "INVALID_CREDENTIALS";
    public const string InvalidStatusTransition = "INVALID_STATUS_TRANSITION";
    public const string ItemUnavailable = "ITEM_UNAVAILABLE";
    public const string CategoryInUse = "CATEGORY_IN_USE";
    public const string FileValidationFailed = "FILE_VALIDATION_FAILED";
    public const string RateLimited = "RATE_LIMITED";
    public const string ServiceAuthFailed = "SERVICE_AUTH_FAILED";
    public const string DatabaseError = "DATABASE_ERROR";
    public const string InternalError = "INTERNAL_ERROR";
    public const string ApiCommunicationError = "API_COMMUNICATION_ERROR";
}

