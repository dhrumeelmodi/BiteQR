using Bite.Application.DTOs;
using Bite.Domain.Enums;
using Bite.Shared.Responses;

namespace Bite.Application.Interfaces;

public interface IPasswordHasher
{
    string Hash(string password);
    bool Verify(string password, string storedHash);
    bool NeedsRehash(string storedHash);
}

public interface IJwtTokenService
{
    (string Token, DateTime ExpiresAtUtc) GenerateAccessToken(int adminUserId, int restaurantId, string username, string fullName, string roleName);
    string GenerateRefreshToken();
    string HashToken(string rawToken);
}

public interface IQrTokenService
{
    (string PlainToken, string TokenHash, string Nonce, string EncryptedToken) CreateSignedToken(int restaurantId, int tableId, int nextVersion);
    bool TryVerifyTokenFormat(string rawToken, out int restaurantId, out int tableId, out int version, out string nonce);
    string HashToken(string rawToken);
    string DecryptStoredToken(string encryptedToken);
}

public interface IQrCodeImageService
{
    byte[] GeneratePng(string payloadUrl, int targetPixels = 360);
    string GeneratePngDataUri(string payloadUrl, int targetPixels = 360);
}

public interface IAesGcmProtector
{
    bool IsConfigured { get; }
    string Encrypt(string plaintext);
    string Decrypt(string cipherPayload);
}

public interface IHmacSigner
{
    string ComputeSignature(string key, string canonicalMessage);
    bool VerifySignature(string key, string canonicalMessage, string providedSignature);
    string ComputeSha256Hex(string data);
}

public interface IEmailSender
{
    Task<bool> SendPasswordResetOtpAsync(string toEmail, string recipientName, string restaurantName, string otpCode, int expirySeconds, CancellationToken cancellationToken = default);
}

public interface IOrderNotificationBroadcaster
{
    /// <summary>
    /// Architecture hook for future SignalR hub broadcasting.
    /// Currently logs/publishes in-process events while Admin uses configurable AJAX polling.
    /// </summary>
    Task NotifyNewOrderAsync(OrderDto order, CancellationToken cancellationToken = default);
    Task NotifyOrderStatusChangedAsync(OrderDto order, CancellationToken cancellationToken = default);
}

public interface IFileSecurityValidator
{
    Task<(bool IsValid, string? ErrorMessage)> ValidateImageAsync(Stream fileStream, string originalFileName, long fileLength, long maxBytes, CancellationToken cancellationToken = default);
    Task<(bool IsValid, string? ErrorMessage)> ValidateVideoAsync(Stream fileStream, string originalFileName, long fileLength, long maxBytes, CancellationToken cancellationToken = default);
}

public interface IReportExportService
{
    byte[] ExportToCsv(TabularReportDto report, string? restaurantName = null, string? footerBrand = null);
    byte[] ExportToExcel(TabularReportDto report, string? restaurantName = null, string? footerBrand = null);
    byte[] ExportToPdf(TabularReportDto report, string restaurantName, string? footerBrand = null);
}

public interface IAuthService
{
    Task<ApiResponse<AdminLoginResponseDto>> LoginAsync(AdminLoginRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
    Task<ApiResponse<AdminLoginResponseDto>> RefreshAsync(RefreshTokenRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
    Task<ApiResponse> LogoutAsync(LogoutRequestDto request, CancellationToken cancellationToken = default);
}

public interface IRestaurantService
{
    Task<ApiResponse<RestaurantInfoDto>> GetByIdAsync(int restaurantId, CancellationToken cancellationToken = default);
    Task<ApiResponse<RestaurantInfoDto>> UpdateBrandingAsync(UpdateRestaurantBrandingRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
}

public interface IAdminAccountService
{
    Task<ApiResponse<List<AdminUserDto>>> GetAllAsync(AdminListRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<AdminUserDto>> GetProfileAsync(AdminByIdRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<AdminUserDto>> CreateAsync(CreateAdminRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
    Task<ApiResponse<AdminUserDto>> UpdateProfileAsync(UpdateAdminProfileRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
    Task<ApiResponse<AdminUserDto>> UpdateBySuperAdminAsync(UpdateAdminBySuperAdminRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
    Task<ApiResponse> ChangePasswordAsync(ChangeAdminPasswordRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
    Task<ApiResponse> SetActiveAsync(AdminSetActiveRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
    Task<ApiResponse> UnlockAccountAsync(AdminByIdRequestDto request, int? actorAdminUserId, string? correlationId, CancellationToken cancellationToken = default);
    Task<ApiResponse> DeleteAsync(AdminByIdRequestDto request, int? actorAdminUserId, string? correlationId, CancellationToken cancellationToken = default);
}

public interface IAdminPasswordResetService
{
    Task<ApiResponse<ForgotPasswordSendOtpResponseDto>> SendOtpAsync(ForgotPasswordSendOtpRequestDto request, bool isDevelopment, CancellationToken cancellationToken = default);
    Task<ApiResponse<ForgotPasswordVerifyOtpResponseDto>> VerifyOtpAsync(ForgotPasswordVerifyOtpRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse> ResetPasswordAsync(ForgotPasswordResetRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
}

public interface ITableService
{
    Task<ApiResponse<List<TableDto>>> GetAllAsync(TableFilterRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<TableDto>> GetByIdAsync(TableByIdRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<TableDto>> CreateAsync(TableCreateRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<TableDto>> UpdateAsync(TableUpdateRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse> SetActiveAsync(TableSetActiveRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse> DeleteAsync(TableByIdRequestDto request, int? adminUserId, CancellationToken cancellationToken = default);
    Task<ApiResponse<TableDto>> GenerateOrRegenerateQrAsync(TableGenerateQrRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<TableQrValidatedDto>> ValidateQrTokenAsync(ValidateQrRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<List<TableOrderHistoryItemDto>>> GetOrderHistoryAsync(TableByIdRequestDto request, CancellationToken cancellationToken = default);
}

public interface IFoodCategoryService
{
    Task<ApiResponse<List<CategoryDto>>> GetAllAsync(CategoryFilterRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<CategoryDto>> GetByIdAsync(CategoryByIdRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<CategoryDto>> CreateAsync(CategorySaveRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<CategoryDto>> UpdateAsync(CategorySaveRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse> DeleteAsync(CategoryByIdRequestDto request, CancellationToken cancellationToken = default);
}

public interface IFoodItemService
{
    Task<ApiResponse<PagedResult<FoodItemDto>>> GetAllAsync(FoodItemFilterRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<PublicMenuDto>> GetPublicMenuAsync(PublicMenuRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<FoodItemDto>> GetByIdAsync(FoodItemByIdRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<FoodItemDto>> CreateAsync(FoodItemSaveRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<FoodItemDto>> UpdateAsync(FoodItemSaveRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse> SetAvailabilityAsync(FoodItemAvailabilityRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse> DeleteAsync(FoodItemByIdRequestDto request, CancellationToken cancellationToken = default);
}

public interface IOrderService
{
    Task<ApiResponse<OrderDto>> CreateOrderAsync(CreateOrderRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
    Task<ApiResponse<OrderDto>> GetByIdAsync(OrderByIdRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<OrderDto>> GetByNumberAsync(OrderByNumberRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<PagedResult<OrderDto>>> GetByStatusAsync(OrderFilterRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<OrderDto>> UpdateStatusAsync(UpdateOrderStatusRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
}

public interface IQueueService
{
    Task<ApiResponse<QueueQrTokenDto>> GetDoorQrTokenAsync(int restaurantId, CancellationToken cancellationToken = default);
    Task<ApiResponse<QueueQrTokenDto>> RegenerateDoorQrTokenAsync(QueueQrRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
    Task<ApiResponse<QueueDoorInfoDto>> ValidateDoorQrTokenAsync(ValidateQueueQrRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<QueueEntryDto>> JoinAsync(QueueJoinRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
    Task<ApiResponse<QueueEntryDto>> GetByCodeAsync(QueueByCodeRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<QueueBoardDto>> GetTodayBoardAsync(int restaurantId, CancellationToken cancellationToken = default);
    Task<ApiResponse<QueueBoardDto>> UpdateStatusAsync(QueueUpdateStatusRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
}

public interface IOpenMenuService
{
    Task<ApiResponse<OpenMenuSettingsDto>> GetSettingsAsync(int restaurantId, CancellationToken cancellationToken = default);
    Task<ApiResponse<OpenMenuSettingsDto>> UpdateSettingsAsync(UpdateOpenMenuSettingsRequestDto request, string? correlationId, CancellationToken cancellationToken = default);
    Task<ApiResponse<OpenMenuResponseDto>> GetPublicOpenMenuAsync(int restaurantId, CancellationToken cancellationToken = default);
}

public interface IDashboardService
{
    Task<ApiResponse<DashboardSummaryDto>> GetSummaryAsync(DashboardRequestDto request, CancellationToken cancellationToken = default);
}

public interface IReportService
{
    Task<ApiResponse<TabularReportDto>> GetReportAsync(ReportFilterRequestDto request, CancellationToken cancellationToken = default);
}

public interface IAuditLogService
{
    Task LogAsync(int? restaurantId, int? adminUserId, string actorType, string action, string entityType, string? entityId, string? correlationId, string? ipAddress, string? detailsJson = null, CancellationToken cancellationToken = default);
    Task<ApiResponse<PagedResult<AuditLogDto>>> GetPagedAsync(AuditLogFilterRequestDto request, CancellationToken cancellationToken = default);
}

public interface IErrorLogService
{
    Task<long?> LogAsync(ErrorLogCreateDto entry, CancellationToken cancellationToken = default);
    Task<ApiResponse<PagedResult<ErrorLogDto>>> GetPagedAsync(ErrorLogFilterRequestDto request, CancellationToken cancellationToken = default);
    Task<ApiResponse<ErrorLogDto>> GetByIdAsync(long errorLogId, CancellationToken cancellationToken = default);
}

/// <summary>
/// Centralized API client interface used by Bite.Web MVC controllers.
/// </summary>
public interface ICommonApiService
{
    Task<ApiResponse<TResponse>> PostAsync<TRequest, TResponse>(string relativeEndpoint, TRequest payload, string? bearerToken = null, CancellationToken cancellationToken = default);
    Task<ApiResponse<TResponse>> GetAsync<TResponse>(string relativeEndpoint, string? bearerToken = null, CancellationToken cancellationToken = default);
}

