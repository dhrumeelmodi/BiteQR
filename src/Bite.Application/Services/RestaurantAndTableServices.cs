using System.Data;
using Microsoft.Extensions.Logging;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Enums;
using Bite.Shared.Constants;
using Bite.Shared.Responses;
using Bite.Shared.Utilities;

namespace Bite.Application.Services;

public sealed class AuditLogService : IAuditLogService
{
    private readonly IDatabaseExecutor _db;
    private readonly ILogger<AuditLogService> _logger;

    public AuditLogService(IDatabaseExecutor db, ILogger<AuditLogService> logger)
    {
        _db = db;
        _logger = logger;
    }

    public async Task LogAsync(
        int? restaurantId,
        int? adminUserId,
        string actorType,
        string action,
        string entityType,
        string? entityId,
        string? correlationId,
        string? ipAddress,
        string? detailsJson = null,
        CancellationToken cancellationToken = default)
    {
        try
        {
            await _db.ExecuteNonQueryAsync("sp_AuditLog_Insert",
            [
                DbParam.In("p_RestaurantId", restaurantId),
                DbParam.In("p_AdminUserId", adminUserId),
                DbParam.In("p_ActorType", actorType),
                DbParam.In("p_Action", action),
                DbParam.In("p_EntityType", entityType),
                DbParam.In("p_EntityId", entityId),
                DbParam.In("p_CorrelationId", correlationId),
                DbParam.In("p_IpAddress", ipAddress),
                DbParam.In("p_DetailsJson", detailsJson)
            ], CancellationToken.None).ConfigureAwait(false);
        }
        catch (Exception ex)
        {
            // Never fail a user workflow solely because audit persistence hit a transient issue
            _logger.LogWarning(ex, "Audit log insert failed for action {Action}.", action);
        }
    }

    public async Task<ApiResponse<PagedResult<AuditLogDto>>> GetPagedAsync(AuditLogFilterRequestDto request, CancellationToken cancellationToken = default)
    {
        var sets = await _db.ExecuteMultipleResultSetsAsync("sp_AuditLog_GetPaged",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_AdminUserId", request.AdminUserId),
            DbParam.In("p_ActorType", string.IsNullOrWhiteSpace(request.ActorType) ? null : request.ActorType.Trim()),
            DbParam.In("p_SearchTerm", string.IsNullOrWhiteSpace(request.SearchTerm) ? null : request.SearchTerm.Trim()),
            DbParam.In("p_FromDate", request.FromDate?.Date, DbType.Date),
            DbParam.In("p_ToDate", request.ToDate?.Date, DbType.Date),
            DbParam.In("p_PageNumber", request.PageNumber),
            DbParam.In("p_PageSize", request.PageSize)
        ], cancellationToken).ConfigureAwait(false);

        var total = sets.Count > 0 && sets[0].FirstOrDefault is not null
            ? sets[0].FirstOrDefault!.GetInt32("TotalCount")
            : 0;

        var rows = sets.Count > 1
            ? sets[1].Rows.Select(r => new AuditLogDto
            {
                AuditLogId = r.GetInt64("AuditLogId"),
                RestaurantId = r.GetNullableInt32("RestaurantId"),
                AdminUserId = r.GetNullableInt32("AdminUserId"),
                ActorName = r.GetString("ActorName", "System"),
                ActorUsername = r.GetString("ActorUsername", "-"),
                ActorType = r.GetString("ActorType"),
                Action = r.GetString("Action"),
                EntityType = r.GetString("EntityType"),
                EntityId = r.GetNullableString("EntityId"),
                CorrelationId = r.GetNullableString("CorrelationId"),
                IpAddress = r.GetNullableString("IpAddress"),
                DetailsJson = r.GetNullableString("DetailsJson"),
                CreatedAt = r.GetDateTime("CreatedAt"),
                CustomerName = r.GetNullableString("CustomerName"),
                CustomerMobile = r.GetNullableString("CustomerMobile"),
                CustomerEmail = r.GetNullableString("CustomerEmail"),
                TableNumber = r.GetNullableString("TableNumber"),
                OrderGrandTotal = r.TryGetValue("OrderGrandTotal", out var gt) && gt is not null && gt is not DBNull
                    ? Convert.ToDecimal(gt, System.Globalization.CultureInfo.InvariantCulture)
                    : null
            }).ToList()
            : [];

        return ApiResponse<PagedResult<AuditLogDto>>.Ok(new PagedResult<AuditLogDto>
        {
            Items = rows,
            TotalCount = total,
            PageNumber = request.PageNumber,
            PageSize = request.PageSize
        });
    }
}

public sealed class ErrorLogService : IErrorLogService
{
    private readonly IDatabaseExecutor _db;
    private readonly ILogger<ErrorLogService> _logger;

    public ErrorLogService(IDatabaseExecutor db, ILogger<ErrorLogService> logger)
    {
        _db = db;
        _logger = logger;
    }

    public async Task<long?> LogAsync(ErrorLogCreateDto entry, CancellationToken cancellationToken = default)
    {
        try
        {
            var safeJson = IsValidJsonOrNull(entry.AdditionalDataJson);
            var result = await _db.ExecuteNonQueryAsync("sp_ErrorLog_Insert",
            [
                DbParam.In("p_CorrelationId", Truncate(entry.CorrelationId, 64)),
                DbParam.In("p_SourceApp", Truncate(string.IsNullOrWhiteSpace(entry.SourceApp) ? "Bite.API" : entry.SourceApp, 30)),
                DbParam.In("p_Environment", Truncate(entry.Environment, 30)),
                DbParam.In("p_Severity", Truncate(string.IsNullOrWhiteSpace(entry.Severity) ? "Error" : entry.Severity, 20)),
                DbParam.In("p_ErrorCode", Truncate(entry.ErrorCode, 50)),
                DbParam.In("p_RestaurantId", entry.RestaurantId),
                DbParam.In("p_AdminUserId", entry.AdminUserId),
                DbParam.In("p_Username", Truncate(entry.Username, 100)),
                DbParam.In("p_HttpMethod", Truncate(entry.HttpMethod, 10)),
                DbParam.In("p_RequestPath", Truncate(entry.RequestPath, 500)),
                DbParam.In("p_QueryString", Truncate(entry.QueryString, 500)),
                DbParam.In("p_StatusCode", entry.StatusCode),
                DbParam.In("p_ControllerName", Truncate(entry.ControllerName, 100)),
                DbParam.In("p_ActionName", Truncate(entry.ActionName, 100)),
                DbParam.In("p_ExceptionType", Truncate(string.IsNullOrWhiteSpace(entry.ExceptionType) ? "System.Exception" : entry.ExceptionType, 250)),
                DbParam.In("p_Message", Truncate(string.IsNullOrWhiteSpace(entry.Message) ? "Unhandled error" : entry.Message, 2000)),
                DbParam.In("p_InnerExceptionType", Truncate(entry.InnerExceptionType, 250)),
                DbParam.In("p_InnerExceptionMessage", Truncate(entry.InnerExceptionMessage, 2000)),
                DbParam.In("p_StackTrace", Truncate(entry.StackTrace, 64000)),
                DbParam.In("p_RequestBody", Truncate(entry.RequestBody, 8000)),
                DbParam.In("p_HeadersJson", Truncate(entry.HeadersJson, 8000)),
                DbParam.In("p_IpAddress", Truncate(entry.IpAddress, 64)),
                DbParam.In("p_UserAgent", Truncate(entry.UserAgent, 500)),
                DbParam.In("p_MachineName", Truncate(entry.MachineName, 100)),
                DbParam.In("p_AdditionalDataJson", safeJson),
                DbParam.Out("p_NewErrorLogId", DbType.Int64)
            ], CancellationToken.None).ConfigureAwait(false);

            return result.GetOutput<long>("p_NewErrorLogId");
        }
        catch (Exception ex)
        {
            // Never throw from error persistence or cause recursive exception loops
            _logger.LogWarning(ex, "Failed to persist error log into ErrorLogs table. CorrelationId={CorrelationId}", entry.CorrelationId);
            return null;
        }
    }

    public async Task<ApiResponse<PagedResult<ErrorLogDto>>> GetPagedAsync(ErrorLogFilterRequestDto request, CancellationToken cancellationToken = default)
    {
        var sets = await _db.ExecuteMultipleResultSetsAsync("sp_ErrorLog_GetPaged",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_SourceApp", string.IsNullOrWhiteSpace(request.SourceApp) ? null : request.SourceApp.Trim()),
            DbParam.In("p_Severity", string.IsNullOrWhiteSpace(request.Severity) ? null : request.Severity.Trim()),
            DbParam.In("p_SearchTerm", string.IsNullOrWhiteSpace(request.SearchTerm) ? null : request.SearchTerm.Trim()),
            DbParam.In("p_FromDate", request.FromDate?.Date, DbType.Date),
            DbParam.In("p_ToDate", request.ToDate?.Date, DbType.Date),
            DbParam.In("p_PageNumber", request.PageNumber),
            DbParam.In("p_PageSize", request.PageSize)
        ], cancellationToken).ConfigureAwait(false);

        var total = sets.Count > 0 && sets[0].FirstOrDefault is not null
            ? sets[0].FirstOrDefault!.GetInt32("TotalCount")
            : 0;

        var rows = sets.Count > 1
            ? sets[1].Rows.Select(r => MapErrorLog(r, includeDetails: false)).ToList()
            : [];

        return ApiResponse<PagedResult<ErrorLogDto>>.Ok(new PagedResult<ErrorLogDto>
        {
            Items = rows,
            TotalCount = total,
            PageNumber = request.PageNumber,
            PageSize = request.PageSize
        });
    }

    public async Task<ApiResponse<ErrorLogDto>> GetByIdAsync(long errorLogId, CancellationToken cancellationToken = default)
    {
        var set = await _db.ExecuteReaderAsync("sp_ErrorLog_GetById",
        [
            DbParam.In("p_ErrorLogId", errorLogId)
        ], cancellationToken).ConfigureAwait(false);

        var row = set.FirstOrDefault;
        if (row is null)
        {
            return ApiResponse<ErrorLogDto>.Fail("Error log entry not found.", ErrorCodes.NotFound);
        }

        return ApiResponse<ErrorLogDto>.Ok(MapErrorLog(row, includeDetails: true));
    }

    private static ErrorLogDto MapErrorLog(Dictionary<string, object?> r, bool includeDetails) => new()
    {
        ErrorLogId = r.GetInt64("ErrorLogId"),
        CorrelationId = r.GetNullableString("CorrelationId"),
        SourceApp = r.GetString("SourceApp"),
        Environment = r.GetNullableString("Environment"),
        Severity = r.GetString("Severity", "Error"),
        ErrorCode = r.GetNullableString("ErrorCode"),
        RestaurantId = r.GetNullableInt32("RestaurantId"),
        AdminUserId = r.GetNullableInt32("AdminUserId"),
        Username = r.GetNullableString("Username"),
        HttpMethod = r.GetNullableString("HttpMethod"),
        RequestPath = r.GetNullableString("RequestPath"),
        QueryString = r.GetNullableString("QueryString"),
        StatusCode = r.GetNullableInt32("StatusCode"),
        ControllerName = r.GetNullableString("ControllerName"),
        ActionName = r.GetNullableString("ActionName"),
        ExceptionType = r.GetString("ExceptionType"),
        Message = r.GetString("Message"),
        InnerExceptionType = r.GetNullableString("InnerExceptionType"),
        InnerExceptionMessage = r.GetNullableString("InnerExceptionMessage"),
        StackTrace = includeDetails ? r.GetNullableString("StackTrace") : null,
        RequestBody = includeDetails ? r.GetNullableString("RequestBody") : null,
        HeadersJson = includeDetails ? r.GetNullableString("HeadersJson") : null,
        IpAddress = r.GetNullableString("IpAddress"),
        UserAgent = r.GetNullableString("UserAgent"),
        MachineName = r.GetNullableString("MachineName"),
        AdditionalDataJson = includeDetails ? r.GetNullableString("AdditionalDataJson") : null,
        CreatedAt = r.GetDateTime("CreatedAt")
    };

    private static string? Truncate(string? value, int maxLength)
    {
        if (string.IsNullOrEmpty(value)) return value;
        return value.Length <= maxLength ? value : value[..maxLength];
    }

    private static string? IsValidJsonOrNull(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return null;
        try
        {
            using var _ = System.Text.Json.JsonDocument.Parse(raw);
            return raw;
        }
        catch (System.Text.Json.JsonException)
        {
            return null;
        }
    }
}

public sealed class RestaurantService : IRestaurantService
{
    private readonly IDatabaseExecutor _db;
    private readonly IAuditLogService _audit;

    public RestaurantService(IDatabaseExecutor db, IAuditLogService audit)
    {
        _db = db;
        _audit = audit;
    }

    public async Task<ApiResponse<RestaurantInfoDto>> GetByIdAsync(int restaurantId, CancellationToken cancellationToken = default)
    {
        var result = await _db.ExecuteReaderAsync("sp_Restaurant_GetById",
        [
            DbParam.In("p_RestaurantId", restaurantId)
        ], cancellationToken).ConfigureAwait(false);

        var row = result.FirstOrDefault;
        if (row is null)
        {
            return ApiResponse<RestaurantInfoDto>.Fail("Restaurant not found.", ErrorCodes.NotFound);
        }

        return ApiResponse<RestaurantInfoDto>.Ok(MapRestaurant(row));
    }

    public async Task<ApiResponse<RestaurantInfoDto>> UpdateBrandingAsync(
        UpdateRestaurantBrandingRequestDto request,
        string? correlationId,
        CancellationToken cancellationToken = default)
    {
        var errors = new List<string>();
        var restaurantName = string.IsNullOrWhiteSpace(request.Name) ? string.Empty : request.Name.Trim();
        if (request.TaxRatePercent < 0 || request.TaxRatePercent > 50)
            errors.Add("Tax rate must be between 0% and 50%.");
        if (!string.IsNullOrWhiteSpace(request.Email) && !ValidationPatterns.EmailRegex().IsMatch(request.Email.Trim()))
            errors.Add("Please enter a valid contact email.");
        string? googleReviewUrl = string.IsNullOrWhiteSpace(request.GoogleReviewUrl) ? null : request.GoogleReviewUrl.Trim();
        if (googleReviewUrl is not null)
        {
            if (googleReviewUrl.Length > 500)
                errors.Add("Google Review link must be 500 characters or fewer.");
            else if (!Uri.TryCreate(googleReviewUrl, UriKind.Absolute, out var reviewUri) || reviewUri.Scheme != Uri.UriSchemeHttps)
                errors.Add("Google Review link must be a valid https:// URL (for example, https://g.page/r/... or https://maps.app.goo.gl/...).");
        }
        var currencySymbol = string.IsNullOrWhiteSpace(request.CurrencySymbol) ? "₹" : request.CurrencySymbol.Trim();
        var currencyCode = string.IsNullOrWhiteSpace(request.CurrencyCode) ? "INR" : request.CurrencyCode.Trim().ToUpperInvariant();
        if (errors.Count > 0)
            return ApiResponse<RestaurantInfoDto>.Fail("Validation failed.", ErrorCodes.ValidationFailed, errors, correlationId);

        await _db.ExecuteNonQueryAsync("sp_Restaurant_UpdateBranding",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_Name", restaurantName),
            DbParam.In("p_Tagline", request.Tagline?.Trim()),
            DbParam.In("p_LogoPath", request.LogoPath?.Trim()),
            DbParam.In("p_Address", request.Address?.Trim()),
            DbParam.In("p_City", request.City?.Trim()),
            DbParam.In("p_State", request.State?.Trim()),
            DbParam.In("p_PostalCode", request.PostalCode?.Trim()),
            DbParam.In("p_Phone", request.Phone?.Trim()),
            DbParam.In("p_Email", request.Email?.Trim()),
            DbParam.In("p_GstNumber", request.GstNumber?.Trim()),
            DbParam.In("p_TaxRatePercent", CurrencyHelper.RoundMoney(request.TaxRatePercent), DbType.Decimal),
            DbParam.In("p_CurrencySymbol", currencySymbol),
            DbParam.In("p_CurrencyCode", currencyCode),
            DbParam.In("p_DietaryMode", (byte)request.DietaryMode),
            DbParam.In("p_ShowPrepTime", request.ShowPrepTime ? 1 : 0),
            DbParam.In("p_EnableCustomerReceiptPrint", request.EnableCustomerReceiptPrint ? 1 : 0),
            DbParam.In("p_GoogleReviewUrl", googleReviewUrl)
        ], cancellationToken).ConfigureAwait(false);

        var details = System.Text.Json.JsonSerializer.Serialize(new
        {
            name = string.IsNullOrWhiteSpace(restaurantName) ? "(unchanged)" : restaurantName,
            taxRatePercent = CurrencyHelper.RoundMoney(request.TaxRatePercent),
            currencyCode,
            dietaryMode = request.DietaryMode.ToString(),
            showPrepTime = request.ShowPrepTime,
            enableCustomerReceiptPrint = request.EnableCustomerReceiptPrint,
            hasGoogleReviewUrl = googleReviewUrl is not null,
            logoChanged = !string.IsNullOrWhiteSpace(request.LogoPath)
        });
        await _audit.LogAsync(request.RestaurantId, request.UpdatedByAdminUserId, "Admin", "RESTAURANT_BRANDING_UPDATED",
            "Restaurant", request.RestaurantId.ToString(), correlationId, null, details, cancellationToken);

        var updated = await GetByIdAsync(request.RestaurantId, cancellationToken).ConfigureAwait(false);
        updated.Message = "Restaurant profile & branding updated across the system.";
        return updated;
    }

    internal static RestaurantInfoDto MapRestaurant(Dictionary<string, object?> row) => new()
    {
        RestaurantId = row.GetInt32("RestaurantId"),
        Name = row.GetString("Name"),
        Tagline = row.GetNullableString("Tagline"),
        LogoPath = row.GetNullableString("LogoPath"),
        Address = row.GetNullableString("Address"),
        City = row.GetNullableString("City"),
        State = row.GetNullableString("State"),
        PostalCode = row.GetNullableString("PostalCode"),
        Phone = row.GetNullableString("Phone"),
        Email = row.GetNullableString("Email"),
        GstNumber = row.GetNullableString("GstNumber"),
        TaxRatePercent = row.GetDecimal("TaxRatePercent", 5.00m),
        CurrencySymbol = row.GetString("CurrencySymbol", "₹"),
        CurrencyCode = row.GetString("CurrencyCode", "INR"),
        DietaryMode = (RestaurantDietaryMode)row.GetByte("DietaryMode", (byte)RestaurantDietaryMode.All),
        ShowPrepTime = row.GetBoolean("ShowPrepTime", true),
        EnableCustomerReceiptPrint = row.GetBoolean("EnableCustomerReceiptPrint", true),
        GoogleReviewUrl = row.GetNullableString("GoogleReviewUrl")
    };
}

public sealed class TableService : ITableService
{
    private readonly IDatabaseExecutor _db;
    private readonly IQrTokenService _qrTokenService;
    private readonly IAuditLogService _audit;

    public TableService(IDatabaseExecutor db, IQrTokenService qrTokenService, IAuditLogService audit)
    {
        _db = db;
        _qrTokenService = qrTokenService;
        _audit = audit;
    }

    public async Task<ApiResponse<List<TableDto>>> GetAllAsync(TableFilterRequestDto request, CancellationToken cancellationToken = default)
    {
        var set = await _db.ExecuteReaderAsync("sp_Table_GetAll",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_IncludeInactive", request.IncludeInactive ? 1 : 0)
        ], cancellationToken).ConfigureAwait(false);

        var list = set.Rows.Select(MapTable).ToList();
        return ApiResponse<List<TableDto>>.Ok(list);
    }

    public async Task<ApiResponse<TableDto>> GetByIdAsync(TableByIdRequestDto request, CancellationToken cancellationToken = default)
    {
        var set = await _db.ExecuteReaderAsync("sp_Table_GetById",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_TableId", request.TableId)
        ], cancellationToken).ConfigureAwait(false);

        var row = set.FirstOrDefault;
        if (row is null)
        {
            return ApiResponse<TableDto>.Fail("Table not found.", ErrorCodes.NotFound);
        }

        return ApiResponse<TableDto>.Ok(MapTable(row));
    }

    public async Task<ApiResponse<TableDto>> CreateAsync(TableCreateRequestDto request, CancellationToken cancellationToken = default)
    {
        var errors = ValidateTable(request.TableNumber, request.TableLabel, request.Capacity);
        if (errors.Count > 0)
        {
            return ApiResponse<TableDto>.Fail("Please fix the validation errors.", ErrorCodes.ValidationFailed, errors);
        }

        var normalizedNumber = request.TableNumber.Trim().ToUpperInvariant();
        var existing = await GetAllAsync(new TableFilterRequestDto
        {
            RestaurantId = request.RestaurantId,
            IncludeInactive = true
        }, cancellationToken).ConfigureAwait(false);

        if (existing.Success && existing.Data is not null &&
            existing.Data.Any(t => string.Equals(t.TableNumber.Trim(), normalizedNumber, StringComparison.OrdinalIgnoreCase)))
        {
            return ApiResponse<TableDto>.Fail($"Table '{normalizedNumber}' already exists. Please use a different table number.", ErrorCodes.Conflict);
        }

        var result = await _db.ExecuteNonQueryAsync("sp_Table_Create",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_TableNumber", normalizedNumber),
            DbParam.In("p_TableLabel", request.TableLabel.Trim()),
            DbParam.In("p_Capacity", request.Capacity),
            DbParam.In("p_FloorZone", string.IsNullOrWhiteSpace(request.FloorZone) ? null : request.FloorZone.Trim()),
            DbParam.Out("p_NewTableId", DbType.Int32)
        ], cancellationToken).ConfigureAwait(false);

        var newTableId = result.GetOutput<int>("p_NewTableId");

        // Automatically generate an initial signed QR token for the newly created table
        var qrResult = await GenerateOrRegenerateQrAsync(new TableGenerateQrRequestDto
        {
            RestaurantId = request.RestaurantId,
            TableId = newTableId,
            AdminUserId = request.AdminUserId
        }, cancellationToken).ConfigureAwait(false);

        await _audit.LogAsync(request.RestaurantId, request.AdminUserId, "Admin", "TABLE_CREATED", "RestaurantTable", newTableId.ToString(), null, null, null, cancellationToken);
        return qrResult;
    }

    public async Task<ApiResponse<TableDto>> UpdateAsync(TableUpdateRequestDto request, CancellationToken cancellationToken = default)
    {
        var errors = ValidateTable(request.TableNumber, request.TableLabel, request.Capacity);
        if (errors.Count > 0)
        {
            return ApiResponse<TableDto>.Fail("Please fix the validation errors.", ErrorCodes.ValidationFailed, errors);
        }

        var normalizedNumber = request.TableNumber.Trim().ToUpperInvariant();
        var existing = await GetAllAsync(new TableFilterRequestDto
        {
            RestaurantId = request.RestaurantId,
            IncludeInactive = true
        }, cancellationToken).ConfigureAwait(false);

        if (existing.Success && existing.Data is not null &&
            existing.Data.Any(t => t.TableId != request.TableId &&
                                   string.Equals(t.TableNumber.Trim(), normalizedNumber, StringComparison.OrdinalIgnoreCase)))
        {
            return ApiResponse<TableDto>.Fail($"Table '{normalizedNumber}' already exists. Please use a different table number.", ErrorCodes.Conflict);
        }

        await _db.ExecuteNonQueryAsync("sp_Table_Update",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_TableId", request.TableId),
            DbParam.In("p_TableNumber", normalizedNumber),
            DbParam.In("p_TableLabel", request.TableLabel.Trim()),
            DbParam.In("p_Capacity", request.Capacity),
            DbParam.In("p_FloorZone", string.IsNullOrWhiteSpace(request.FloorZone) ? null : request.FloorZone.Trim()),
            DbParam.In("p_IsActive", request.IsActive ? 1 : 0)
        ], cancellationToken).ConfigureAwait(false);

        await _audit.LogAsync(request.RestaurantId, request.AdminUserId, "Admin", "TABLE_UPDATED",
            "RestaurantTable", request.TableId.ToString(), null, null, null, cancellationToken);

        return await GetByIdAsync(new TableByIdRequestDto { RestaurantId = request.RestaurantId, TableId = request.TableId }, cancellationToken).ConfigureAwait(false);
    }

    public async Task<ApiResponse> SetActiveAsync(TableSetActiveRequestDto request, CancellationToken cancellationToken = default)
    {
        await _db.ExecuteNonQueryAsync("sp_Table_SetActive",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_TableId", request.TableId),
            DbParam.In("p_IsActive", request.IsActive ? 1 : 0)
        ], cancellationToken).ConfigureAwait(false);

        await _audit.LogAsync(request.RestaurantId, request.AdminUserId, "Admin",
            request.IsActive ? "TABLE_ACTIVATED" : "TABLE_DEACTIVATED",
            "RestaurantTable", request.TableId.ToString(), null, null, null, cancellationToken);

        return ApiResponse.OkMessage(request.IsActive ? "Table activated." : "Table deactivated.");
    }

    public async Task<ApiResponse> DeleteAsync(TableByIdRequestDto request, int? adminUserId, CancellationToken cancellationToken = default)
    {
        var current = await GetByIdAsync(request, cancellationToken).ConfigureAwait(false);
        if (!current.Success || current.Data is null)
        {
            return ApiResponse.Fail("Table not found.", ErrorCodes.NotFound);
        }

        if (current.Data.ActiveOrderCount > 0)
        {
            return ApiResponse.Fail(
                $"Cannot delete Table {current.Data.TableNumber} while it has {current.Data.ActiveOrderCount} active order(s). Please complete or cancel them first.",
                ErrorCodes.Conflict);
        }

        await _db.ExecuteNonQueryAsync("sp_Table_SoftDelete",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_TableId", request.TableId)
        ], cancellationToken).ConfigureAwait(false);

        await _audit.LogAsync(request.RestaurantId, adminUserId, "Admin",
            "TABLE_DELETED", "RestaurantTable", request.TableId.ToString(), null, null,
            System.Text.Json.JsonSerializer.Serialize(new { tableNumber = current.Data.TableNumber }),
            cancellationToken);

        return ApiResponse.OkMessage($"Table {current.Data.TableNumber} deleted and its QR code revoked.");
    }

    public async Task<ApiResponse<TableDto>> GenerateOrRegenerateQrAsync(TableGenerateQrRequestDto request, CancellationToken cancellationToken = default)
    {
        var current = await GetByIdAsync(new TableByIdRequestDto { RestaurantId = request.RestaurantId, TableId = request.TableId }, cancellationToken).ConfigureAwait(false);
        if (!current.Success || current.Data is null)
        {
            return current;
        }

        var nextVersion = (current.Data.ActiveQrVersion ?? 0) + 1;
        var (plainToken, tokenHash, nonce, encryptedToken) = _qrTokenService.CreateSignedToken(request.RestaurantId, request.TableId, nextVersion);

        await _db.ExecuteTransactionAsync(async tx =>
        {
            await tx.ExecuteNonQueryAsync("sp_TableQr_SaveAndRotate",
            [
                DbParam.In("p_RestaurantId", request.RestaurantId),
                DbParam.In("p_TableId", request.TableId),
                DbParam.In("p_TokenHash", tokenHash),
                DbParam.In("p_TokenNonce", nonce),
                DbParam.In("p_SignedTokenEncrypted", encryptedToken),
                DbParam.In("p_IssuedByAdminUserId", request.AdminUserId),
                DbParam.Out("p_NewVersion", DbType.Int32)
            ], cancellationToken).ConfigureAwait(false);
            return true;
        }, IsolationLevel.ReadCommitted, cancellationToken).ConfigureAwait(false);

        await _audit.LogAsync(request.RestaurantId, request.AdminUserId, "Admin", "QR_REGENERATED", "TableQrCode", request.TableId.ToString(), null, null, null, cancellationToken);

        var updated = await GetByIdAsync(new TableByIdRequestDto { RestaurantId = request.RestaurantId, TableId = request.TableId }, cancellationToken).ConfigureAwait(false);
        if (updated.Data is not null)
        {
            updated.Data.QrToken = plainToken;
            updated.Message = nextVersion == 1 ? "QR code generated successfully." : $"QR code regenerated (v{nextVersion}). Previous code revoked.";
        }
        return updated;
    }

    public async Task<ApiResponse<TableQrValidatedDto>> ValidateQrTokenAsync(ValidateQrRequestDto request, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.QrToken) ||
            !_qrTokenService.TryVerifyTokenFormat(request.QrToken.Trim(), out var restaurantId, out var tableId, out var version, out var nonce))
        {
            return ApiResponse<TableQrValidatedDto>.Fail("Invalid or tampered QR code. Please scan the official QR code on your table.", ErrorCodes.InvalidQrToken);
        }

        var tokenHash = _qrTokenService.HashToken(request.QrToken.Trim());
        var set = await _db.ExecuteReaderAsync("sp_Table_GetByQrTokenHash",
        [
            DbParam.In("p_TokenHash", tokenHash)
        ], cancellationToken).ConfigureAwait(false);

        var row = set.FirstOrDefault;
        if (row is null
            || row.GetInt32("RestaurantId") != restaurantId
            || row.GetInt32("TableId") != tableId
            || row.GetInt32("Version") != version
            || !string.Equals(row.GetString("TokenNonce"), nonce, StringComparison.Ordinal))
        {
            return ApiResponse<TableQrValidatedDto>.Fail("This QR code is expired or has been regenerated. Please ask staff for the current code.", ErrorCodes.InvalidQrToken);
        }

        if (!row.GetBoolean("TableIsActive") || !row.GetBoolean("RestaurantIsActive"))
        {
            return ApiResponse<TableQrValidatedDto>.Fail("This dining table is currently inactive for ordering.", ErrorCodes.TableInactive);
        }

        return ApiResponse<TableQrValidatedDto>.Ok(new TableQrValidatedDto
        {
            TableId = tableId,
            RestaurantId = restaurantId,
            TableNumber = row.GetString("TableNumber"),
            TableLabel = row.GetString("TableLabel"),
            QrVersion = version,
            Restaurant = new RestaurantInfoDto
            {
                RestaurantId = restaurantId,
                Name = row.GetString("RestaurantName"),
                Tagline = row.GetNullableString("Tagline"),
                LogoPath = row.GetNullableString("LogoPath"),
                TaxRatePercent = row.GetDecimal("TaxRatePercent", 5.00m),
                CurrencySymbol = row.GetString("CurrencySymbol", "₹"),
                CurrencyCode = row.GetString("CurrencyCode", "INR")
            }
        }, "Table verified.");
    }

    public async Task<ApiResponse<List<TableOrderHistoryItemDto>>> GetOrderHistoryAsync(TableByIdRequestDto request, CancellationToken cancellationToken = default)
    {
        var set = await _db.ExecuteReaderAsync("sp_Table_GetOrderHistory",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_TableId", request.TableId),
            DbParam.In("p_Limit", 50)
        ], cancellationToken).ConfigureAwait(false);

        var list = set.Rows.Select(r => new TableOrderHistoryItemDto
        {
            OrderId = r.GetInt64("OrderId"),
            OrderNumber = r.GetString("OrderNumber"),
            Status = (OrderStatus)r.GetByte("Status"),
            SubtotalAmount = r.GetDecimal("SubtotalAmount"),
            TaxAmount = r.GetDecimal("TaxAmount"),
            GrandTotal = r.GetDecimal("GrandTotal"),
            OrderedAt = r.GetDateTime("OrderedAt"),
            CustomerName = r.GetString("CustomerName"),
            CustomerMobile = r.GetString("CustomerMobile")
        }).ToList();

        return ApiResponse<List<TableOrderHistoryItemDto>>.Ok(list);
    }

    private TableDto MapTable(Dictionary<string, object?> r)
    {
        var encrypted = r.GetNullableString("SignedTokenEncrypted");
        return new TableDto
        {
            TableId = r.GetInt32("TableId"),
            RestaurantId = r.GetInt32("RestaurantId"),
            TableNumber = r.GetString("TableNumber"),
            TableLabel = r.GetString("TableLabel"),
            Capacity = r.GetInt32("Capacity"),
            FloorZone = r.GetNullableString("FloorZone"),
            IsActive = r.GetBoolean("IsActive"),
            ActiveOrderCount = r.GetInt32("ActiveOrderCount"),
            ActiveQrVersion = r.GetNullableInt32("ActiveQrVersion"),
            QrIssuedAt = r.GetNullableDateTime("QrIssuedAt"),
            QrToken = string.IsNullOrWhiteSpace(encrypted) ? null : _qrTokenService.DecryptStoredToken(encrypted),
            CreatedAt = r.GetDateTime("CreatedAt")
        };
    }

    private static List<string> ValidateTable(string tableNumber, string tableLabel, int capacity)
    {
        var errors = new List<string>();
        if (string.IsNullOrWhiteSpace(tableNumber) || !ValidationPatterns.TableNumberRegex().IsMatch(tableNumber.Trim()))
            errors.Add("Table number must be 1–20 alphanumeric characters (hyphens/underscores allowed).");
        if (string.IsNullOrWhiteSpace(tableLabel) || tableLabel.Trim().Length > 80)
            errors.Add("Table label is required (max 80 characters).");
        if (capacity is < 1 or > 100)
            errors.Add("Seating capacity must be between 1 and 100.");
        return errors;
    }
}

