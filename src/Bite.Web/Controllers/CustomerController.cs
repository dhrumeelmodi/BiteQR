using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Caching.Memory;
using Microsoft.Extensions.Options;
using System.Text.Json;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Responses;
using Bite.Shared.Utilities;
using Bite.Web.Helpers;
using Bite.Web.Models;

namespace Bite.Web.Controllers;

public sealed class CustomerController : Controller
{
    private const string SourdoughAddonName = "Sourdough Bread Upgrade";
    private static readonly JsonSerializerOptions MenuJsonOptions = new() { PropertyNameCaseInsensitive = true };
    private readonly ICommonApiService _api;
    private readonly IMemoryCache _cache;
    private readonly ApplicationSettings _appSettings;

    public CustomerController(
        ICommonApiService api,
        IMemoryCache cache,
        IOptions<ApplicationSettings> appSettings)
    {
        _api = api;
        _cache = cache;
        _appSettings = appSettings.Value;
    }

    // Simple 30-second cache so Menu, Cart, Checkout, and every ADD / +/- tap avoid hitting MySQL repeatedly.
    // PlaceOrder still verifies final prices authoritatively inside MySQL.
    private async Task<ApiResponse<PublicMenuDto>> GetPublicMenuAsync(int restaurantId, CancellationToken ct)
    {
        var key = $"Bite.PublicMenu.{restaurantId}";
        if (_cache.TryGetValue(key, out PublicMenuDto? cached) && cached is not null)
        {
            return ApiResponse<PublicMenuDto>.Ok(cached);
        }

        var response = await _api.PostAsync<PublicMenuRequestDto, PublicMenuDto>(
            $"{AppConstants.ApiV1Prefix}/customer/menu",
            new PublicMenuRequestDto { RestaurantId = restaurantId },
            cancellationToken: ct);

        if (response.Success && response.Data is not null)
        {
            _cache.Set(key, response.Data, TimeSpan.FromSeconds(30));
        }

        return response;
    }

    /// <summary>
    /// QR landing route (/m/{token}). Validates the signed QR token on the server
    /// and binds the table strictly into server-side session so customers cannot tamper with table IDs.
    /// </summary>
    [HttpGet]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public async Task<IActionResult> ScanQr(string token, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(token))
        {
            ViewData["ErrorMessage"] = "Missing QR token. Please scan the QR code on your dining table.";
            return View("InvalidQr");
        }

        // Safely normalize tokens that some camera/messenger scanners URL-encode or pad with whitespace
        var cleaned = token.Trim();
        try { cleaned = Uri.UnescapeDataString(cleaned); } catch { /* keep raw if malformed escape */ }
        cleaned = new string(cleaned.Where(ch => !char.IsWhiteSpace(ch) && !char.IsControl(ch)).ToArray());

        if (string.IsNullOrEmpty(cleaned) || cleaned.Length > 256)
        {
            ViewData["ErrorMessage"] = "Invalid QR code format. Please scan the official QR code on your dining table.";
            return View("InvalidQr");
        }

        var response = await _api.PostAsync<ValidateQrRequestDto, TableQrValidatedDto>(
            $"{AppConstants.ApiV1Prefix}/customer/validate-qr",
            new ValidateQrRequestDto { QrToken = cleaned },
            cancellationToken: ct);

        if (!response.Success || response.Data is null)
        {
            ViewData["ErrorMessage"] = response.Message;
            return View("InvalidQr");
        }

        var previousTableId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionTableId);
        var wasTakeaway = HttpContext.Session.GetInt32(AppConstants.CustomerSessionIsTakeaway) == 1;
        if (wasTakeaway || (previousTableId.HasValue && previousTableId.Value != response.Data.TableId))
        {
            // Clear cart & previous order context when switching tables or from Takeaway via a new QR scan
            HttpContext.Session.Remove(AppConstants.CustomerSessionCart);
            HttpContext.Session.Remove(AppConstants.CustomerSessionLastOrderNumber);
        }

        HttpContext.Session.Remove(AppConstants.CustomerSessionIsTakeaway);
        HttpContext.Session.SetInt32(AppConstants.CustomerSessionTableId, response.Data.TableId);
        HttpContext.Session.SetInt32(AppConstants.CustomerSessionRestaurantId, response.Data.RestaurantId);
        HttpContext.Session.SetString(AppConstants.CustomerSessionTableNumber, response.Data.TableNumber);
        HttpContext.Session.SetString(AppConstants.CustomerSessionTableLabel, response.Data.TableLabel);
        HttpContext.Session.SetString(AppConstants.CustomerSessionQrToken, cleaned);

        return RedirectToAction(nameof(Menu));
    }

    [HttpGet]
    public async Task<IActionResult> Menu(CancellationToken ct)
    {
        var tableId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionTableId);
        var isTakeaway = HttpContext.Session.GetInt32(AppConstants.CustomerSessionIsTakeaway) == 1;
        var restaurantId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionRestaurantId);
        if ((!tableId.HasValue && !isTakeaway) || !restaurantId.HasValue)
        {
            ViewData["ErrorMessage"] = "Please scan the QR code placed on your dining table or open our public menu to place a takeaway order.";
            return View("InvalidQr");
        }

        var menuResponse = await GetPublicMenuAsync(restaurantId.Value, ct);

        if (!menuResponse.Success || menuResponse.Data is null)
        {
            ViewData["ErrorMessage"] = menuResponse.Message;
            return View("InvalidQr");
        }

        var cart = GetCart();
        return View(new CustomerMenuViewModel
        {
            TableNumber = isTakeaway ? "TAKEAWAY" : (HttpContext.Session.GetString(AppConstants.CustomerSessionTableNumber) ?? ""),
            TableLabel = isTakeaway ? "Takeaway Order" : (HttpContext.Session.GetString(AppConstants.CustomerSessionTableLabel) ?? ""),
            IsTakeaway = isTakeaway,
            Menu = menuResponse.Data,
            CartCount = cart.Sum(i => i.Quantity),
            CartTotal = cart.Sum(i => i.LineTotal),
            CartQuantities = cart.GroupBy(i => i.FoodItemId).ToDictionary(g => g.Key, g => g.Sum(x => x.Quantity)),
            CartPreferences = cart.GroupBy(i => i.FoodItemId).ToDictionary(g => g.Key, g => g.First().Preference),
            CartVariants = cart.Where(i => !string.IsNullOrWhiteSpace(i.Variant))
                              .GroupBy(i => i.FoodItemId)
                              .ToDictionary(g => g.Key, g => g.First().Variant!),
            CartNotes = cart.Where(i => !string.IsNullOrWhiteSpace(i.CookingRequest))
                            .GroupBy(i => i.FoodItemId)
                            .ToDictionary(g => g.Key, g => g.First().CookingRequest!)
        });
    }

    [HttpGet]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public async Task<IActionResult> Cart(CancellationToken ct)
    {
        var vm = await BuildCartSummaryAsync(ct);
        if (vm is null)
        {
            return RedirectToAction(nameof(Menu));
        }

        return View(vm);
    }

    [HttpPost]
    public async Task<IActionResult> UpdateCart([FromBody] CartUpdateAjaxRequest request, CancellationToken ct)
    {
        var tableId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionTableId);
        var isTakeaway = HttpContext.Session.GetInt32(AppConstants.CustomerSessionIsTakeaway) == 1;
        var restaurantId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionRestaurantId);
        if ((!tableId.HasValue && !isTakeaway) || !restaurantId.HasValue)
        {
            return BadRequest(ApiResponse.Fail("Your session expired. Please scan the table QR code or reopen the menu link.", ErrorCodes.InvalidQrToken));
        }

        if (request is null || request.FoodItemId <= 0)
        {
            return BadRequest(ApiResponse.Fail("Invalid item request.", ErrorCodes.ValidationFailed));
        }

        // Authoritative menu lookup ensures customers cannot manipulate prices
        var menuRes = await GetPublicMenuAsync(restaurantId.Value, ct);

        if (!menuRes.Success || menuRes.Data is null)
        {
            return BadRequest(ApiResponse.Fail("Unable to load current menu prices.", ErrorCodes.ApiCommunicationError));
        }

        var menuItem = menuRes.Data.Items.FirstOrDefault(i => i.FoodItemId == request.FoodItemId);
        if (menuItem is null)
        {
            return NotFound(ApiResponse.Fail("Selected food item was not found.", ErrorCodes.NotFound));
        }

        var cart = GetCart();
        var existing = cart.FirstOrDefault(c => c.FoodItemId == request.FoodItemId);
        // Only allow Jain preference when admin enabled SupportsJain for this dish
        var normalizedPref = menuItem.SupportsJain && string.Equals(request.Preference?.Trim(), "Jain", StringComparison.OrdinalIgnoreCase)
            ? "Jain"
            : (request.Preference is null ? (menuItem.SupportsJain ? null : "Regular") : "Regular");
        var normalizedNote = request.CookingRequest is null
            ? null
            : (string.IsNullOrWhiteSpace(request.CookingRequest)
                ? string.Empty
                : request.CookingRequest.Trim()[..Math.Min(request.CookingRequest.Trim().Length, 140)]);

        // Authoritative variant & extra-price resolution from database CustomOptionsJson
        string? resolvedVariant = existing?.Variant;
        decimal resolvedExtraPrice = existing?.ExtraPrice ?? 0m;
        var itemOptions = ParseItemOptions(menuItem.CustomOptionsJson);

        if (request.Variant is not null || existing is null)
        {
            if (itemOptions.Count > 0)
            {
                var reqVar = request.Variant?.Trim() ?? string.Empty;
                var matchedOpt = itemOptions.FirstOrDefault(o =>
                    string.Equals(o.Label.Trim(), reqVar, StringComparison.OrdinalIgnoreCase)) ?? itemOptions[0];

                if (string.Equals(matchedOpt.Label, "Sourdough Bread", StringComparison.OrdinalIgnoreCase))
                {
                    var sourdoughAddon = menuRes.Data.Items.FirstOrDefault(i =>
                        string.Equals(i.ItemName, SourdoughAddonName, StringComparison.OrdinalIgnoreCase));
                    if (sourdoughAddon is not null && !sourdoughAddon.IsAvailable)
                    {
                        return BadRequest(ApiResponse.Fail("Sourdough bread upgrade is currently unavailable.", ErrorCodes.ItemUnavailable));
                    }
                    resolvedVariant = matchedOpt.Label;
                    resolvedExtraPrice = sourdoughAddon is not null ? sourdoughAddon.Price : matchedOpt.ExtraPrice;
                }
                else
                {
                    resolvedVariant = matchedOpt.Label;
                    resolvedExtraPrice = matchedOpt.ExtraPrice;
                }
            }
            else
            {
                resolvedVariant = null;
                resolvedExtraPrice = 0m;
            }
        }

        if (request.Quantity.HasValue)
        {
            var qty = Math.Clamp(request.Quantity.Value, 0, 50);
            if (qty == 0)
            {
                if (existing is not null) cart.Remove(existing);
            }
            else
            {
                if (!menuItem.IsAvailable)
                    return BadRequest(ApiResponse.Fail("This item is currently unavailable.", ErrorCodes.ItemUnavailable));

                if (existing is null)
                {
                    cart.Add(new CartLineItem
                    {
                        FoodItemId = menuItem.FoodItemId,
                        ItemName = menuItem.ItemName,
                        FoodType = menuItem.FoodType,
                        UnitPrice = menuItem.Price,
                        Quantity = qty,
                        ImagePath = menuItem.ImagePath,
                        Preference = normalizedPref ?? "Regular",
                        Variant = resolvedVariant,
                        ExtraPrice = resolvedExtraPrice,
                        CookingRequest = string.IsNullOrEmpty(normalizedNote) ? null : normalizedNote
                    });
                }
                else
                {
                    existing.UnitPrice = menuItem.Price;
                    existing.Quantity = qty;
                    if (normalizedPref is not null) existing.Preference = normalizedPref;
                    existing.Variant = resolvedVariant;
                    existing.ExtraPrice = resolvedExtraPrice;
                    if (normalizedNote is not null) existing.CookingRequest = string.IsNullOrEmpty(normalizedNote) ? null : normalizedNote;
                }
            }
        }
        else
        {
            var newQty = (existing?.Quantity ?? 0) + request.Delta;
            if (newQty > 0 && !menuItem.IsAvailable)
                return BadRequest(ApiResponse.Fail("This item is currently unavailable.", ErrorCodes.ItemUnavailable));

            if (newQty <= 0)
            {
                if (existing is not null) cart.Remove(existing);
            }
            else if (existing is null)
            {
                cart.Add(new CartLineItem
                {
                    FoodItemId = menuItem.FoodItemId,
                    ItemName = menuItem.ItemName,
                    FoodType = menuItem.FoodType,
                    UnitPrice = menuItem.Price,
                    Quantity = Math.Min(newQty, 50),
                    ImagePath = menuItem.ImagePath,
                    Preference = normalizedPref ?? "Regular",
                    Variant = resolvedVariant,
                    ExtraPrice = resolvedExtraPrice,
                    CookingRequest = string.IsNullOrEmpty(normalizedNote) ? null : normalizedNote
                });
            }
            else
            {
                existing.UnitPrice = menuItem.Price;
                existing.Quantity = Math.Min(newQty, 50);
                if (normalizedPref is not null) existing.Preference = normalizedPref;
                existing.Variant = resolvedVariant;
                existing.ExtraPrice = resolvedExtraPrice;
                if (normalizedNote is not null) existing.CookingRequest = string.IsNullOrEmpty(normalizedNote) ? null : normalizedNote;
            }
        }

        SaveCart(cart);
        var summary = BuildCartSummary(menuRes.Data.Restaurant, cart);
        return Ok(ApiResponse<CartSummaryViewModel>.Ok(summary, "Cart updated."));
    }

    [HttpPost]
    public async Task<IActionResult> ClearCart(CancellationToken ct)
    {
        HttpContext.Session.Remove(AppConstants.CustomerSessionCart);
        var vm = await BuildCartSummaryAsync(ct);
        return Ok(ApiResponse<CartSummaryViewModel?>.Ok(vm, "Cart cleared."));
    }

    [HttpGet]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public async Task<IActionResult> Checkout(CancellationToken ct)
    {
        var vm = await BuildCartSummaryAsync(ct);
        if (vm is null || vm.Items.Count == 0)
        {
            return RedirectToAction(nameof(Cart));
        }

        ViewData["VerifiedMobile"] = HttpContext.Session.GetString(AppConstants.CustomerSessionVerifiedMobile);
        ViewData["VerifiedName"] = HttpContext.Session.GetString(AppConstants.CustomerSessionVerifiedName);
        ViewData["VerifiedEmail"] = HttpContext.Session.GetString(AppConstants.CustomerSessionVerifiedEmail);
        return View(vm);
    }

    [HttpPost]
    public async Task<IActionResult> PlaceOrder([FromBody] CheckoutPlaceOrderAjaxRequest? request, CancellationToken ct)
    {
        var tableId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionTableId);
        var isTakeaway = HttpContext.Session.GetInt32(AppConstants.CustomerSessionIsTakeaway) == 1;
        var restaurantId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionRestaurantId);
        var cart = GetCart();

        if ((!tableId.HasValue && !isTakeaway) || !restaurantId.HasValue)
        {
            return BadRequest(ApiResponse.Fail("Your session expired. Please rescan your table QR code or reopen the menu link.", ErrorCodes.InvalidQrToken));
        }

        if (cart.Count == 0)
        {
            return BadRequest(ApiResponse.Fail("Your cart is empty.", ErrorCodes.ValidationFailed));
        }

        var customerName = request?.CustomerName?.Trim() ?? string.Empty;
        var mobile = MobileNormalizer.Normalize(request?.MobileNumber);
        var email = string.IsNullOrWhiteSpace(request?.Email) ? null : request.Email.Trim();
        var orderNote = string.IsNullOrWhiteSpace(request?.SpecialInstructions) ? null : request.SpecialInstructions.Trim();

        // Combine per-item preparation preferences, variants (Bread / Curry) & cooking requests for the kitchen
        var itemNoteParts = new List<string>();
        var sourdoughQty = 0;
        foreach (var item in cart)
        {
            var details = new List<string>();
            if (!string.IsNullOrWhiteSpace(item.Variant))
            {
                if (string.Equals(item.Variant, "Sourdough Bread", StringComparison.OrdinalIgnoreCase))
                {
                    sourdoughQty += item.Quantity;
                    details.Add("Sourdough Bread");
                }
                else
                {
                    details.Add(item.Variant.Trim());
                }
            }
            if (string.Equals(item.Preference, "Jain", StringComparison.OrdinalIgnoreCase))
                details.Add("Jain");
            if (!string.IsNullOrWhiteSpace(item.CookingRequest))
                details.Add(item.CookingRequest.Trim());
            if (details.Count > 0)
                itemNoteParts.Add($"{item.ItemName}: {string.Join(", ", details)}");
        }
        if (orderNote is not null)
            itemNoteParts.Add($"Order note: {orderNote}");

        var combined = itemNoteParts.Count > 0 ? string.Join(" | ", itemNoteParts) : null;
        var notes = combined is not null && combined.Length > 500 ? combined[..500] : combined;

        var orderItems = cart.Select(i => new OrderItemRequestDto { FoodItemId = i.FoodItemId, Quantity = i.Quantity }).ToList();
        if (sourdoughQty > 0)
        {
            var menuRes = await _api.PostAsync<PublicMenuRequestDto, PublicMenuDto>(
                $"{AppConstants.ApiV1Prefix}/customer/menu",
                new PublicMenuRequestDto { RestaurantId = restaurantId.Value },
                cancellationToken: ct);
            var sourdoughAddon = menuRes.Success && menuRes.Data is not null
                ? menuRes.Data.Items.FirstOrDefault(i => string.Equals(i.ItemName, SourdoughAddonName, StringComparison.OrdinalIgnoreCase))
                : null;
            if (sourdoughAddon is null || !sourdoughAddon.IsAvailable)
            {
                return BadRequest(ApiResponse.Fail("Sourdough bread upgrade is currently unavailable. Please edit your cart.", ErrorCodes.ItemUnavailable));
            }
            orderItems.Add(new OrderItemRequestDto { FoodItemId = sourdoughAddon.FoodItemId, Quantity = sourdoughQty });
        }

        if (customerName.Length < 2)
        {
            return BadRequest(ApiResponse.Fail("Please enter your full name (at least 2 letters).", ErrorCodes.ValidationFailed));
        }

        if (!ValidationPatterns.PersonNameRegex().IsMatch(customerName))
        {
            return BadRequest(ApiResponse.Fail("Full name must contain letters only (no numbers or special symbols).", ErrorCodes.ValidationFailed));
        }

        if (!MobileNormalizer.IsValid(mobile))
        {
            return BadRequest(ApiResponse.Fail("Please enter a valid 10-digit mobile number starting with 6-9.", ErrorCodes.ValidationFailed));
        }

        if (email is not null && !ValidationPatterns.EmailRegex().IsMatch(email))
        {
            return BadRequest(ApiResponse.Fail("Please enter a valid email address.", ErrorCodes.ValidationFailed));
        }

        var createRes = await _api.PostAsync<CreateOrderRequestDto, OrderDto>(
            $"{AppConstants.ApiV1Prefix}/orders/create",
            new CreateOrderRequestDto
            {
                RestaurantId = restaurantId.Value,
                TableId = isTakeaway ? 0 : tableId!.Value,
                IsTakeaway = isTakeaway,
                CustomerName = customerName,
                MobileNumber = mobile,
                Email = email,
                SpecialInstructions = notes,
                ClientIpAddress = HttpContext.Connection.RemoteIpAddress?.ToString(),
                Items = orderItems
            },
            cancellationToken: ct);

        if (createRes.Success && createRes.Data is not null)
        {
            HttpContext.Session.Remove(AppConstants.CustomerSessionCart);
            HttpContext.Session.SetString(AppConstants.CustomerSessionLastOrderNumber, createRes.Data.OrderNumber);
            HttpContext.Session.SetString(AppConstants.CustomerSessionVerifiedName, customerName);
            HttpContext.Session.SetString(AppConstants.CustomerSessionVerifiedMobile, mobile);
            HttpContext.Session.SetString(AppConstants.CustomerSessionVerifiedEmail, email ?? string.Empty);
        }

        return createRes.Success ? Ok(createRes) : BadRequest(createRes);
    }

    [HttpGet]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public async Task<IActionResult> OrderConfirmation(string orderNumber, CancellationToken ct)
    {
        var restaurantId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionRestaurantId) ?? _appSettings.DefaultRestaurantId;
        if (string.IsNullOrWhiteSpace(orderNumber))
        {
            orderNumber = HttpContext.Session.GetString(AppConstants.CustomerSessionLastOrderNumber) ?? string.Empty;
        }

        if (string.IsNullOrWhiteSpace(orderNumber))
        {
            return RedirectToAction(nameof(Menu));
        }

        var res = await _api.PostAsync<OrderByNumberRequestDto, OrderDto>(
            $"{AppConstants.ApiV1Prefix}/orders/get-by-number",
            new OrderByNumberRequestDto { RestaurantId = restaurantId, OrderNumber = orderNumber },
            cancellationToken: ct);

        if (!res.Success || res.Data is null)
        {
            ViewData["ErrorMessage"] = "Order could not be found.";
            return View("InvalidQr");
        }

        return View(res.Data);
    }

    private static List<FoodItemOptionDto> ParseItemOptions(string? json)
    {
        if (string.IsNullOrWhiteSpace(json)) return [];
        try
        {
            var list = JsonSerializer.Deserialize<List<FoodItemOptionDto>>(json, MenuJsonOptions);
            return (list ?? []).Where(o => !string.IsNullOrWhiteSpace(o.Label)).ToList();
        }
        catch
        {
            return [];
        }
    }

    private List<CartLineItem> GetCart() =>
        HttpContext.Session.GetJson<List<CartLineItem>>(AppConstants.CustomerSessionCart) ?? [];

    private void SaveCart(List<CartLineItem> items) =>
        HttpContext.Session.SetJson(AppConstants.CustomerSessionCart, items);

    private async Task<CartSummaryViewModel?> BuildCartSummaryAsync(CancellationToken ct)
    {
        var restaurantId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionRestaurantId);
        if (!restaurantId.HasValue) return null;

        var menuRes = await GetPublicMenuAsync(restaurantId.Value, ct);

        if (!menuRes.Success || menuRes.Data is null) return null;

        return BuildCartSummary(menuRes.Data.Restaurant, GetCart());
    }

    private CartSummaryViewModel BuildCartSummary(RestaurantInfoDto restaurant, List<CartLineItem> cart)
    {
        var isTakeaway = HttpContext.Session.GetInt32(AppConstants.CustomerSessionIsTakeaway) == 1;
        return new CartSummaryViewModel
        {
            RestaurantName = restaurant.Name,
            LogoPath = restaurant.LogoPath,
            TableNumber = isTakeaway ? "TAKEAWAY" : (HttpContext.Session.GetString(AppConstants.CustomerSessionTableNumber) ?? string.Empty),
            TableLabel = isTakeaway ? "Takeaway Order" : (HttpContext.Session.GetString(AppConstants.CustomerSessionTableLabel) ?? string.Empty),
            IsTakeaway = isTakeaway,
            CurrencySymbol = restaurant.CurrencySymbol,
            TaxRatePercent = restaurant.TaxRatePercent,
            Items = cart
        };
    }
}

