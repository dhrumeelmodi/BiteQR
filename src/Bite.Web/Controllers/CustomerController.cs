using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Options;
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
    private readonly ICommonApiService _api;
    private readonly ApplicationSettings _appSettings;

    public CustomerController(
        ICommonApiService api,
        IOptions<ApplicationSettings> appSettings)
    {
        _api = api;
        _appSettings = appSettings.Value;
    }

    /// <summary>
    /// QR landing route (/m/{token}). Validates the signed QR token on the server
    /// and binds the table strictly into server-side session so customers cannot tamper with table IDs.
    /// </summary>
    [HttpGet]
    public async Task<IActionResult> ScanQr(string token, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(token))
        {
            ViewData["ErrorMessage"] = "Missing QR token. Please scan the QR code on your dining table.";
            return View("InvalidQr");
        }

        var response = await _api.PostAsync<ValidateQrRequestDto, TableQrValidatedDto>(
            $"{AppConstants.ApiV1Prefix}/customer/validate-qr",
            new ValidateQrRequestDto { QrToken = token.Trim() },
            cancellationToken: ct);

        if (!response.Success || response.Data is null)
        {
            ViewData["ErrorMessage"] = response.Message;
            return View("InvalidQr");
        }

        var previousTableId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionTableId);
        if (previousTableId.HasValue && previousTableId.Value != response.Data.TableId)
        {
            // Clear cart when switching tables via a new QR scan
            HttpContext.Session.Remove(AppConstants.CustomerSessionCart);
        }

        HttpContext.Session.SetInt32(AppConstants.CustomerSessionTableId, response.Data.TableId);
        HttpContext.Session.SetInt32(AppConstants.CustomerSessionRestaurantId, response.Data.RestaurantId);
        HttpContext.Session.SetString(AppConstants.CustomerSessionTableNumber, response.Data.TableNumber);
        HttpContext.Session.SetString(AppConstants.CustomerSessionTableLabel, response.Data.TableLabel);
        HttpContext.Session.SetString(AppConstants.CustomerSessionQrToken, token.Trim());

        return RedirectToAction(nameof(Menu));
    }

    [HttpGet]
    public async Task<IActionResult> Menu(CancellationToken ct)
    {
        var tableId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionTableId);
        var restaurantId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionRestaurantId);
        if (!tableId.HasValue || !restaurantId.HasValue)
        {
            ViewData["ErrorMessage"] = "Please scan the QR code placed on your dining table to view the menu and place an order.";
            return View("InvalidQr");
        }

        var menuResponse = await _api.PostAsync<PublicMenuRequestDto, PublicMenuDto>(
            $"{AppConstants.ApiV1Prefix}/customer/menu",
            new PublicMenuRequestDto { RestaurantId = restaurantId.Value },
            cancellationToken: ct);

        if (!menuResponse.Success || menuResponse.Data is null)
        {
            ViewData["ErrorMessage"] = menuResponse.Message;
            return View("InvalidQr");
        }

        var cart = GetCart();
        return View(new CustomerMenuViewModel
        {
            TableNumber = HttpContext.Session.GetString(AppConstants.CustomerSessionTableNumber) ?? "",
            TableLabel = HttpContext.Session.GetString(AppConstants.CustomerSessionTableLabel) ?? "",
            Menu = menuResponse.Data,
            CartCount = cart.Sum(i => i.Quantity),
            CartQuantities = cart.GroupBy(i => i.FoodItemId).ToDictionary(g => g.Key, g => g.Sum(x => x.Quantity))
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
        var restaurantId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionRestaurantId);
        if (!tableId.HasValue || !restaurantId.HasValue)
        {
            return BadRequest(ApiResponse.Fail("Your table session expired. Please scan the table QR code again.", ErrorCodes.InvalidQrToken));
        }

        if (request is null || request.FoodItemId <= 0)
        {
            return BadRequest(ApiResponse.Fail("Invalid item request.", ErrorCodes.ValidationFailed));
        }

        // Authoritative menu lookup ensures customers cannot manipulate prices
        var menuRes = await _api.PostAsync<PublicMenuRequestDto, PublicMenuDto>(
            $"{AppConstants.ApiV1Prefix}/customer/menu",
            new PublicMenuRequestDto { RestaurantId = restaurantId.Value },
            cancellationToken: ct);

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
                        ImagePath = menuItem.ImagePath
                    });
                }
                else
                {
                    existing.UnitPrice = menuItem.Price;
                    existing.Quantity = qty;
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
                    ImagePath = menuItem.ImagePath
                });
            }
            else
            {
                existing.UnitPrice = menuItem.Price;
                existing.Quantity = Math.Min(newQty, 50);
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
        var restaurantId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionRestaurantId);
        var cart = GetCart();

        if (!tableId.HasValue || !restaurantId.HasValue)
        {
            return BadRequest(ApiResponse.Fail("Table session expired. Please rescan your table QR code.", ErrorCodes.InvalidQrToken));
        }

        if (cart.Count == 0)
        {
            return BadRequest(ApiResponse.Fail("Your cart is empty.", ErrorCodes.ValidationFailed));
        }

        var customerName = request?.CustomerName?.Trim() ?? string.Empty;
        var mobile = MobileNormalizer.Normalize(request?.MobileNumber);
        var email = string.IsNullOrWhiteSpace(request?.Email) ? null : request.Email.Trim();
        var notes = string.IsNullOrWhiteSpace(request?.SpecialInstructions) ? null : request.SpecialInstructions.Trim();

        if (customerName.Length < 2)
        {
            return BadRequest(ApiResponse.Fail("Please enter your full name.", ErrorCodes.ValidationFailed));
        }

        if (!MobileNormalizer.IsValid(mobile))
        {
            return BadRequest(ApiResponse.Fail("Please enter a valid 10 to 15 digit mobile number.", ErrorCodes.ValidationFailed));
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
                TableId = tableId.Value,
                CustomerName = customerName,
                MobileNumber = mobile,
                Email = email,
                SpecialInstructions = notes,
                ClientIpAddress = HttpContext.Connection.RemoteIpAddress?.ToString(),
                Items = cart.Select(i => new OrderItemRequestDto { FoodItemId = i.FoodItemId, Quantity = i.Quantity }).ToList()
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

    private List<CartLineItem> GetCart() =>
        HttpContext.Session.GetJson<List<CartLineItem>>(AppConstants.CustomerSessionCart) ?? [];

    private void SaveCart(List<CartLineItem> items) =>
        HttpContext.Session.SetJson(AppConstants.CustomerSessionCart, items);

    private async Task<CartSummaryViewModel?> BuildCartSummaryAsync(CancellationToken ct)
    {
        var restaurantId = HttpContext.Session.GetInt32(AppConstants.CustomerSessionRestaurantId);
        if (!restaurantId.HasValue) return null;

        var menuRes = await _api.PostAsync<PublicMenuRequestDto, PublicMenuDto>(
            $"{AppConstants.ApiV1Prefix}/customer/menu",
            new PublicMenuRequestDto { RestaurantId = restaurantId.Value },
            cancellationToken: ct);

        if (!menuRes.Success || menuRes.Data is null) return null;

        return BuildCartSummary(menuRes.Data.Restaurant, GetCart());
    }

    private CartSummaryViewModel BuildCartSummary(RestaurantInfoDto restaurant, List<CartLineItem> cart) => new()
    {
        RestaurantName = restaurant.Name,
        LogoPath = restaurant.LogoPath,
        TableNumber = HttpContext.Session.GetString(AppConstants.CustomerSessionTableNumber) ?? string.Empty,
        TableLabel = HttpContext.Session.GetString(AppConstants.CustomerSessionTableLabel) ?? string.Empty,
        CurrencySymbol = restaurant.CurrencySymbol,
        TaxRatePercent = restaurant.TaxRatePercent,
        Items = cart
    };
}

