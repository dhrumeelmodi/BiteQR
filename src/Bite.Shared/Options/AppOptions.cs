namespace Bite.Shared.Options;

public sealed class JwtSettings
{
    public const string SectionName = "JwtSettings";
    public string Issuer { get; set; } = "Bite.API";
    public string Audience { get; set; } = "Bite.Clients";
    public string SigningKey { get; set; } = string.Empty;
    public int AccessTokenExpiryMinutes { get; set; } = 30;
    public int RefreshTokenExpiryDays { get; set; } = 7;
    public int MaxFailedLoginAttempts { get; set; } = 5;
    public int LockoutMinutes { get; set; } = 15;
}

public sealed class EncryptionSettings
{
    public const string SectionName = "EncryptionSettings";
    public string PayloadEncryptionKeyBase64 { get; set; } = string.Empty;
    public string QrSigningKey { get; set; } = string.Empty;
    public string OtpHashKey { get; set; } = string.Empty;
    public string ServiceHmacKey { get; set; } = string.Empty;
    public bool EnablePayloadEncryption { get; set; } = false;
    public bool RequireServiceSignature { get; set; } = true;
    public int ServiceSignatureReplayWindowSeconds { get; set; } = 300;
}

public sealed class OtpSettings
{
    public const string SectionName = "OtpSettings";
    public int Length { get; set; } = 6;
    public int ExpirySeconds { get; set; } = 300;
    public int MaxAttempts { get; set; } = 5;
    public int ResendCooldownSeconds { get; set; } = 60;
    public int MaxRequestsPerWindow { get; set; } = 5;
    public int RequestWindowMinutes { get; set; } = 15;
}

public sealed class EmailSettings
{
    public const string SectionName = "EmailSettings";
    public string Provider { get; set; } = "Mock";
    public string SmtpHost { get; set; } = string.Empty;
    public int SmtpPort { get; set; } = 587;
    public bool EnableSsl { get; set; } = true;
    public string Username { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
    public string FromEmail { get; set; } = string.Empty;
    public string FromName { get; set; } = string.Empty;
    public int TimeoutSeconds { get; set; } = 15;
}

public sealed class ApiSettings
{
    public const string SectionName = "ApiSettings";
    public string BaseUrl { get; set; } = string.Empty;
    public int TimeoutSeconds { get; set; } = 30;
    public int CommandTimeoutSeconds { get; set; } = 30;
    public string[] AllowedOrigins { get; set; } = [];
}

public sealed class CacheSettings
{
    public const string SectionName = "CacheSettings";
    public int PublicMenuCacheSeconds { get; set; } = 60;
    public int RestaurantInfoCacheSeconds { get; set; } = 300;
    public int LiveOrderPollIntervalSeconds { get; set; } = 5;
}

public sealed class ApplicationSettings
{
    public const string SectionName = "ApplicationSettings";
    public string ApplicationName { get; set; } = "Bite";
    public string RestaurantName { get; set; } = "The Messy Door Cafe";
    public string ApplicationTagline { get; set; } = "Contactless Table Dining";
    public string DefaultLogoPath { get; set; } = "/assets/images/restaurant-logo.svg";
    public string PublicBaseUrl { get; set; } = string.Empty;
    public int DefaultRestaurantId { get; set; } = 1;
    public string CurrencySymbol { get; set; } = "₹";
    public string CurrencyCode { get; set; } = "INR";
    public string TimeZoneDisplay { get; set; } = "India Standard Time";
    public string OrderPrefix { get; set; } = "ORD";
    public long MaxImageUploadBytes { get; set; } = 15 * 1024 * 1024;
    public long MaxVideoUploadBytes { get; set; } = 50 * 1024 * 1024;
    public int SessionTimeoutMinutes { get; set; } = 60;
    public string CopyrightText { get; set; } = string.Empty;
    public string DevelopedBy { get; set; } = string.Empty;
    public string DesignedBy { get; set; } = string.Empty;
}

