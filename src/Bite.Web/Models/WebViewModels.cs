using Bite.Application.DTOs;
using Bite.Domain.Enums;

namespace Bite.Web.Models;

public sealed class CartLineItem
{
    public int FoodItemId { get; set; }
    public string ItemName { get; set; } = string.Empty;
    public FoodType FoodType { get; set; }
    public decimal UnitPrice { get; set; }
    public int Quantity { get; set; }
    public string? ImagePath { get; set; }
    public string Preference { get; set; } = "Regular";
    public string? Variant { get; set; }
    public decimal ExtraPrice { get; set; }
    public string? CookingRequest { get; set; }
    public decimal LineTotal => Math.Round((UnitPrice + ExtraPrice) * Quantity, 2, MidpointRounding.AwayFromZero);
}

public sealed class CartSummaryViewModel
{
    public string RestaurantName { get; set; } = string.Empty;
    public string? LogoPath { get; set; }
    public string TableNumber { get; set; } = string.Empty;
    public string TableLabel { get; set; } = string.Empty;
    public bool IsTakeaway { get; set; }
    public string CurrencySymbol { get; set; } = "₹";
    public decimal TaxRatePercent { get; set; } = 5.00m;
    public List<CartLineItem> Items { get; set; } = [];
    public int TotalItemCount => Items.Sum(i => i.Quantity);
    public decimal Subtotal => Math.Round(Items.Sum(i => i.LineTotal), 2, MidpointRounding.AwayFromZero);
    public decimal TaxAmount => Math.Round(Subtotal * TaxRatePercent / 100m, 2, MidpointRounding.AwayFromZero);
    public decimal GrandTotal => Math.Round(Subtotal + TaxAmount, 2, MidpointRounding.AwayFromZero);
}

public sealed class CustomerMenuViewModel
{
    public string TableNumber { get; set; } = string.Empty;
    public string TableLabel { get; set; } = string.Empty;
    public bool IsTakeaway { get; set; }
    public PublicMenuDto Menu { get; set; } = new();
    public int CartCount { get; set; }
    public decimal CartTotal { get; set; }
    public Dictionary<int, int> CartQuantities { get; set; } = [];
    public Dictionary<int, string> CartPreferences { get; set; } = [];
    public Dictionary<int, string> CartVariants { get; set; } = [];
    public Dictionary<int, string> CartNotes { get; set; } = [];
}

public sealed class CartUpdateAjaxRequest
{
    public int FoodItemId { get; set; }
    public int Delta { get; set; }
    public int? Quantity { get; set; }
    public string? Preference { get; set; }
    public string? Variant { get; set; }
    public string? CookingRequest { get; set; }
}

public sealed class CheckoutPlaceOrderAjaxRequest
{
    public string CustomerName { get; set; } = string.Empty;
    public string MobileNumber { get; set; } = string.Empty;
    public string? Email { get; set; }
    public string? SpecialInstructions { get; set; }
}

public sealed class AdminLoginViewModel
{
    public string UsernameOrEmail { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
    public string? ErrorMessage { get; set; }
}

public sealed class TableQrPrintViewModel
{
    public string RestaurantName { get; set; } = string.Empty;
    public string? LogoPath { get; set; }
    public string TableNumber { get; set; } = string.Empty;
    public string TableLabel { get; set; } = string.Empty;
    public int Capacity { get; set; }
    public string? FloorZone { get; set; }
    public int Version { get; set; }
    public string QrUrl { get; set; } = string.Empty;
    public string QrImageDataUri { get; set; } = string.Empty;
}

public sealed class AdminFoodItemFormViewModel
{
    public FoodItemDto? Item { get; set; }
    public List<CategoryDto> Categories { get; set; } = [];
    public bool IsEdit => Item is not null && Item.FoodItemId > 0;
}

public sealed class AdminReportPageViewModel
{
    public string ActiveReportType { get; set; } = "daily";
    public string PageTitle { get; set; } = "Business Reports & Analytics";
    public DateTime DefaultFromDate { get; set; } = Bite.Shared.Utilities.TimeZoneHelper.NowIst.Date.AddDays(-29);
    public DateTime DefaultToDate { get; set; } = Bite.Shared.Utilities.TimeZoneHelper.NowIst.Date;
    public int DefaultYear { get; set; } = Bite.Shared.Utilities.TimeZoneHelper.NowIst.Year;
}

