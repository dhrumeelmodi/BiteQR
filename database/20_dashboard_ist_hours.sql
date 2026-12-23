-- ============================================================================
-- Migration 20: Plot Dashboard Charts in IST (+05:30 / +330 minutes)
-- Fixes sp_Dashboard_GetSummary grouping orders by UTC hour/date/month
-- (e.g., an order at 11:30 AM IST previously plotted at 06:00).
-- WHERE bounds remain UTC (p_TodayStartUtc / p_TodayEndUtc).
-- ============================================================================

DROP PROCEDURE IF EXISTS sp_Dashboard_GetSummary;

DELIMITER //
CREATE PROCEDURE sp_Dashboard_GetSummary(
    IN p_RestaurantId INT,
    IN p_TodayStartUtc DATETIME(3),
    IN p_TodayEndUtc DATETIME(3)
)
BEGIN
    SELECT
        COUNT(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc THEN 1 END) AS TotalOrdersToday,
        COALESCE(SUM(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc AND o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenueToday,
        COALESCE(SUM(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc AND o.Status IN (1,2,3,4) THEN o.GrandTotal ELSE 0.00 END), 0.00) AS PendingPipelineRevenueToday,
        COUNT(CASE WHEN o.Status = 1 THEN 1 END) AS PendingOrders,
        COUNT(CASE WHEN o.Status = 2 THEN 1 END) AS AcceptedOrders,
        COUNT(CASE WHEN o.Status = 3 THEN 1 END) AS PreparingOrders,
        COUNT(CASE WHEN o.Status = 4 THEN 1 END) AS ReadyOrders,
        COUNT(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc AND o.Status = 5 THEN 1 END) AS CompletedOrdersToday,
        COUNT(CASE WHEN o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc AND o.Status = 6 THEN 1 END) AS CancelledOrdersToday,
        (SELECT COUNT(*) FROM FoodItems fi WHERE fi.RestaurantId = p_RestaurantId AND fi.IsDeleted = 0 AND fi.IsActive = 1) AS TotalFoodItems,
        (SELECT COUNT(*) FROM RestaurantTables rt WHERE rt.RestaurantId = p_RestaurantId AND rt.IsDeleted = 0 AND rt.IsActive = 1) AS ActiveTables,
        (SELECT MAX(OrderId) FROM Orders WHERE RestaurantId = p_RestaurantId) AS LatestOrderId
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId;

    -- Hourly Orders (IST)
    SELECT HOUR(DATE_ADD(o.OrderedAt, INTERVAL 330 MINUTE)) AS HourOfDay,
           COUNT(*) AS OrderCount,
           COALESCE(SUM(CASE WHEN o.Status <> 6 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS Revenue
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc
    GROUP BY HOUR(DATE_ADD(o.OrderedAt, INTERVAL 330 MINUTE))
    ORDER BY HourOfDay;

    -- Daily Revenue Trend (IST)
    SELECT DATE(DATE_ADD(o.OrderedAt, INTERVAL 330 MINUTE)) AS OrderDate,
           COUNT(*) AS OrderCount,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue,
           COALESCE(SUM(CASE WHEN o.Status = 6 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CancelledAmount
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= DATE_SUB(p_TodayStartUtc, INTERVAL 6 DAY)
    GROUP BY DATE(DATE_ADD(o.OrderedAt, INTERVAL 330 MINUTE))
    ORDER BY OrderDate;

    -- Order Status Distribution (Today)
    SELECT o.Status, COUNT(*) AS StatusCount
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc
    GROUP BY o.Status
    ORDER BY o.Status;

    -- Top-Selling Dishes (Today)
    SELECT oi.FoodItemId, oi.ItemNameSnapshot AS ItemName,
           SUM(oi.Quantity) AS TotalQuantity,
           SUM(oi.LineTotal) AS TotalRevenue
    FROM OrderItems oi
    INNER JOIN Orders o ON o.OrderId = oi.OrderId
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= p_TodayStartUtc AND o.OrderedAt < p_TodayEndUtc
      AND o.Status <> 6
    GROUP BY oi.FoodItemId, oi.ItemNameSnapshot
    ORDER BY TotalQuantity DESC, TotalRevenue DESC
    LIMIT 8;

    -- Monthly Revenue (IST)
    SELECT DATE_FORMAT(DATE_ADD(o.OrderedAt, INTERVAL 330 MINUTE), '%Y-%m') AS YearMonthLabel,
           COUNT(*) AS OrderCount,
           COALESCE(SUM(CASE WHEN o.Status = 5 THEN o.GrandTotal ELSE 0.00 END), 0.00) AS CompletedRevenue
    FROM Orders o
    WHERE o.RestaurantId = p_RestaurantId
      AND o.OrderedAt >= DATE_SUB(p_TodayStartUtc, INTERVAL 11 MONTH)
    GROUP BY DATE_FORMAT(DATE_ADD(o.OrderedAt, INTERVAL 330 MINUTE), '%Y-%m')
    ORDER BY YearMonthLabel;
END //
DELIMITER ;

