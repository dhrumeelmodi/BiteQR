namespace Bite.Shared.Constants;

/// <summary>
/// Shared header names, session keys, and application-wide constants.
/// </summary>
public static class AppConstants
{
    public const string CorrelationIdHeader = "X-Correlation-Id";
    public const string ServiceTimestampHeader = "X-Service-Timestamp";
    public const string ServiceNonceHeader = "X-Service-Nonce";
    public const string ServiceSignatureHeader = "X-Service-Signature";
    public const string ServiceEncryptedHeader = "X-Payload-Encrypted";
    public const string AntiforgeryHeader = "RequestVerificationToken";

    public const string CustomerSessionTableId = "Customer.TableId";
    public const string CustomerSessionRestaurantId = "Customer.RestaurantId";
    public const string CustomerSessionTableNumber = "Customer.TableNumber";
    public const string CustomerSessionTableLabel = "Customer.TableLabel";
    public const string CustomerSessionQrToken = "Customer.QrToken";
    public const string CustomerSessionCart = "Customer.Cart";
    public const string CustomerSessionVerifiedMobile = "Customer.VerifiedMobile";
    public const string CustomerSessionVerifiedName = "Customer.VerifiedName";
    public const string CustomerSessionVerifiedEmail = "Customer.VerifiedEmail";
    public const string CustomerSessionLastOrderNumber = "Customer.LastOrderNumber";
    public const string CustomerSessionQueueRestaurantId = "Customer.QueueRestaurantId";
    public const string CustomerSessionQueueCode = "Customer.QueueCode";
    public const string CustomerSessionIsTakeaway = "Customer.IsTakeaway";

    public const string AdminSessionAccessToken = "Admin.JwtAccessToken";
    public const string AdminSessionRefreshToken = "Admin.JwtRefreshToken";
    public const string AdminSessionTokenExpiryUtc = "Admin.JwtExpiryUtc";
    public const string AdminSessionRestaurantId = "Admin.RestaurantId";
    public const string AdminSessionDisplayName = "Admin.DisplayName";
    public const string AdminSessionUserId = "Admin.UserId";
    public const string AdminSessionRole = "Admin.Role";

    public const string ApiV1Prefix = "api/v1";
}

