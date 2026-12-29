using Bite.Domain.Enums;
using Bite.Shared.Responses;

namespace Bite.Application.DTOs;

// ---------------------- AUTH ----------------------
public sealed class AdminLoginRequestDto
{
    public string UsernameOrEmail { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
    public string? ClientIpAddress { get; set; }
}

public sealed class AdminLoginResponseDto
{
    public int AdminUserId { get; set; }
    public int RestaurantId { get; set; }
    public string Username { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public string RoleName { get; set; } = string.Empty;
    public string AccessToken { get; set; } = string.Empty;
    public string RefreshToken { get; set; } = string.Empty;
    public DateTime AccessTokenExpiresAtUtc { get; set; }
}

public sealed class RefreshTokenRequestDto
{
    public string RefreshToken { get; set; } = string.Empty;
    public string? ClientIpAddress { get; set; }
}

public sealed class LogoutRequestDto
{
    public string? RefreshToken { get; set; }
}

// ---------------------- RESTAURANT ----------------------
public sealed class RestaurantInfoDto
{
    public int RestaurantId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Tagline { get; set; }
    public string? LogoPath { get; set; }
    public string? Address { get; set; }
    public string? City { get; set; }
    public string? State { get; set; }
    public string? PostalCode { get; set; }
    public string? Phone { get; set; }
    public string? Email { get; set; }
    public string? GstNumber { get; set; }
    public decimal TaxRatePercent { get; set; }
    public string CurrencySymbol { get; set; } = "₹";
    public string CurrencyCode { get; set; } = "INR";
    public RestaurantDietaryMode DietaryMode { get; set; } = RestaurantDietaryMode.All;
    public bool ShowPrepTime { get; set; } = true;
    public bool EnableCustomerReceiptPrint { get; set; } = true;
    public string? GoogleReviewUrl { get; set; }
    public bool IsPureVeg => DietaryMode == RestaurantDietaryMode.PureVeg;
    public bool AllowsNonVeg => DietaryMode == RestaurantDietaryMode.All;
}

public sealed class RestaurantBrandingRequestDto
{
    public int RestaurantId { get; set; }
}

public sealed class UpdateRestaurantBrandingRequestDto
{
    public int RestaurantId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Tagline { get; set; }
    public string? LogoPath { get; set; }
    public string? Address { get; set; }
    public string? City { get; set; }
    public string? State { get; set; }
    public string? PostalCode { get; set; }
    public string? Phone { get; set; }
    public string? Email { get; set; }
    public string? GstNumber { get; set; }
    public decimal TaxRatePercent { get; set; } = 5.00m;
    public string CurrencySymbol { get; set; } = "₹";
    public string CurrencyCode { get; set; } = "INR";
    public RestaurantDietaryMode DietaryMode { get; set; } = RestaurantDietaryMode.All;
    public bool ShowPrepTime { get; set; } = true;
    public bool EnableCustomerReceiptPrint { get; set; } = true;
    public string? GoogleReviewUrl { get; set; }
    public int? UpdatedByAdminUserId { get; set; }
}

// ---------------------- ADMIN ACCOUNTS & PASSWORD RESET ----------------------
public sealed class AdminUserDto
{
    public int AdminUserId { get; set; }
    public int RestaurantId { get; set; }
    public string Username { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public string RoleName { get; set; } = "Admin";
    public int FailedLoginAttempts { get; set; }
    public DateTime? LockoutEndUtc { get; set; }
    public bool IsLockedOut => LockoutEndUtc.HasValue && LockoutEndUtc.Value > DateTime.UtcNow;
    public DateTime? LastLoginAt { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
}

public sealed class AdminListRequestDto
{
    public int RestaurantId { get; set; }
}

public sealed class AdminByIdRequestDto
{
    public int RestaurantId { get; set; }
    public int AdminUserId { get; set; }
}

public sealed class CreateAdminRequestDto
{
    public int RestaurantId { get; set; }
    public string Username { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
    public string RoleName { get; set; } = "Admin";
    public int? ActorAdminUserId { get; set; }
}

public sealed class UpdateAdminProfileRequestDto
{
    public int RestaurantId { get; set; }
    public int AdminUserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
}

public sealed class UpdateAdminBySuperAdminRequestDto
{
    public int RestaurantId { get; set; }
    public int AdminUserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string RoleName { get; set; } = "Admin";
    public bool IsActive { get; set; } = true;
    public int? ActorAdminUserId { get; set; }
}

public sealed class ChangeAdminPasswordRequestDto
{
    public int RestaurantId { get; set; }
    public int AdminUserId { get; set; }
    public string CurrentPassword { get; set; } = string.Empty;
    public string NewPassword { get; set; } = string.Empty;
}

public sealed class AdminSetActiveRequestDto
{
    public int RestaurantId { get; set; }
    public int AdminUserId { get; set; }
    public bool IsActive { get; set; }
    public int? ActorAdminUserId { get; set; }
}

public sealed class ForgotPasswordSendOtpRequestDto
{
    public string Email { get; set; } = string.Empty;
    public string SessionBindingId { get; set; } = string.Empty;
    public string? ClientIpAddress { get; set; }
}

public sealed class ForgotPasswordSendOtpResponseDto
{
    public string MaskedEmail { get; set; } = string.Empty;
    public int ExpiresInSeconds { get; set; }
    public int ResendCooldownSeconds { get; set; }
}

public sealed class ForgotPasswordVerifyOtpRequestDto
{
    public string Email { get; set; } = string.Empty;
    public string OtpCode { get; set; } = string.Empty;
    public string SessionBindingId { get; set; } = string.Empty;
}

public sealed class ForgotPasswordVerifyOtpResponseDto
{
    public bool Verified { get; set; }
    public string? ResetTicket { get; set; }
}

public sealed class ForgotPasswordResetRequestDto
{
    public string Email { get; set; } = string.Empty;
    public string ResetTicket { get; set; } = string.Empty;
    public string SessionBindingId { get; set; } = string.Empty;
    public string NewPassword { get; set; } = string.Empty;
}

// ---------------------- TABLES & QR ----------------------
public sealed class TableFilterRequestDto
{
    public int RestaurantId { get; set; }
    public bool IncludeInactive { get; set; } = true;
}

public sealed class TableByIdRequestDto
{
    public int RestaurantId { get; set; }
    public int TableId { get; set; }
}

public sealed class ValidateQrRequestDto
{
    public string QrToken { get; set; } = string.Empty;
}

public sealed class TableCreateRequestDto
{
    public int RestaurantId { get; set; }
    public string TableNumber { get; set; } = string.Empty;
    public string TableLabel { get; set; } = string.Empty;
    public int Capacity { get; set; } = 4;
    public string? FloorZone { get; set; }
    public int? AdminUserId { get; set; }
}

public sealed class TableUpdateRequestDto
{
    public int RestaurantId { get; set; }
    public int TableId { get; set; }
    public string TableNumber { get; set; } = string.Empty;
    public string TableLabel { get; set; } = string.Empty;
    public int Capacity { get; set; } = 4;
    public string? FloorZone { get; set; }
    public bool IsActive { get; set; } = true;
    public int? AdminUserId { get; set; }
}

public sealed class TableSetActiveRequestDto
{
    public int RestaurantId { get; set; }
    public int TableId { get; set; }
    public bool IsActive { get; set; }
    public int? AdminUserId { get; set; }
}

public sealed class TableGenerateQrRequestDto
{
    public int RestaurantId { get; set; }
    public int TableId { get; set; }
    public int? AdminUserId { get; set; }
}

public sealed class TableDto
{
    public int TableId { get; set; }
    public int RestaurantId { get; set; }
    public string TableNumber { get; set; } = string.Empty;
    public string TableLabel { get; set; } = string.Empty;
    public int Capacity { get; set; }
    public string? FloorZone { get; set; }
    public bool IsActive { get; set; }
    public int ActiveOrderCount { get; set; }
    public int? ActiveQrVersion { get; set; }
    public DateTime? QrIssuedAt { get; set; }
    public string? QrToken { get; set; }
    public DateTime CreatedAt { get; set; }
}

public sealed class TableQrValidatedDto
{
    public int TableId { get; set; }
    public int RestaurantId { get; set; }
    public string TableNumber { get; set; } = string.Empty;
    public string TableLabel { get; set; } = string.Empty;
    public int QrVersion { get; set; }
    public RestaurantInfoDto Restaurant { get; set; } = new();
}

public sealed class TableOrderHistoryItemDto
{
    public long OrderId { get; set; }
    public string OrderNumber { get; set; } = string.Empty;
    public OrderStatus Status { get; set; }
    public decimal SubtotalAmount { get; set; }
    public decimal TaxAmount { get; set; }
    public decimal GrandTotal { get; set; }
    public DateTime OrderedAt { get; set; }
    public string CustomerName { get; set; } = string.Empty;
    public string CustomerMobile { get; set; } = string.Empty;
}

// ---------------------- CATEGORIES ----------------------
public sealed class CategoryFilterRequestDto
{
    public int RestaurantId { get; set; }
    public bool IncludeInactive { get; set; } = true;
}

public sealed class CategoryByIdRequestDto
{
    public int RestaurantId { get; set; }
    public int CategoryId { get; set; }
}

public sealed class CategorySaveRequestDto
{
    public int RestaurantId { get; set; }
    public int CategoryId { get; set; }
    public string CategoryName { get; set; } = string.Empty;
    public string? Description { get; set; }
    public int DisplayOrder { get; set; }
    public bool IsActive { get; set; } = true;
}

public sealed class CategoryDto
{
    public int CategoryId { get; set; }
    public int RestaurantId { get; set; }
    public string CategoryName { get; set; } = string.Empty;
    public string? Description { get; set; }
    public int DisplayOrder { get; set; }
    public int ItemCount { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
}

// ---------------------- FOOD ITEMS ----------------------
public sealed class FoodItemFilterRequestDto : PagedRequest
{
    public int RestaurantId { get; set; }
    public int? CategoryId { get; set; }
    public bool IncludeInactive { get; set; } = true;
}

public sealed class FoodItemByIdRequestDto
{
    public int RestaurantId { get; set; }
    public int FoodItemId { get; set; }
}

public sealed class FoodItemOptionDto
{
    public string Label { get; set; } = string.Empty;
    public decimal ExtraPrice { get; set; }
    public string? Description { get; set; }
}

public sealed class FoodItemSaveRequestDto
{
    public int RestaurantId { get; set; }
    public int FoodItemId { get; set; }
    public int CategoryId { get; set; }
    public string ItemName { get; set; } = string.Empty;
    public string? Description { get; set; }
    public decimal Price { get; set; }
    public FoodType FoodType { get; set; } = FoodType.Veg;
    public string? ImagePath { get; set; }
    public string? VideoPath { get; set; }
    public int PreparationMinutes { get; set; } = 15;
    public bool IsAvailable { get; set; } = true;
    public bool IsFeatured { get; set; }
    public bool SupportsJain { get; set; }
    public string? OptionGroupName { get; set; }
    public string? CustomOptionsJson { get; set; }
    public int DisplayOrder { get; set; }
    public bool IsActive { get; set; } = true;
}

public sealed class FoodItemAvailabilityRequestDto
{
    public int RestaurantId { get; set; }
    public int FoodItemId { get; set; }
    public bool IsAvailable { get; set; }
}

public sealed class FoodItemDto
{
    public int FoodItemId { get; set; }
    public int RestaurantId { get; set; }
    public int CategoryId { get; set; }
    public string CategoryName { get; set; } = string.Empty;
    public string ItemName { get; set; } = string.Empty;
    public string? Description { get; set; }
    public decimal Price { get; set; }
    public FoodType FoodType { get; set; }
    public string FoodTypeLabel => FoodType.ToString();
    public string? ImagePath { get; set; }
    public string? VideoPath { get; set; }
    public int PreparationMinutes { get; set; }
    public bool IsAvailable { get; set; }
    public bool IsFeatured { get; set; }
    public bool SupportsJain { get; set; }
    public string? OptionGroupName { get; set; }
    public string? CustomOptionsJson { get; set; }
    public int DisplayOrder { get; set; }
    public bool IsActive { get; set; }
}

public sealed class PublicMenuRequestDto
{
    public int RestaurantId { get; set; }
}

public sealed class PublicMenuDto
{
    public RestaurantInfoDto Restaurant { get; set; } = new();
    public List<CategoryDto> Categories { get; set; } = [];
    public List<FoodItemDto> Items { get; set; } = [];
}

// ---------------------- ORDERS ----------------------
public sealed class OrderItemRequestDto
{
    public int FoodItemId { get; set; }
    public int Quantity { get; set; }
}

public sealed class CreateOrderRequestDto
{
    public int RestaurantId { get; set; }
    public int TableId { get; set; }
    public bool IsTakeaway { get; set; }
    public string CustomerName { get; set; } = string.Empty;
    public string MobileNumber { get; set; } = string.Empty;
    public string? Email { get; set; }
    public string? SpecialInstructions { get; set; }
    public string? ClientIpAddress { get; set; }
    public List<OrderItemRequestDto> Items { get; set; } = [];
}

public sealed class OrderFilterRequestDto : PagedRequest
{
    public int RestaurantId { get; set; }
    public OrderStatus? Status { get; set; }
}

public sealed class OrderByIdRequestDto
{
    public int RestaurantId { get; set; }
    public long OrderId { get; set; }
}

public sealed class OrderByNumberRequestDto
{
    public int RestaurantId { get; set; }
    public string OrderNumber { get; set; } = string.Empty;
}

public sealed class UpdateOrderStatusRequestDto
{
    public int RestaurantId { get; set; }
    public long OrderId { get; set; }
    public OrderStatus CurrentStatus { get; set; }
    public OrderStatus NewStatus { get; set; }
    public int? AdminUserId { get; set; }
    public string? Remarks { get; set; }
}

public sealed class OrderItemDto
{
    public long OrderItemId { get; set; }
    public int FoodItemId { get; set; }
    public string ItemName { get; set; } = string.Empty;
    public FoodType FoodType { get; set; }
    public decimal UnitPrice { get; set; }
    public int Quantity { get; set; }
    public decimal LineTotal { get; set; }
}

public sealed class OrderStatusHistoryDto
{
    public long HistoryId { get; set; }
    public OrderStatus? PreviousStatus { get; set; }
    public OrderStatus NewStatus { get; set; }
    public string ChangedByName { get; set; } = string.Empty;
    public string? Remarks { get; set; }
    public DateTime ChangedAt { get; set; }
}

public sealed class OrderDto
{
    public long OrderId { get; set; }
    public string OrderNumber { get; set; } = string.Empty;
    public int RestaurantId { get; set; }
    public int TableId { get; set; }
    public string TableNumber { get; set; } = string.Empty;
    public string TableLabel { get; set; } = string.Empty;
    public long CustomerId { get; set; }
    public string CustomerName { get; set; } = string.Empty;
    public string CustomerMobile { get; set; } = string.Empty;
    public string? CustomerEmail { get; set; }
    public OrderStatus Status { get; set; }
    public string StatusLabel => Status.ToString();
    public decimal SubtotalAmount { get; set; }
    public decimal TaxRatePercent { get; set; }
    public decimal TaxAmount { get; set; }
    public decimal GrandTotal { get; set; }
    public string? SpecialInstructions { get; set; }
    public string? CancelReason { get; set; }
    public DateTime OrderedAt { get; set; }
    public DateTime? AcceptedAt { get; set; }
    public DateTime? PreparingAt { get; set; }
    public DateTime? ReadyAt { get; set; }
    public DateTime? CompletedAt { get; set; }
    public DateTime? CancelledAt { get; set; }
    public List<OrderItemDto> Items { get; set; } = [];
    public List<OrderStatusHistoryDto> History { get; set; } = [];
}

// ---------------------- DASHBOARD ----------------------
public sealed class DashboardRequestDto
{
    public int RestaurantId { get; set; }
}

public sealed class HourlyOrderPointDto
{
    public int HourOfDay { get; set; }
    public int OrderCount { get; set; }
    public decimal Revenue { get; set; }
}

public sealed class DailyRevenuePointDto
{
    public DateTime OrderDate { get; set; }
    public int OrderCount { get; set; }
    public decimal CompletedRevenue { get; set; }
    public decimal CancelledAmount { get; set; }
}

public sealed class StatusDistributionPointDto
{
    public OrderStatus Status { get; set; }
    public string StatusLabel => Status.ToString();
    public int Count { get; set; }
}

public sealed class TopItemPointDto
{
    public int FoodItemId { get; set; }
    public string ItemName { get; set; } = string.Empty;
    public int TotalQuantity { get; set; }
    public decimal TotalRevenue { get; set; }
}

public sealed class MonthlyRevenuePointDto
{
    public string YearMonthLabel { get; set; } = string.Empty;
    public int OrderCount { get; set; }
    public decimal CompletedRevenue { get; set; }
}

public sealed class DashboardSummaryDto
{
    public int TotalOrdersToday { get; set; }
    public decimal CompletedRevenueToday { get; set; }
    public decimal PendingPipelineRevenueToday { get; set; }
    public int PendingOrders { get; set; }
    public int AcceptedOrders { get; set; }
    public int PreparingOrders { get; set; }
    public int ReadyOrders { get; set; }
    public int CompletedOrdersToday { get; set; }
    public int CancelledOrdersToday { get; set; }
    public int TotalFoodItems { get; set; }
    public int ActiveTables { get; set; }
    public long LatestOrderId { get; set; }
    public List<HourlyOrderPointDto> HourlyOrders { get; set; } = [];
    public List<DailyRevenuePointDto> DailyRevenue { get; set; } = [];
    public List<StatusDistributionPointDto> StatusDistribution { get; set; } = [];
    public List<TopItemPointDto> TopItems { get; set; } = [];
    public List<MonthlyRevenuePointDto> MonthlyRevenue { get; set; } = [];
}

// ---------------------- REPORTS ----------------------
public sealed class ReportFilterRequestDto
{
    public int RestaurantId { get; set; }
    public string ReportType { get; set; } = "daily";
    public DateTime? ReportDate { get; set; }
    public DateTime? FromDate { get; set; }
    public DateTime? ToDate { get; set; }
    public int? Year { get; set; }
}

public sealed class ReportExportRequestDto
{
    public int RestaurantId { get; set; }
    public string ReportType { get; set; } = "daily";
    public ReportExportFormat Format { get; set; } = ReportExportFormat.Csv;
    public DateTime? ReportDate { get; set; }
    public DateTime? FromDate { get; set; }
    public DateTime? ToDate { get; set; }
    public int? Year { get; set; }
}

public sealed class TabularReportDto
{
    public string ReportTitle { get; set; } = string.Empty;
    public string ReportType { get; set; } = string.Empty;
    public string PeriodDescription { get; set; } = string.Empty;
    public DateTime GeneratedAtUtc { get; set; } = DateTime.UtcNow;
    public List<string> Columns { get; set; } = [];
    public List<List<string>> Rows { get; set; } = [];
    public Dictionary<string, string> Summary { get; set; } = new();
}

// ---------------------- AUDIT LOGS ----------------------
public sealed class AuditLogFilterRequestDto : PagedRequest
{
    public int RestaurantId { get; set; }
    public int? AdminUserId { get; set; }
    public string? ActorType { get; set; }
    public DateTime? FromDate { get; set; }
    public DateTime? ToDate { get; set; }
}

public sealed class AuditLogDto
{
    public long AuditLogId { get; set; }
    public int? RestaurantId { get; set; }
    public int? AdminUserId { get; set; }
    public string ActorName { get; set; } = string.Empty;
    public string ActorUsername { get; set; } = string.Empty;
    public string ActorType { get; set; } = string.Empty;
    public string Action { get; set; } = string.Empty;
    public string EntityType { get; set; } = string.Empty;
    public string? EntityId { get; set; }
    public string? CorrelationId { get; set; }
    public string? IpAddress { get; set; }
    public string? DetailsJson { get; set; }
    public DateTime CreatedAt { get; set; }
    public string? CustomerName { get; set; }
    public string? CustomerMobile { get; set; }
    public string? CustomerEmail { get; set; }
    public string? TableNumber { get; set; }
    public decimal? OrderGrandTotal { get; set; }
}

// ---------------------- ERROR LOGS ----------------------
public sealed class ErrorLogCreateDto
{
    public string? CorrelationId { get; set; }
    public string SourceApp { get; set; } = "Bite.API";
    public string? Environment { get; set; }
    public string Severity { get; set; } = "Error";
    public string? ErrorCode { get; set; }
    public int? RestaurantId { get; set; }
    public int? AdminUserId { get; set; }
    public string? Username { get; set; }
    public string? HttpMethod { get; set; }
    public string? RequestPath { get; set; }
    public string? QueryString { get; set; }
    public int? StatusCode { get; set; }
    public string? ControllerName { get; set; }
    public string? ActionName { get; set; }
    public string ExceptionType { get; set; } = "System.Exception";
    public string Message { get; set; } = string.Empty;
    public string? InnerExceptionType { get; set; }
    public string? InnerExceptionMessage { get; set; }
    public string? StackTrace { get; set; }
    public string? RequestBody { get; set; }
    public string? HeadersJson { get; set; }
    public string? IpAddress { get; set; }
    public string? UserAgent { get; set; }
    public string? MachineName { get; set; }
    public string? AdditionalDataJson { get; set; }
}

public sealed class ErrorLogFilterRequestDto : PagedRequest
{
    public int? RestaurantId { get; set; }
    public string? SourceApp { get; set; }
    public string? Severity { get; set; }
    public DateTime? FromDate { get; set; }
    public DateTime? ToDate { get; set; }
}

public sealed class ErrorLogByIdRequestDto
{
    public long ErrorLogId { get; set; }
}

public sealed class ErrorLogDto
{
    public long ErrorLogId { get; set; }
    public string? CorrelationId { get; set; }
    public string SourceApp { get; set; } = string.Empty;
    public string? Environment { get; set; }
    public string Severity { get; set; } = "Error";
    public string? ErrorCode { get; set; }
    public int? RestaurantId { get; set; }
    public int? AdminUserId { get; set; }
    public string? Username { get; set; }
    public string? HttpMethod { get; set; }
    public string? RequestPath { get; set; }
    public string? QueryString { get; set; }
    public int? StatusCode { get; set; }
    public string? ControllerName { get; set; }
    public string? ActionName { get; set; }
    public string ExceptionType { get; set; } = string.Empty;
    public string Message { get; set; } = string.Empty;
    public string? InnerExceptionType { get; set; }
    public string? InnerExceptionMessage { get; set; }
    public string? StackTrace { get; set; }
    public string? RequestBody { get; set; }
    public string? HeadersJson { get; set; }
    public string? IpAddress { get; set; }
    public string? UserAgent { get; set; }
    public string? MachineName { get; set; }
    public string? AdditionalDataJson { get; set; }
    public DateTime CreatedAt { get; set; }
}

// ---------------------- API HEALTH ----------------------
public sealed class ApiEndpointCatalogItemDto
{
    public string Module { get; set; } = string.Empty;
    public string HttpMethod { get; set; } = "POST";
    public string Path { get; set; } = string.Empty;
    public string ActionName { get; set; } = string.Empty;
    public string AuthPolicy { get; set; } = "Service HMAC";
    public bool IsSafeProbe { get; set; }
    public bool RequiresSuperAdmin { get; set; }
    public string Description { get; set; } = string.Empty;
}

public sealed class ApiHealthCheckRequestDto
{
    public string Path { get; set; } = string.Empty;
    public string HttpMethod { get; set; } = "POST";
}

public sealed class ApiHealthCheckResultDto
{
    public string Path { get; set; } = string.Empty;
    public string HttpMethod { get; set; } = "POST";
    public string Status { get; set; } = "Unknown"; // Healthy | Unhealthy | Forbidden | Skipped
    public bool IsHealthy { get; set; }
    public string CheckMode { get; set; } = "Live Probe"; // Live Probe | Route + DB Ping
    public int HttpStatusCode { get; set; }
    public long LatencyMs { get; set; }
    public string Message { get; set; } = string.Empty;
    public DateTime CheckedAtUtc { get; set; } = DateTime.UtcNow;
}

public sealed class SystemDbPingDto
{
    public bool IsHealthy { get; set; }
    public long DbLatencyMs { get; set; }
    public string Message { get; set; } = string.Empty;
    public DateTime ServerTimeUtc { get; set; } = DateTime.UtcNow;
    public List<string> RegisteredRoutes { get; set; } = [];
}

// ---------------------- QUEUE / WAITLIST QR ----------------------
public sealed class QueueQrRequestDto
{
    public int RestaurantId { get; set; }
    public int? AdminUserId { get; set; }
}

public sealed class QueueQrTokenDto
{
    public int RestaurantId { get; set; }
    public int Version { get; set; } = 1;
    public string Token { get; set; } = string.Empty;
    public string RestaurantName { get; set; } = string.Empty;
    public string? LogoPath { get; set; }
}

public sealed class ValidateQueueQrRequestDto
{
    public string Token { get; set; } = string.Empty;
}

public sealed class QueueDoorInfoDto
{
    public int RestaurantId { get; set; }
    public string RestaurantName { get; set; } = string.Empty;
    public string? LogoPath { get; set; }
    public string? Tagline { get; set; }
    public int WaitingParties { get; set; }
    public int WaitingGuests { get; set; }
}

public sealed class QueueJoinRequestDto
{
    public int RestaurantId { get; set; }
    public string CustomerName { get; set; } = string.Empty;
    public string MobileNumber { get; set; } = string.Empty;
    public int GuestCount { get; set; } = 2;
    public string? Notes { get; set; }
    public string? ClientIpAddress { get; set; }
}

public sealed class QueueByCodeRequestDto
{
    public int RestaurantId { get; set; }
    public string QueueCode { get; set; } = string.Empty;
}

public sealed class QueueListRequestDto
{
    public int RestaurantId { get; set; }
}

public sealed class QueueUpdateStatusRequestDto
{
    public int RestaurantId { get; set; }
    public long QueueEntryId { get; set; }
    public QueueStatus NewStatus { get; set; }
    public int? AdminUserId { get; set; }
}

public sealed class QueueSummaryDto
{
    public int WaitingParties { get; set; }
    public int WaitingGuests { get; set; }
    public int CalledParties { get; set; }
    public int SeatedToday { get; set; }
    public int CancelledToday { get; set; }
    public long LatestQueueEntryId { get; set; }
}

public sealed class QueueEntryDto
{
    public long QueueEntryId { get; set; }
    public int RestaurantId { get; set; }
    public int TokenNumber { get; set; }
    public string QueueCode { get; set; } = string.Empty;
    public string CustomerName { get; set; } = string.Empty;
    public string MobileNumber { get; set; } = string.Empty;
    public int GuestCount { get; set; }
    public string? Notes { get; set; }
    public QueueStatus Status { get; set; }
    public string StatusLabel => Status == QueueStatus.NoShow ? "No Show" : Status.ToString();
    public DateTime JoinedAt { get; set; }
    public DateTime? CalledAt { get; set; }
    public DateTime? SeatedAt { get; set; }
    public DateTime? CancelledAt { get; set; }
    public int PartiesAhead { get; set; }
    public int GuestsAhead { get; set; }
    public string? RestaurantName { get; set; }
    public string? LogoPath { get; set; }
    public string? RestaurantPhone { get; set; }
}

public sealed class QueueBoardDto
{
    public QueueSummaryDto Summary { get; set; } = new();
    public List<QueueEntryDto> Entries { get; set; } = [];
}

// ---------------------- OPEN MENU (PUBLIC SHAREABLE MENU) ----------------------
public sealed class OpenMenuRequestDto
{
    public int RestaurantId { get; set; }
}

public sealed class OpenMenuSettingsDto
{
    public int RestaurantId { get; set; }
    public bool IsEnabled { get; set; } = true;
}

public sealed class UpdateOpenMenuSettingsRequestDto
{
    public int RestaurantId { get; set; }
    public bool IsEnabled { get; set; }
    public int? AdminUserId { get; set; }
}

public sealed class OpenMenuResponseDto
{
    public bool IsEnabled { get; set; } = true;
    public PublicMenuDto? Menu { get; set; }
}

