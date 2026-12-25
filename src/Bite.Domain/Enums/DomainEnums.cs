namespace Bite.Domain.Enums;

public enum OrderStatus : byte
{
    Pending = 1,
    Accepted = 2,
    Preparing = 3,
    Ready = 4,
    Completed = 5,
    Cancelled = 6
}

public enum FoodType : byte
{
    Veg = 1,
    NonVeg = 2,
    Egg = 3,
    Vegan = 4
}

public enum RestaurantDietaryMode : byte
{
    All = 1,
    PureVeg = 2,
    VegAndVegan = 3
}

public enum PaymentStatus : byte
{
    Pending = 1,
    Authorized = 2,
    Paid = 3,
    Failed = 4,
    Refunded = 5
}

public enum OtpPurpose : byte
{
    OrderPlacement = 1,
    CustomerVerification = 2,
    AdminPasswordReset = 3
}

public enum ReportExportFormat : byte
{
    Csv = 1,
    Excel = 2,
    Pdf = 3
}

public enum QueueStatus : byte
{
    Waiting = 1,
    Called = 2,
    Seated = 3,
    Cancelled = 4,
    NoShow = 5
}

