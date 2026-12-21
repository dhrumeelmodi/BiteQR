using Microsoft.Extensions.Logging;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;

namespace Bite.Infrastructure.Notifications;

/// <summary>
/// SignalR-ready notification broadcaster implementation.
/// Admin live order view currently uses configurable AJAX polling; replacing this
/// service with a SignalR Hub broadcaster requires zero changes to OrderService.
/// </summary>
public sealed class InProcessOrderNotificationBroadcaster : IOrderNotificationBroadcaster
{
    private readonly ILogger<InProcessOrderNotificationBroadcaster> _logger;

    public InProcessOrderNotificationBroadcaster(ILogger<InProcessOrderNotificationBroadcaster> logger)
    {
        _logger = logger;
    }

    public Task NotifyNewOrderAsync(OrderDto order, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("New order event emitted: {OrderNumber} for Table {TableNumber} (Total: {GrandTotal}).",
            order.OrderNumber, order.TableNumber, order.GrandTotal);
        return Task.CompletedTask;
    }

    public Task NotifyOrderStatusChangedAsync(OrderDto order, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Order status event emitted: {OrderNumber} -> {Status}.",
            order.OrderNumber, order.StatusLabel);
        return Task.CompletedTask;
    }
}

