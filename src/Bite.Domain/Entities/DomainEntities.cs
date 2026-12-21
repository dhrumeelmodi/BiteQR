using Bite.Domain.Enums;

namespace Bite.Domain.Entities;

public class RestaurantEntity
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
    public bool IsActive { get; set; } = true;
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}

public class AdminUser
{
    public int AdminUserId { get; set; }
    public int RestaurantId { get; set; }
    public string Username { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string FullName { get; set; } = string.Empty;
    public string PasswordHash { get; set; } = string.Empty;
    public string RoleName { get; set; } = "Admin";
    public int FailedLoginAttempts { get; set; }
    public DateTime? LockoutEndUtc { get; set; }
    public DateTime? LastLoginAt { get; set; }
    public bool IsActive { get; set; } = true;
    public bool IsDeleted { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}

public class Role
{
    public int RoleId { get; set; }
    public string RoleName { get; set; } = string.Empty;
    public string? Description { get; set; }
    public bool IsActive { get; set; } = true;
}

public class UserRole
{
    public int AdminUserId { get; set; }
    public int RoleId { get; set; }
    public DateTime AssignedAt { get; set; }
}

public class RestaurantTable
{
    public int TableId { get; set; }
    public int RestaurantId { get; set; }
    public string TableNumber { get; set; } = string.Empty;
    public string TableLabel { get; set; } = string.Empty;
    public int Capacity { get; set; } = 4;
    public string? FloorZone { get; set; }
    public bool IsActive { get; set; } = true;
    public bool IsDeleted { get; set; }
    public int? ActiveOrderCount { get; set; }
    public int? ActiveQrVersion { get; set; }
    public DateTime? QrIssuedAt { get; set; }
    public string? ActiveQrTokenPlaintext { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}

public class TableQrCode
{
    public long QrCodeId { get; set; }
    public int TableId { get; set; }
    public int RestaurantId { get; set; }
    public int Version { get; set; }
    public string TokenHash { get; set; } = string.Empty;
    public string TokenNonce { get; set; } = string.Empty;
    public string SignedTokenPreview { get; set; } = string.Empty;
    public bool IsActive { get; set; } = true;
    public DateTime IssuedAt { get; set; }
    public DateTime? RevokedAt { get; set; }
    public int? IssuedByAdminUserId { get; set; }
}

public class FoodCategory
{
    public int CategoryId { get; set; }
    public int RestaurantId { get; set; }
    public string CategoryName { get; set; } = string.Empty;
    public string? Description { get; set; }
    public int DisplayOrder { get; set; }
    public int ItemCount { get; set; }
    public bool IsActive { get; set; } = true;
    public bool IsDeleted { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}

public class FoodItem
{
    public int FoodItemId { get; set; }
    public int RestaurantId { get; set; }
    public int CategoryId { get; set; }
    public string CategoryName { get; set; } = string.Empty;
    public string ItemName { get; set; } = string.Empty;
    public string? Description { get; set; }
    public decimal Price { get; set; }
    public FoodType FoodType { get; set; } = FoodType.Veg;
    public string? ImagePath { get; set; }
    public int PreparationMinutes { get; set; } = 15;
    public bool IsAvailable { get; set; } = true;
    public bool IsFeatured { get; set; }
    public int DisplayOrder { get; set; }
    public bool IsActive { get; set; } = true;
    public bool IsDeleted { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}

public class Customer
{
    public long CustomerId { get; set; }
    public int RestaurantId { get; set; }
    public string CustomerName { get; set; } = string.Empty;
    public string MobileNumber { get; set; } = string.Empty;
    public string? Email { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}

public class CustomerOtpVerification
{
    public long OtpVerificationId { get; set; }
    public int RestaurantId { get; set; }
    public string MobileNumber { get; set; } = string.Empty;
    public OtpPurpose Purpose { get; set; }
    public string OtpHash { get; set; } = string.Empty;
    public string SessionBindingHash { get; set; } = string.Empty;
    public DateTime ExpiresAtUtc { get; set; }
    public int AttemptCount { get; set; }
    public int MaxAttempts { get; set; }
    public bool IsConsumed { get; set; }
    public DateTime? ConsumedAtUtc { get; set; }
    public DateTime LastSentAtUtc { get; set; }
    public int RequestsInWindow { get; set; }
    public DateTime WindowStartedAtUtc { get; set; }
    public string? ClientIpAddress { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class Order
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
    public OrderStatus Status { get; set; } = OrderStatus.Pending;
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
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
    public List<OrderItem> Items { get; set; } = [];
}

public class OrderItem
{
    public long OrderItemId { get; set; }
    public long OrderId { get; set; }
    public int FoodItemId { get; set; }
    public string ItemNameSnapshot { get; set; } = string.Empty;
    public FoodType FoodTypeSnapshot { get; set; }
    public decimal UnitPriceSnapshot { get; set; }
    public int Quantity { get; set; }
    public decimal LineTotal { get; set; }
}

public class OrderStatusHistory
{
    public long HistoryId { get; set; }
    public long OrderId { get; set; }
    public OrderStatus? PreviousStatus { get; set; }
    public OrderStatus NewStatus { get; set; }
    public int? ChangedByAdminUserId { get; set; }
    public string? ChangedByName { get; set; }
    public string? Remarks { get; set; }
    public DateTime ChangedAt { get; set; }
}

public class PaymentTransaction
{
    public long PaymentTransactionId { get; set; }
    public long OrderId { get; set; }
    public string Provider { get; set; } = string.Empty;
    public string? ExternalReference { get; set; }
    public decimal Amount { get; set; }
    public string CurrencyCode { get; set; } = "INR";
    public PaymentStatus Status { get; set; } = PaymentStatus.Pending;
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}

public class AuditLog
{
    public long AuditLogId { get; set; }
    public int? RestaurantId { get; set; }
    public int? AdminUserId { get; set; }
    public string ActorType { get; set; } = string.Empty;
    public string Action { get; set; } = string.Empty;
    public string EntityType { get; set; } = string.Empty;
    public string? EntityId { get; set; }
    public string? CorrelationId { get; set; }
    public string? IpAddress { get; set; }
    public string? DetailsJson { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class RestaurantSetting
{
    public int SettingId { get; set; }
    public int RestaurantId { get; set; }
    public string SettingKey { get; set; } = string.Empty;
    public string SettingValue { get; set; } = string.Empty;
    public string? Description { get; set; }
    public DateTime UpdatedAt { get; set; }
}

