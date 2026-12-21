using Bite.Domain.Enums;

namespace Bite.Domain.Constants;

public static class RoleNames
{
    public const string SuperAdmin = "SuperAdmin";
    public const string Admin = "Admin";
    public const string AdminOrSuperAdmin = "SuperAdmin,Admin";
}

public static class PolicyNames
{
    public const string RequireAdmin = "RequireAdmin";
    public const string RequireSuperAdmin = "RequireSuperAdmin";
}

public static class OrderStateTransitions
{
    private static readonly Dictionary<OrderStatus, HashSet<OrderStatus>> Allowed = new()
    {
        [OrderStatus.Pending] = [OrderStatus.Accepted, OrderStatus.Cancelled],
        [OrderStatus.Accepted] = [OrderStatus.Preparing, OrderStatus.Cancelled],
        [OrderStatus.Preparing] = [OrderStatus.Ready, OrderStatus.Cancelled],
        [OrderStatus.Ready] = [OrderStatus.Completed, OrderStatus.Cancelled],
        [OrderStatus.Completed] = [],
        [OrderStatus.Cancelled] = []
    };

    public static bool CanTransition(OrderStatus current, OrderStatus next) =>
        Allowed.TryGetValue(current, out var targets) && targets.Contains(next);

    public static IReadOnlyCollection<OrderStatus> GetNextStatuses(OrderStatus current) =>
        Allowed.TryGetValue(current, out var targets) ? targets : [];
}

public static class SettingKeys
{
    public const string LiveOrderPollIntervalSeconds = "LiveOrderPollIntervalSeconds";
    public const string SoundAlertEnabled = "SoundAlertEnabled";
    public const string OrderPrefix = "OrderPrefix";
    public const string AllowNewOrders = "AllowNewOrders";
    public const string EstimatedPrepMinutes = "EstimatedPrepMinutes";
}

