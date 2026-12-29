using System.Data;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Constants;
using Bite.Domain.Enums;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Responses;
using Bite.Shared.Utilities;

namespace Bite.Application.Services;

public sealed class OrderService : IOrderService
{
    private readonly IDatabaseExecutor _db;
    private readonly IOrderNotificationBroadcaster _notifier;
    private readonly IAuditLogService _audit;
    private readonly ApplicationSettings _appSettings;
    private readonly ILogger<OrderService> _logger;

    public OrderService(
        IDatabaseExecutor db,
        IOrderNotificationBroadcaster notifier,
        IAuditLogService audit,
        IOptions<ApplicationSettings> appSettings,
        ILogger<OrderService> logger)
    {
        _db = db;
        _notifier = notifier;
        _audit = audit;
        _appSettings = appSettings.Value;
        _logger = logger;
    }

    public async Task<ApiResponse<OrderDto>> CreateOrderAsync(
        CreateOrderRequestDto request,
        string? correlationId,
        CancellationToken cancellationToken = default)
    {
        var customerName = request.CustomerName?.Trim() ?? string.Empty;
        var mobile = MobileNormalizer.Normalize(request.MobileNumber);
        var errors = new List<string>();
        if (!request.IsTakeaway && request.TableId <= 0) errors.Add("A verified dining table is required.");
        if (customerName.Length < 2)
            errors.Add("Customer full name is required (at least 2 letters).");
        else if (!ValidationPatterns.PersonNameRegex().IsMatch(customerName))
            errors.Add("Full name must contain letters only (no numbers or special symbols).");
        if (!MobileNormalizer.IsValid(mobile))
            errors.Add("Please enter a valid 10-digit Indian mobile number starting with 6-9.");
        if (!string.IsNullOrWhiteSpace(request.Email) && !ValidationPatterns.EmailRegex().IsMatch(request.Email.Trim()))
            errors.Add("Email address format is invalid.");
        if (request.Items is null || request.Items.Count == 0)
            errors.Add("Your cart is empty. Please add at least one food item.");
        else if (request.Items.Any(i => i.FoodItemId <= 0 || i.Quantity <= 0 || i.Quantity > 100))
            errors.Add("One or more order items have invalid quantities.");

        if (errors.Count > 0)
        {
            return ApiResponse<OrderDto>.Fail("Order validation failed.", ErrorCodes.ValidationFailed, errors, correlationId);
        }

        // Consolidate duplicate item lines cleanly
        var consolidatedItems = request.Items!
            .GroupBy(i => i.FoodItemId)
            .Select(g => new OrderItemRequestDto { FoodItemId = g.Key, Quantity = Math.Min(100, g.Sum(x => x.Quantity)) })
            .ToList();

        // Fetch authoritative restaurant tax rate (never trust client-supplied prices or taxes)
        var restSet = await _db.ExecuteReaderAsync("sp_Restaurant_GetById", [DbParam.In("p_RestaurantId", request.RestaurantId)], cancellationToken).ConfigureAwait(false);
        if (restSet.FirstOrDefault is null)
        {
            return ApiResponse<OrderDto>.Fail("Restaurant not found.", ErrorCodes.NotFound, correlationId: correlationId);
        }
        var taxRate = restSet.FirstOrDefault.GetDecimal("TaxRatePercent", 5.00m);
        if (request.IsTakeaway)
        {
            var settingsSet = await _db.ExecuteReaderAsync("sp_Setting_GetAll", [DbParam.In("p_RestaurantId", request.RestaurantId)], cancellationToken).ConfigureAwait(false);
            var openRow = settingsSet.Rows.FirstOrDefault(r => string.Equals(r.GetString("SettingKey"), "OpenMenuEnabled", StringComparison.OrdinalIgnoreCase));
            var rawEnabled = openRow?.GetNullableString("SettingValue")?.Trim();
            var isOpenEnabled = openRow is null || rawEnabled is null or "1" || string.Equals(rawEnabled, "true", StringComparison.OrdinalIgnoreCase);
            if (!isOpenEnabled)
            {
                return ApiResponse<OrderDto>.Fail("Online takeaway ordering is currently paused.", ErrorCodes.ValidationFailed, correlationId: correlationId);
            }
        }

        var orderNumber = OrderNumberGenerator.Generate(_appSettings.OrderPrefix);

        long createdOrderId;
        try
        {
            createdOrderId = await _db.ExecuteTransactionAsync(async tx =>
            {
                // 0. Resolve authoritative TableId (virtual TAKEAWAY counter when IsTakeaway = true)
                var resolvedTableId = request.TableId;
                if (request.IsTakeaway)
                {
                    var twRes = await tx.ExecuteNonQueryAsync("sp_Table_GetOrCreateTakeaway",
                    [
                        DbParam.In("p_RestaurantId", request.RestaurantId),
                        DbParam.Out("p_TableId", DbType.Int32)
                    ], cancellationToken).ConfigureAwait(false);
                    resolvedTableId = twRes.GetOutput<int>("p_TableId");
                }

                // 1. Create or retrieve customer
                var custRes = await tx.ExecuteNonQueryAsync("sp_Customer_CreateOrGet",
                [
                    DbParam.In("p_RestaurantId", request.RestaurantId),
                    DbParam.In("p_CustomerName", customerName),
                    DbParam.In("p_MobileNumber", mobile),
                    DbParam.In("p_Email", string.IsNullOrWhiteSpace(request.Email) ? null : request.Email.Trim()),
                    DbParam.Out("p_CustomerId", DbType.Int64)
                ], cancellationToken).ConfigureAwait(false);
                var customerId = custRes.GetOutput<long>("p_CustomerId");

                // 2. Create order header
                var orderRes = await tx.ExecuteNonQueryAsync("sp_Order_Create",
                [
                    DbParam.In("p_OrderNumber", orderNumber),
                    DbParam.In("p_RestaurantId", request.RestaurantId),
                    DbParam.In("p_TableId", resolvedTableId),
                    DbParam.In("p_CustomerId", customerId),
                    DbParam.In("p_TaxRatePercent", taxRate, DbType.Decimal),
                    DbParam.In("p_SpecialInstructions", string.IsNullOrWhiteSpace(request.SpecialInstructions) ? null : request.SpecialInstructions.Trim()),
                    DbParam.Out("p_OrderId", DbType.Int64)
                ], cancellationToken).ConfigureAwait(false);
                var orderId = orderRes.GetOutput<long>("p_OrderId");

                // 3. Add every item using authoritative DB prices & availability check (FOR UPDATE)
                foreach (var item in consolidatedItems)
                {
                    await tx.ExecuteNonQueryAsync("sp_Order_AddItem",
                    [
                        DbParam.In("p_OrderId", orderId),
                        DbParam.In("p_RestaurantId", request.RestaurantId),
                        DbParam.In("p_FoodItemId", item.FoodItemId),
                        DbParam.In("p_Quantity", item.Quantity)
                    ], cancellationToken).ConfigureAwait(false);
                }

                // 4. Recalculate subtotal, tax, and grand total on the database using DECIMAL precision
                await tx.ExecuteNonQueryAsync("sp_Order_RecalculateTotals",
                [
                    DbParam.In("p_OrderId", orderId),
                    DbParam.Out("p_Subtotal", DbType.Decimal),
                    DbParam.Out("p_TaxAmount", DbType.Decimal),
                    DbParam.Out("p_GrandTotal", DbType.Decimal)
                ], cancellationToken).ConfigureAwait(false);

                return orderId;
            }, IsolationLevel.ReadCommitted, cancellationToken).ConfigureAwait(false);
        }
        catch (Exception ex) when (ex.Message.Contains("ITEM_UNAVAILABLE", StringComparison.OrdinalIgnoreCase))
        {
            return ApiResponse<OrderDto>.Fail("One or more items in your cart are currently unavailable. Please review your cart.", ErrorCodes.ItemUnavailable, correlationId: correlationId);
        }

        var loaded = await GetByIdAsync(new OrderByIdRequestDto { RestaurantId = request.RestaurantId, OrderId = createdOrderId }, cancellationToken).ConfigureAwait(false);
        if (loaded.Success && loaded.Data is not null)
        {
            await _notifier.NotifyNewOrderAsync(loaded.Data, cancellationToken).ConfigureAwait(false);
            var orderDetailsJson = System.Text.Json.JsonSerializer.Serialize(new
            {
                customerName = loaded.Data.CustomerName,
                customerMobile = loaded.Data.CustomerMobile,
                customerEmail = loaded.Data.CustomerEmail,
                tableNumber = loaded.Data.TableNumber,
                isTakeaway = request.IsTakeaway,
                grandTotal = loaded.Data.GrandTotal
            });
            await _audit.LogAsync(request.RestaurantId, null, "Customer", request.IsTakeaway ? "TAKEAWAY_ORDER_CREATED" : "ORDER_CREATED", "Order", loaded.Data.OrderNumber, correlationId, request.ClientIpAddress, orderDetailsJson, cancellationToken);
            loaded.Message = "Order placed successfully!";
            loaded.CorrelationId = correlationId;
        }
        else
        {
            _logger.LogWarning("Order {OrderId} created but failed to reload.", createdOrderId);
        }

        return loaded;
    }

    public async Task<ApiResponse<OrderDto>> GetByIdAsync(OrderByIdRequestDto request, CancellationToken cancellationToken = default)
    {
        var sets = await _db.ExecuteMultipleResultSetsAsync("sp_Order_GetById",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_OrderId", request.OrderId)
        ], cancellationToken).ConfigureAwait(false);

        return MapOrderMultiSet(sets);
    }

    public async Task<ApiResponse<OrderDto>> GetByNumberAsync(OrderByNumberRequestDto request, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.OrderNumber))
        {
            return ApiResponse<OrderDto>.Fail("Order number is required.", ErrorCodes.ValidationFailed);
        }

        var sets = await _db.ExecuteMultipleResultSetsAsync("sp_Order_GetByNumber",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_OrderNumber", request.OrderNumber.Trim().ToUpperInvariant())
        ], cancellationToken).ConfigureAwait(false);

        return MapOrderMultiSet(sets);
    }

    public async Task<ApiResponse<PagedResult<OrderDto>>> GetByStatusAsync(OrderFilterRequestDto request, CancellationToken cancellationToken = default)
    {
        var sets = await _db.ExecuteMultipleResultSetsAsync("sp_Order_GetByStatus",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_Status", request.Status.HasValue ? (byte?)request.Status.Value : null),
            DbParam.In("p_SearchTerm", string.IsNullOrWhiteSpace(request.SearchTerm) ? null : request.SearchTerm.Trim()),
            DbParam.In("p_PageNumber", request.PageNumber),
            DbParam.In("p_PageSize", request.PageSize)
        ], cancellationToken).ConfigureAwait(false);

        var total = sets.Count > 0 && sets[0].FirstOrDefault is not null ? sets[0].FirstOrDefault!.GetInt32("TotalCount") : 0;
        var orders = sets.Count > 1 ? sets[1].Rows.Select(MapOrderHeader).ToList() : [];

        if (sets.Count > 2 && orders.Count > 0)
        {
            var map = orders.ToDictionary(o => o.OrderId);
            foreach (var r in sets[2].Rows)
            {
                var oid = r.GetInt64("OrderId");
                if (map.TryGetValue(oid, out var ord))
                {
                    ord.Items.Add(MapOrderItem(r));
                }
            }
        }

        return ApiResponse<PagedResult<OrderDto>>.Ok(new PagedResult<OrderDto>
        {
            Items = orders,
            TotalCount = total,
            PageNumber = request.PageNumber,
            PageSize = request.PageSize
        });
    }

    public async Task<ApiResponse<OrderDto>> UpdateStatusAsync(
        UpdateOrderStatusRequestDto request,
        string? correlationId,
        CancellationToken cancellationToken = default)
    {
        if (!OrderStateTransitions.CanTransition(request.CurrentStatus, request.NewStatus))
        {
            return ApiResponse<OrderDto>.Fail(
                $"Cannot transition order from {request.CurrentStatus} to {request.NewStatus}.",
                ErrorCodes.InvalidStatusTransition,
                correlationId: correlationId);
        }

        var updated = await _db.ExecuteTransactionAsync(async tx =>
        {
            var res = await tx.ExecuteNonQueryAsync("sp_Order_UpdateStatus",
            [
                DbParam.In("p_RestaurantId", request.RestaurantId),
                DbParam.In("p_OrderId", request.OrderId),
                DbParam.In("p_ExpectedCurrentStatus", (byte)request.CurrentStatus),
                DbParam.In("p_NewStatus", (byte)request.NewStatus),
                DbParam.In("p_AdminUserId", request.AdminUserId),
                DbParam.In("p_Remarks", string.IsNullOrWhiteSpace(request.Remarks) ? null : request.Remarks.Trim()),
                DbParam.Out("p_Updated", DbType.Byte)
            ], cancellationToken).ConfigureAwait(false);
            return res.GetOutput<byte>("p_Updated") == 1;
        }, IsolationLevel.ReadCommitted, cancellationToken).ConfigureAwait(false);

        if (!updated)
        {
            return ApiResponse<OrderDto>.Fail(
                "Order status was modified by another user or order was not found. Please refresh and try again.",
                ErrorCodes.Conflict,
                correlationId: correlationId);
        }

        var loaded = await GetByIdAsync(new OrderByIdRequestDto { RestaurantId = request.RestaurantId, OrderId = request.OrderId }, cancellationToken).ConfigureAwait(false);
        if (loaded.Success && loaded.Data is not null)
        {
            await _notifier.NotifyOrderStatusChangedAsync(loaded.Data, cancellationToken).ConfigureAwait(false);
            var statusDetailsJson = System.Text.Json.JsonSerializer.Serialize(new
            {
                customerName = loaded.Data.CustomerName,
                customerMobile = loaded.Data.CustomerMobile,
                tableNumber = loaded.Data.TableNumber,
                newStatus = request.NewStatus.ToString(),
                remarks = request.Remarks
            });
            await _audit.LogAsync(request.RestaurantId, request.AdminUserId, "Admin", "ORDER_STATUS_UPDATED", "Order", loaded.Data.OrderNumber, correlationId, null, statusDetailsJson, cancellationToken);
            loaded.Message = $"Order status updated to {request.NewStatus}.";
        }

        return loaded;
    }

    private static ApiResponse<OrderDto> MapOrderMultiSet(List<DbResultSet> sets)
    {
        if (sets.Count == 0 || sets[0].FirstOrDefault is null)
        {
            return ApiResponse<OrderDto>.Fail("Order not found.", ErrorCodes.NotFound);
        }

        var order = MapOrderHeader(sets[0].FirstOrDefault!);
        if (sets.Count > 1)
        {
            order.Items = sets[1].Rows.Select(MapOrderItem).ToList();
        }
        if (sets.Count > 2)
        {
            order.History = sets[2].Rows.Select(r => new OrderStatusHistoryDto
            {
                HistoryId = r.GetInt64("HistoryId"),
                PreviousStatus = r["PreviousStatus"] is null or DBNull ? null : (OrderStatus)Convert.ToByte(r["PreviousStatus"]),
                NewStatus = (OrderStatus)r.GetByte("NewStatus"),
                ChangedByName = r.GetString("ChangedByName", "Customer"),
                Remarks = r.GetNullableString("Remarks"),
                ChangedAt = r.GetDateTime("ChangedAt")
            }).ToList();
        }

        return ApiResponse<OrderDto>.Ok(order);
    }

    private static OrderDto MapOrderHeader(Dictionary<string, object?> r) => new()
    {
        OrderId = r.GetInt64("OrderId"),
        OrderNumber = r.GetString("OrderNumber"),
        RestaurantId = r.GetInt32("RestaurantId"),
        TableId = r.GetInt32("TableId"),
        TableNumber = r.GetString("TableNumber"),
        TableLabel = r.GetString("TableLabel"),
        CustomerId = r.GetInt64("CustomerId"),
        CustomerName = r.GetString("CustomerName"),
        CustomerMobile = r.GetString("CustomerMobile"),
        CustomerEmail = r.GetNullableString("CustomerEmail"),
        Status = (OrderStatus)r.GetByte("Status", 1),
        SubtotalAmount = r.GetDecimal("SubtotalAmount"),
        TaxRatePercent = r.GetDecimal("TaxRatePercent"),
        TaxAmount = r.GetDecimal("TaxAmount"),
        GrandTotal = r.GetDecimal("GrandTotal"),
        SpecialInstructions = r.GetNullableString("SpecialInstructions"),
        CancelReason = r.GetNullableString("CancelReason"),
        OrderedAt = r.GetDateTime("OrderedAt"),
        AcceptedAt = r.GetNullableDateTime("AcceptedAt"),
        PreparingAt = r.GetNullableDateTime("PreparingAt"),
        ReadyAt = r.GetNullableDateTime("ReadyAt"),
        CompletedAt = r.GetNullableDateTime("CompletedAt"),
        CancelledAt = r.GetNullableDateTime("CancelledAt")
    };

    private static OrderItemDto MapOrderItem(Dictionary<string, object?> r) => new()
    {
        OrderItemId = r.GetInt64("OrderItemId"),
        FoodItemId = r.GetInt32("FoodItemId"),
        ItemName = r.GetString("ItemNameSnapshot"),
        FoodType = (FoodType)r.GetByte("FoodTypeSnapshot", 1),
        UnitPrice = r.GetDecimal("UnitPriceSnapshot"),
        Quantity = r.GetInt32("Quantity"),
        LineTotal = r.GetDecimal("LineTotal")
    };
}

