using System.Data;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Enums;
using Bite.Shared.Constants;
using Bite.Shared.Responses;
using Bite.Shared.Utilities;

namespace Bite.Application.Services;

public sealed class DashboardService : IDashboardService
{
    private readonly IDatabaseExecutor _db;

    public DashboardService(IDatabaseExecutor db)
    {
        _db = db;
    }

    public async Task<ApiResponse<DashboardSummaryDto>> GetSummaryAsync(DashboardRequestDto request, CancellationToken cancellationToken = default)
    {
        var todayStartUtc = DateTime.UtcNow.Date;
        var todayEndUtc = todayStartUtc.AddDays(1);

        var sets = await _db.ExecuteMultipleResultSetsAsync("sp_Dashboard_GetSummary",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_TodayStartUtc", todayStartUtc, DbType.DateTime),
            DbParam.In("p_TodayEndUtc", todayEndUtc, DbType.DateTime)
        ], cancellationToken).ConfigureAwait(false);

        var dto = new DashboardSummaryDto();
        if (sets.Count > 0 && sets[0].FirstOrDefault is not null)
        {
            var r = sets[0].FirstOrDefault!;
            dto.TotalOrdersToday = r.GetInt32("TotalOrdersToday");
            dto.CompletedRevenueToday = r.GetDecimal("CompletedRevenueToday");
            dto.PendingPipelineRevenueToday = r.GetDecimal("PendingPipelineRevenueToday");
            dto.PendingOrders = r.GetInt32("PendingOrders");
            dto.AcceptedOrders = r.GetInt32("AcceptedOrders");
            dto.PreparingOrders = r.GetInt32("PreparingOrders");
            dto.ReadyOrders = r.GetInt32("ReadyOrders");
            dto.CompletedOrdersToday = r.GetInt32("CompletedOrdersToday");
            dto.CancelledOrdersToday = r.GetInt32("CancelledOrdersToday");
            dto.TotalFoodItems = r.GetInt32("TotalFoodItems");
            dto.ActiveTables = r.GetInt32("ActiveTables");
            dto.LatestOrderId = r.GetInt64("LatestOrderId");
        }

        if (sets.Count > 1)
        {
            dto.HourlyOrders = sets[1].Rows.Select(r => new HourlyOrderPointDto
            {
                HourOfDay = r.GetInt32("HourOfDay"),
                OrderCount = r.GetInt32("OrderCount"),
                Revenue = r.GetDecimal("Revenue")
            }).ToList();
        }

        if (sets.Count > 2)
        {
            dto.DailyRevenue = sets[2].Rows.Select(r => new DailyRevenuePointDto
            {
                OrderDate = r.GetDateTime("OrderDate"),
                OrderCount = r.GetInt32("OrderCount"),
                CompletedRevenue = r.GetDecimal("CompletedRevenue"),
                CancelledAmount = r.GetDecimal("CancelledAmount")
            }).ToList();
        }

        if (sets.Count > 3)
        {
            dto.StatusDistribution = sets[3].Rows.Select(r => new StatusDistributionPointDto
            {
                Status = (OrderStatus)r.GetByte("Status", 1),
                Count = r.GetInt32("StatusCount")
            }).ToList();
        }

        if (sets.Count > 4)
        {
            dto.TopItems = sets[4].Rows.Select(r => new TopItemPointDto
            {
                FoodItemId = r.GetInt32("FoodItemId"),
                ItemName = r.GetString("ItemName"),
                TotalQuantity = r.GetInt32("TotalQuantity"),
                TotalRevenue = r.GetDecimal("TotalRevenue")
            }).ToList();
        }

        if (sets.Count > 5)
        {
            dto.MonthlyRevenue = sets[5].Rows.Select(r => new MonthlyRevenuePointDto
            {
                YearMonthLabel = r.GetString("YearMonthLabel"),
                OrderCount = r.GetInt32("OrderCount"),
                CompletedRevenue = r.GetDecimal("CompletedRevenue")
            }).ToList();
        }

        return ApiResponse<DashboardSummaryDto>.Ok(dto);
    }
}

public sealed class ReportService : IReportService
{
    private readonly IDatabaseExecutor _db;

    public ReportService(IDatabaseExecutor db)
    {
        _db = db;
    }

    public async Task<ApiResponse<TabularReportDto>> GetReportAsync(ReportFilterRequestDto request, CancellationToken cancellationToken = default)
    {
        var type = (request.ReportType ?? "daily").Trim().ToLowerInvariant();
        var fromDate = (request.FromDate ?? DateTime.UtcNow.AddDays(-29)).Date;
        var toDate = (request.ToDate ?? DateTime.UtcNow).Date;
        var reportDate = (request.ReportDate ?? DateTime.UtcNow).Date;
        var year = request.Year ?? DateTime.UtcNow.Year;

        if (fromDate > toDate)
        {
            return ApiResponse<TabularReportDto>.Fail("From date cannot be after To date.", ErrorCodes.ValidationFailed);
        }

        return type switch
        {
            "daily" => await BuildDailyOrderReportAsync(request.RestaurantId, reportDate, cancellationToken),
            "date-wise" => await BuildDateWiseReportAsync(request.RestaurantId, "sp_Order_GetDateWiseReport", "Date-Wise Order Report", type, fromDate, toDate, cancellationToken),
            "daily-revenue" => await BuildDateWiseReportAsync(request.RestaurantId, "sp_Order_GetDailyRevenueReport", "Daily Revenue Report", type, fromDate, toDate, cancellationToken),
            "monthly" => await BuildMonthlyReportAsync(request.RestaurantId, year, cancellationToken),
            "yearly" => await BuildYearlyReportAsync(request.RestaurantId, cancellationToken),
            "table-wise" => await BuildTableWiseReportAsync(request.RestaurantId, fromDate, toDate, cancellationToken),
            "food-item-wise" => await BuildFoodItemWiseReportAsync(request.RestaurantId, fromDate, toDate, cancellationToken),
            "category-wise" => await BuildCategoryWiseReportAsync(request.RestaurantId, fromDate, toDate, cancellationToken),
            "cancelled" => await BuildCancelledReportAsync(request.RestaurantId, fromDate, toDate, cancellationToken),
            "customer-wise" => await BuildCustomerWiseReportAsync(request.RestaurantId, fromDate, toDate, cancellationToken),
            _ => ApiResponse<TabularReportDto>.Fail($"Unsupported report type '{request.ReportType}'.", ErrorCodes.ValidationFailed)
        };
    }

    private async Task<ApiResponse<TabularReportDto>> BuildDailyOrderReportAsync(int restaurantId, DateTime date, CancellationToken ct)
    {
        var sets = await _db.ExecuteMultipleResultSetsAsync("sp_Order_GetDailyReport",
        [
            DbParam.In("p_RestaurantId", restaurantId),
            DbParam.In("p_ReportDate", date, DbType.Date)
        ], ct).ConfigureAwait(false);

        var rows = sets.Count > 0 ? sets[0].Rows : [];
        var summaryRow = sets.Count > 1 ? sets[1].FirstOrDefault : null;

        var report = new TabularReportDto
        {
            ReportTitle = "Daily Order Report",
            ReportType = "daily",
            PeriodDescription = $"{date:yyyy-MM-dd}",
            Columns = ["Order #", "Table", "Customer", "Mobile", "Status", "Subtotal (₹)", "Tax (₹)", "Total (₹)", "Ordered (IST)"],
            Rows = rows.Select(r => new List<string>
            {
                r.GetString("OrderNumber"),
                r.GetString("TableNumber"),
                r.GetString("CustomerName"),
                r.GetString("MobileNumber"),
                ((OrderStatus)r.GetByte("Status", 1)).ToString(),
                r.GetDecimal("SubtotalAmount").ToString("N2"),
                r.GetDecimal("TaxAmount").ToString("N2"),
                r.GetDecimal("GrandTotal").ToString("N2"),
                FormatIst(r.GetDateTime("OrderedAt"))
            }).ToList()
        };

        if (summaryRow is not null)
        {
            report.Summary["Total Orders"] = summaryRow.GetInt32("TotalOrders").ToString();
            report.Summary["Completed Orders"] = summaryRow.GetInt32("CompletedOrders").ToString();
            report.Summary["Cancelled Orders"] = summaryRow.GetInt32("CancelledOrders").ToString();
            report.Summary["Completed Revenue"] = CurrencyHelper.Format(summaryRow.GetDecimal("CompletedRevenue"));
            report.Summary["Pending Value"] = CurrencyHelper.Format(summaryRow.GetDecimal("PendingValue"));
            report.Summary["Cancelled Value"] = CurrencyHelper.Format(summaryRow.GetDecimal("CancelledValue"));
            report.Summary["Tax Collected"] = CurrencyHelper.Format(summaryRow.GetDecimal("TaxCollected"));
        }

        return ApiResponse<TabularReportDto>.Ok(report);
    }

    private async Task<ApiResponse<TabularReportDto>> BuildDateWiseReportAsync(int restaurantId, string spName, string title, string type, DateTime from, DateTime to, CancellationToken ct)
    {
        var set = await _db.ExecuteReaderAsync(spName,
        [
            DbParam.In("p_RestaurantId", restaurantId),
            DbParam.In("p_FromDate", from, DbType.Date),
            DbParam.In("p_ToDate", to, DbType.Date)
        ], ct).ConfigureAwait(false);

        var totalOrders = set.Rows.Sum(r => r.GetInt32("TotalOrders"));
        var completedOrders = set.Rows.Sum(r => r.GetInt32("CompletedOrders"));
        var cancelledOrders = set.Rows.Sum(r => r.GetInt32("CancelledOrders"));
        var completedRev = set.Rows.Sum(r => r.GetDecimal("CompletedRevenue"));
        var completedTax = set.Rows.Sum(r => r.GetDecimal("CompletedTax"));
        var cancelledAmt = set.Rows.Sum(r => r.GetDecimal("CancelledAmount"));

        return ApiResponse<TabularReportDto>.Ok(new TabularReportDto
        {
            ReportTitle = title,
            ReportType = type,
            PeriodDescription = $"{from:yyyy-MM-dd} to {to:yyyy-MM-dd}",
            Columns = ["Date", "Total Orders", "Completed", "Pending", "Cancelled", "Subtotal (₹)", "Tax (₹)", "Completed Rev (₹)", "Cancelled Amt (₹)"],
            Rows = set.Rows.Select(r => new List<string>
            {
                r.GetDateTime("ReportDate").ToString("yyyy-MM-dd"),
                r.GetInt32("TotalOrders").ToString(),
                r.GetInt32("CompletedOrders").ToString(),
                r.GetInt32("PendingOrders").ToString(),
                r.GetInt32("CancelledOrders").ToString(),
                r.GetDecimal("CompletedSubtotal").ToString("N2"),
                r.GetDecimal("CompletedTax").ToString("N2"),
                r.GetDecimal("CompletedRevenue").ToString("N2"),
                r.GetDecimal("CancelledAmount").ToString("N2")
            }).ToList(),
            Summary = new Dictionary<string, string>
            {
                ["Total Orders"] = totalOrders.ToString(),
                ["Completed Orders"] = completedOrders.ToString(),
                ["Cancelled Orders"] = cancelledOrders.ToString(),
                ["Completed Revenue"] = CurrencyHelper.Format(completedRev),
                ["Tax Collected"] = CurrencyHelper.Format(completedTax),
                ["Cancelled Amount"] = CurrencyHelper.Format(cancelledAmt)
            }
        });
    }

    private async Task<ApiResponse<TabularReportDto>> BuildMonthlyReportAsync(int restaurantId, int year, CancellationToken ct)
    {
        var set = await _db.ExecuteReaderAsync("sp_Order_GetMonthlyReport",
        [
            DbParam.In("p_RestaurantId", restaurantId),
            DbParam.In("p_Year", year)
        ], ct).ConfigureAwait(false);

        return ApiResponse<TabularReportDto>.Ok(new TabularReportDto
        {
            ReportTitle = "Monthly Revenue Report",
            ReportType = "monthly",
            PeriodDescription = $"Year {year}",
            Columns = ["Month", "Total Orders", "Completed", "Pending", "Cancelled", "Subtotal (₹)", "Tax (₹)", "Completed Rev (₹)", "Cancelled Amt (₹)"],
            Rows = set.Rows.Select(r => new List<string>
            {
                r.GetString("PeriodLabel"),
                r.GetInt32("TotalOrders").ToString(),
                r.GetInt32("CompletedOrders").ToString(),
                r.GetInt32("PendingOrders").ToString(),
                r.GetInt32("CancelledOrders").ToString(),
                r.GetDecimal("CompletedSubtotal").ToString("N2"),
                r.GetDecimal("CompletedTax").ToString("N2"),
                r.GetDecimal("CompletedRevenue").ToString("N2"),
                r.GetDecimal("CancelledAmount").ToString("N2")
            }).ToList(),
            Summary = new Dictionary<string, string>
            {
                ["Total Orders"] = set.Rows.Sum(r => r.GetInt32("TotalOrders")).ToString(),
                ["Completed Revenue"] = CurrencyHelper.Format(set.Rows.Sum(r => r.GetDecimal("CompletedRevenue"))),
                ["Tax Collected"] = CurrencyHelper.Format(set.Rows.Sum(r => r.GetDecimal("CompletedTax"))),
                ["Cancelled Amount"] = CurrencyHelper.Format(set.Rows.Sum(r => r.GetDecimal("CancelledAmount")))
            }
        });
    }

    private async Task<ApiResponse<TabularReportDto>> BuildYearlyReportAsync(int restaurantId, CancellationToken ct)
    {
        var set = await _db.ExecuteReaderAsync("sp_Order_GetYearlyReport",
        [
            DbParam.In("p_RestaurantId", restaurantId)
        ], ct).ConfigureAwait(false);

        return ApiResponse<TabularReportDto>.Ok(new TabularReportDto
        {
            ReportTitle = "Yearly Revenue Report",
            ReportType = "yearly",
            PeriodDescription = "All Years",
            Columns = ["Year", "Total Orders", "Completed", "Pending", "Cancelled", "Subtotal (₹)", "Tax (₹)", "Completed Rev (₹)", "Cancelled Amt (₹)"],
            Rows = set.Rows.Select(r => new List<string>
            {
                r.GetInt32("ReportYear").ToString(),
                r.GetInt32("TotalOrders").ToString(),
                r.GetInt32("CompletedOrders").ToString(),
                r.GetInt32("PendingOrders").ToString(),
                r.GetInt32("CancelledOrders").ToString(),
                r.GetDecimal("CompletedSubtotal").ToString("N2"),
                r.GetDecimal("CompletedTax").ToString("N2"),
                r.GetDecimal("CompletedRevenue").ToString("N2"),
                r.GetDecimal("CancelledAmount").ToString("N2")
            }).ToList(),
            Summary = new Dictionary<string, string>
            {
                ["Total Orders"] = set.Rows.Sum(r => r.GetInt32("TotalOrders")).ToString(),
                ["Completed Revenue"] = CurrencyHelper.Format(set.Rows.Sum(r => r.GetDecimal("CompletedRevenue"))),
                ["Cancelled Amount"] = CurrencyHelper.Format(set.Rows.Sum(r => r.GetDecimal("CancelledAmount")))
            }
        });
    }

    private async Task<ApiResponse<TabularReportDto>> BuildTableWiseReportAsync(int restaurantId, DateTime from, DateTime to, CancellationToken ct)
    {
        var set = await _db.ExecuteReaderAsync("sp_Order_GetTableWiseReport",
        [
            DbParam.In("p_RestaurantId", restaurantId),
            DbParam.In("p_FromDate", from, DbType.Date),
            DbParam.In("p_ToDate", to, DbType.Date)
        ], ct).ConfigureAwait(false);

        return ApiResponse<TabularReportDto>.Ok(new TabularReportDto
        {
            ReportTitle = "Table-Wise Order Report",
            ReportType = "table-wise",
            PeriodDescription = $"{from:yyyy-MM-dd} to {to:yyyy-MM-dd}",
            Columns = ["Table #", "Label", "Total Orders", "Completed", "Cancelled", "Completed Rev (₹)", "Pending Rev (₹)"],
            Rows = set.Rows.Select(r => new List<string>
            {
                r.GetString("TableNumber"),
                r.GetString("TableLabel"),
                r.GetInt32("TotalOrders").ToString(),
                r.GetInt32("CompletedOrders").ToString(),
                r.GetInt32("CancelledOrders").ToString(),
                r.GetDecimal("CompletedRevenue").ToString("N2"),
                r.GetDecimal("PendingRevenue").ToString("N2")
            }).ToList(),
            Summary = new Dictionary<string, string>
            {
                ["Tables"] = set.Rows.Count.ToString(),
                ["Total Orders"] = set.Rows.Sum(r => r.GetInt32("TotalOrders")).ToString(),
                ["Completed Revenue"] = CurrencyHelper.Format(set.Rows.Sum(r => r.GetDecimal("CompletedRevenue"))),
                ["Pending Revenue"] = CurrencyHelper.Format(set.Rows.Sum(r => r.GetDecimal("PendingRevenue")))
            }
        });
    }

    private async Task<ApiResponse<TabularReportDto>> BuildFoodItemWiseReportAsync(int restaurantId, DateTime from, DateTime to, CancellationToken ct)
    {
        var set = await _db.ExecuteReaderAsync("sp_Order_GetFoodItemWiseReport",
        [
            DbParam.In("p_RestaurantId", restaurantId),
            DbParam.In("p_FromDate", from, DbType.Date),
            DbParam.In("p_ToDate", to, DbType.Date)
        ], ct).ConfigureAwait(false);

        return ApiResponse<TabularReportDto>.Ok(new TabularReportDto
        {
            ReportTitle = "Food Item-Wise Sales Report",
            ReportType = "food-item-wise",
            PeriodDescription = $"{from:yyyy-MM-dd} to {to:yyyy-MM-dd}",
            Columns = ["Item Name", "Category", "Type", "Qty Sold", "Completed Sales (₹)", "Pending Sales (₹)", "Cancelled Qty"],
            Rows = set.Rows.Select(r => new List<string>
            {
                r.GetString("ItemName"),
                r.GetString("CategoryName"),
                ((FoodType)r.GetByte("FoodType", 1)).ToString(),
                r.GetInt32("QuantitySold").ToString(),
                r.GetDecimal("CompletedSales").ToString("N2"),
                r.GetDecimal("PendingSales").ToString("N2"),
                r.GetInt32("CancelledQuantity").ToString()
            }).ToList(),
            Summary = new Dictionary<string, string>
            {
                ["Total Qty Sold"] = set.Rows.Sum(r => r.GetInt32("QuantitySold")).ToString(),
                ["Completed Sales"] = CurrencyHelper.Format(set.Rows.Sum(r => r.GetDecimal("CompletedSales"))),
                ["Pending Sales"] = CurrencyHelper.Format(set.Rows.Sum(r => r.GetDecimal("PendingSales")))
            }
        });
    }

    private async Task<ApiResponse<TabularReportDto>> BuildCategoryWiseReportAsync(int restaurantId, DateTime from, DateTime to, CancellationToken ct)
    {
        var set = await _db.ExecuteReaderAsync("sp_Order_GetCategoryWiseReport",
        [
            DbParam.In("p_RestaurantId", restaurantId),
            DbParam.In("p_FromDate", from, DbType.Date),
            DbParam.In("p_ToDate", to, DbType.Date)
        ], ct).ConfigureAwait(false);

        return ApiResponse<TabularReportDto>.Ok(new TabularReportDto
        {
            ReportTitle = "Category-Wise Sales Report",
            ReportType = "category-wise",
            PeriodDescription = $"{from:yyyy-MM-dd} to {to:yyyy-MM-dd}",
            Columns = ["Category", "Orders", "Total Qty", "Completed Sales (₹)", "Pending Sales (₹)"],
            Rows = set.Rows.Select(r => new List<string>
            {
                r.GetString("CategoryName"),
                r.GetInt32("OrderCount").ToString(),
                r.GetInt32("TotalQuantity").ToString(),
                r.GetDecimal("CompletedSales").ToString("N2"),
                r.GetDecimal("PendingSales").ToString("N2")
            }).ToList(),
            Summary = new Dictionary<string, string>
            {
                ["Completed Sales"] = CurrencyHelper.Format(set.Rows.Sum(r => r.GetDecimal("CompletedSales"))),
                ["Pending Sales"] = CurrencyHelper.Format(set.Rows.Sum(r => r.GetDecimal("PendingSales")))
            }
        });
    }

    private async Task<ApiResponse<TabularReportDto>> BuildCancelledReportAsync(int restaurantId, DateTime from, DateTime to, CancellationToken ct)
    {
        var set = await _db.ExecuteReaderAsync("sp_Order_GetCancelledReport",
        [
            DbParam.In("p_RestaurantId", restaurantId),
            DbParam.In("p_FromDate", from, DbType.Date),
            DbParam.In("p_ToDate", to, DbType.Date)
        ], ct).ConfigureAwait(false);

        return ApiResponse<TabularReportDto>.Ok(new TabularReportDto
        {
            ReportTitle = "Cancelled Orders Report",
            ReportType = "cancelled",
            PeriodDescription = $"{from:yyyy-MM-dd} to {to:yyyy-MM-dd}",
            Columns = ["Order #", "Table", "Customer", "Mobile", "Amount (₹)", "Reason", "Ordered (IST)", "Cancelled (IST)"],
            Rows = set.Rows.Select(r => new List<string>
            {
                r.GetString("OrderNumber"),
                r.GetString("TableNumber"),
                r.GetString("CustomerName"),
                r.GetString("MobileNumber"),
                r.GetDecimal("CancelledAmount").ToString("N2"),
                r.GetNullableString("CancelReason") ?? "-",
                FormatIst(r.GetDateTime("OrderedAt")),
                r.GetNullableDateTime("CancelledAt") is DateTime cAt ? FormatIst(cAt) : "-"
            }).ToList(),
            Summary = new Dictionary<string, string>
            {
                ["Cancelled Orders"] = set.Rows.Count.ToString(),
                ["Total Cancelled Value"] = CurrencyHelper.Format(set.Rows.Sum(r => r.GetDecimal("CancelledAmount")))
            }
        });
    }

    private async Task<ApiResponse<TabularReportDto>> BuildCustomerWiseReportAsync(int restaurantId, DateTime from, DateTime to, CancellationToken ct)
    {
        var set = await _db.ExecuteReaderAsync("sp_Order_GetCustomerWiseReport",
        [
            DbParam.In("p_RestaurantId", restaurantId),
            DbParam.In("p_FromDate", from, DbType.Date),
            DbParam.In("p_ToDate", to, DbType.Date)
        ], ct).ConfigureAwait(false);

        return ApiResponse<TabularReportDto>.Ok(new TabularReportDto
        {
            ReportTitle = "Customer-Wise Order Report",
            ReportType = "customer-wise",
            PeriodDescription = $"{from:yyyy-MM-dd} to {to:yyyy-MM-dd}",
            Columns = ["Customer", "Mobile", "Email", "Total Orders", "Completed", "Cancelled", "Completed Spend (₹)", "Last Order (IST)"],
            Rows = set.Rows.Select(r => new List<string>
            {
                r.GetString("CustomerName"),
                r.GetString("MobileNumber"),
                r.GetNullableString("Email") ?? "-",
                r.GetInt32("TotalOrders").ToString(),
                r.GetInt32("CompletedOrders").ToString(),
                r.GetInt32("CancelledOrders").ToString(),
                r.GetDecimal("TotalSpentCompleted").ToString("N2"),
                FormatIst(r.GetDateTime("LastOrderAt"))
            }).ToList(),
            Summary = new Dictionary<string, string>
            {
                ["Unique Customers"] = set.Rows.Count.ToString(),
                ["Total Orders"] = set.Rows.Sum(r => r.GetInt32("TotalOrders")).ToString(),
                ["Total Completed Spend"] = CurrencyHelper.Format(set.Rows.Sum(r => r.GetDecimal("TotalSpentCompleted")))
            }
        });
    }

    private static string FormatIst(DateTime utc)
    {
        var dt = utc.Kind == DateTimeKind.Utc ? utc : DateTime.SpecifyKind(utc, DateTimeKind.Utc);
        try
        {
            var tz = TimeZoneInfo.FindSystemTimeZoneById(
                OperatingSystem.IsWindows() ? "India Standard Time" : "Asia/Kolkata");
            return TimeZoneInfo.ConvertTimeFromUtc(dt, tz).ToString("dd MMM yyyy, hh:mm tt");
        }
        catch
        {
            return dt.AddHours(5).AddMinutes(30).ToString("dd MMM yyyy, hh:mm tt");
        }
    }
}

