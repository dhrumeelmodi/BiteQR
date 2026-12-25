using System.Data;
using Microsoft.Extensions.Options;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Enums;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Responses;
using Bite.Shared.Utilities;

namespace Bite.Application.Services;

public sealed class QueueService : IQueueService
{
    private readonly IDatabaseExecutor _db;
    private readonly IHmacSigner _hmac;
    private readonly IAuditLogService _audit;
    private readonly EncryptionSettings _encryptionSettings;

    public QueueService(
        IDatabaseExecutor db,
        IHmacSigner hmac,
        IAuditLogService audit,
        IOptions<EncryptionSettings> encryptionSettings)
    {
        _db = db;
        _hmac = hmac;
        _audit = audit;
        _encryptionSettings = encryptionSettings.Value;
    }

    private const string QueueQrVersionSettingKey = "QueueQrVersion";

    public async Task<ApiResponse<QueueQrTokenDto>> GetDoorQrTokenAsync(int restaurantId, CancellationToken cancellationToken = default)
    {
        var restSet = await _db.ExecuteReaderAsync("sp_Restaurant_GetById", [DbParam.In("p_RestaurantId", restaurantId)], cancellationToken).ConfigureAwait(false);
        var rest = restSet.FirstOrDefault;
        if (rest is null)
        {
            return ApiResponse<QueueQrTokenDto>.Fail("Restaurant not found.", ErrorCodes.NotFound);
        }

        var version = await GetCurrentQrVersionAsync(restaurantId, cancellationToken).ConfigureAwait(false);
        var token = BuildSignedDoorToken(restaurantId, version);
        return ApiResponse<QueueQrTokenDto>.Ok(new QueueQrTokenDto
        {
            RestaurantId = restaurantId,
            Version = version,
            Token = token,
            RestaurantName = rest.GetString("Name", "Bite"),
            LogoPath = rest.GetNullableString("LogoPath")
        });
    }

    public async Task<ApiResponse<QueueQrTokenDto>> RegenerateDoorQrTokenAsync(QueueQrRequestDto request, string? correlationId, CancellationToken cancellationToken = default)
    {
        var restSet = await _db.ExecuteReaderAsync("sp_Restaurant_GetById", [DbParam.In("p_RestaurantId", request.RestaurantId)], cancellationToken).ConfigureAwait(false);
        var rest = restSet.FirstOrDefault;
        if (rest is null)
        {
            return ApiResponse<QueueQrTokenDto>.Fail("Restaurant not found.", ErrorCodes.NotFound, correlationId: correlationId);
        }

        var currentVersion = await GetCurrentQrVersionAsync(request.RestaurantId, cancellationToken).ConfigureAwait(false);
        var nextVersion = currentVersion + 1;

        await _db.ExecuteNonQueryAsync("sp_Setting_Upsert",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_SettingKey", QueueQrVersionSettingKey),
            DbParam.In("p_SettingValue", nextVersion.ToString()),
            DbParam.In("p_Description", "Active version for cafe entrance waitlist QR code; incrementing revokes older printed codes.")
        ], cancellationToken).ConfigureAwait(false);

        var token = BuildSignedDoorToken(request.RestaurantId, nextVersion);
        var details = System.Text.Json.JsonSerializer.Serialize(new { previousVersion = currentVersion, newVersion = nextVersion });
        await _audit.LogAsync(request.RestaurantId, request.AdminUserId, "Admin", "QUEUE_QR_REGENERATED", "RestaurantSetting", QueueQrVersionSettingKey, correlationId, null, details, cancellationToken).ConfigureAwait(false);

        return ApiResponse<QueueQrTokenDto>.Ok(new QueueQrTokenDto
        {
            RestaurantId = request.RestaurantId,
            Version = nextVersion,
            Token = token,
            RestaurantName = rest.GetString("Name", "Bite"),
            LogoPath = rest.GetNullableString("LogoPath")
        }, $"Waitlist QR regenerated (v{nextVersion}). Old printed QR codes are now invalid.");
    }

    public async Task<ApiResponse<QueueDoorInfoDto>> ValidateDoorQrTokenAsync(ValidateQueueQrRequestDto request, CancellationToken cancellationToken = default)
    {
        if (!TryValidateDoorToken(request?.Token, out var restaurantId, out var tokenVersion))
        {
            return ApiResponse<QueueDoorInfoDto>.Fail("Invalid waitlist QR code. Please scan the latest QR code at the cafe entrance.", ErrorCodes.InvalidQrToken);
        }

        var currentVersion = await GetCurrentQrVersionAsync(restaurantId, cancellationToken).ConfigureAwait(false);
        if (tokenVersion != currentVersion)
        {
            return ApiResponse<QueueDoorInfoDto>.Fail("This waitlist QR code has been replaced. Please scan the newest QR code at the cafe entrance.", ErrorCodes.InvalidQrToken);
        }

        var restSet = await _db.ExecuteReaderAsync("sp_Restaurant_GetById", [DbParam.In("p_RestaurantId", restaurantId)], cancellationToken).ConfigureAwait(false);
        var rest = restSet.FirstOrDefault;
        if (rest is null)
        {
            return ApiResponse<QueueDoorInfoDto>.Fail("Restaurant not found.", ErrorCodes.NotFound);
        }

        var todayIst = TimeZoneHelper.NowIst.Date;
        var sumSet = await _db.ExecuteReaderAsync("sp_Queue_GetTodaySummary",
        [
            DbParam.In("p_RestaurantId", restaurantId),
            DbParam.In("p_QueueDate", todayIst, DbType.Date)
        ], cancellationToken).ConfigureAwait(false);

        var sum = sumSet.FirstOrDefault;
        return ApiResponse<QueueDoorInfoDto>.Ok(new QueueDoorInfoDto
        {
            RestaurantId = restaurantId,
            RestaurantName = rest.GetString("Name", "Bite"),
            LogoPath = rest.GetNullableString("LogoPath"),
            Tagline = rest.GetNullableString("Tagline"),
            WaitingParties = sum?.GetInt32("WaitingParties") ?? 0,
            WaitingGuests = sum?.GetInt32("WaitingGuests") ?? 0
        });
    }

    public async Task<ApiResponse<QueueEntryDto>> JoinAsync(QueueJoinRequestDto request, string? correlationId, CancellationToken cancellationToken = default)
    {
        var name = request.CustomerName?.Trim() ?? string.Empty;
        var mobile = MobileNormalizer.Normalize(request.MobileNumber);
        var guests = request.GuestCount;
        var notes = string.IsNullOrWhiteSpace(request.Notes) ? null : request.Notes.Trim();

        var errors = new List<string>();
        if (request.RestaurantId <= 0) errors.Add("Invalid cafe session.");
        if (!ValidationPatterns.PersonNameRegex().IsMatch(name)) errors.Add("Please enter a valid name (letters and spaces only).");
        if (!MobileNormalizer.IsValid(mobile)) errors.Add("Please enter a valid 10-digit mobile number.");
        if (guests < 1 || guests > 30) errors.Add("Guest count must be between 1 and 30.");
        if (notes is not null && notes.Length > 250) errors.Add("Note cannot exceed 250 characters.");

        if (errors.Count > 0)
        {
            return ApiResponse<QueueEntryDto>.Fail(errors[0], ErrorCodes.ValidationFailed, errors, correlationId);
        }

        var todayIst = TimeZoneHelper.NowIst.Date;
        var queueCode = await _db.ExecuteTransactionAsync(async tx =>
        {
            var res = await tx.ExecuteNonQueryAsync("sp_Queue_Join",
            [
                DbParam.In("p_RestaurantId", request.RestaurantId),
                DbParam.In("p_QueueDate", todayIst, DbType.Date),
                DbParam.In("p_CustomerName", name),
                DbParam.In("p_MobileNumber", mobile),
                DbParam.In("p_GuestCount", guests),
                DbParam.In("p_Notes", notes),
                DbParam.Out("p_QueueEntryId", DbType.Int64),
                DbParam.Out("p_TokenNumber", DbType.Int32),
                DbParam.Out("p_QueueCode", DbType.String, 32)
            ], cancellationToken).ConfigureAwait(false);
            return res.GetOutput<string>("p_QueueCode") ?? string.Empty;
        }, IsolationLevel.ReadCommitted, cancellationToken).ConfigureAwait(false);

        var loaded = await GetByCodeAsync(new QueueByCodeRequestDto
        {
            RestaurantId = request.RestaurantId,
            QueueCode = queueCode
        }, cancellationToken).ConfigureAwait(false);

        if (loaded.Success && loaded.Data is not null)
        {
            var json = System.Text.Json.JsonSerializer.Serialize(new
            {
                tokenNumber = loaded.Data.TokenNumber,
                customerName = name,
                mobileNumber = mobile,
                guestCount = guests
            });
            await _audit.LogAsync(request.RestaurantId, null, "Customer", "QUEUE_JOINED", "QueueEntry", queueCode, correlationId, request.ClientIpAddress, json, cancellationToken).ConfigureAwait(false);
            loaded.Message = $"You are in the queue! Token #{loaded.Data.TokenNumber}.";
        }

        return loaded;
    }

    public async Task<ApiResponse<QueueEntryDto>> GetByCodeAsync(QueueByCodeRequestDto request, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.QueueCode))
        {
            return ApiResponse<QueueEntryDto>.Fail("Queue code is required.", ErrorCodes.ValidationFailed);
        }

        var set = await _db.ExecuteReaderAsync("sp_Queue_GetByCode",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_QueueCode", request.QueueCode.Trim().ToUpperInvariant())
        ], cancellationToken).ConfigureAwait(false);

        var row = set.FirstOrDefault;
        if (row is null)
        {
            return ApiResponse<QueueEntryDto>.Fail("Queue ticket not found.", ErrorCodes.NotFound);
        }

        return ApiResponse<QueueEntryDto>.Ok(MapEntry(row, includeRestaurant: true));
    }

    public async Task<ApiResponse<QueueBoardDto>> GetTodayBoardAsync(int restaurantId, CancellationToken cancellationToken = default)
    {
        var todayIst = TimeZoneHelper.NowIst.Date;
        var sets = await _db.ExecuteMultipleResultSetsAsync("sp_Queue_GetTodayList",
        [
            DbParam.In("p_RestaurantId", restaurantId),
            DbParam.In("p_QueueDate", todayIst, DbType.Date)
        ], cancellationToken).ConfigureAwait(false);

        var summaryRow = sets.Count > 0 ? sets[0].FirstOrDefault : null;
        var board = new QueueBoardDto
        {
            Summary = new QueueSummaryDto
            {
                WaitingParties = summaryRow?.GetInt32("WaitingParties") ?? 0,
                WaitingGuests = summaryRow?.GetInt32("WaitingGuests") ?? 0,
                CalledParties = summaryRow?.GetInt32("CalledParties") ?? 0,
                SeatedToday = summaryRow?.GetInt32("SeatedToday") ?? 0,
                CancelledToday = summaryRow?.GetInt32("CancelledToday") ?? 0,
                LatestQueueEntryId = summaryRow?.GetInt64("LatestQueueEntryId") ?? 0
            },
            Entries = sets.Count > 1 ? sets[1].Rows.Select(r => MapEntry(r, includeRestaurant: false)).ToList() : []
        };

        return ApiResponse<QueueBoardDto>.Ok(board);
    }

    public async Task<ApiResponse<QueueBoardDto>> UpdateStatusAsync(QueueUpdateStatusRequestDto request, string? correlationId, CancellationToken cancellationToken = default)
    {
        if (request.QueueEntryId <= 0 || !Enum.IsDefined(typeof(QueueStatus), request.NewStatus))
        {
            return ApiResponse<QueueBoardDto>.Fail("Invalid queue update request.", ErrorCodes.ValidationFailed, correlationId: correlationId);
        }

        var res = await _db.ExecuteNonQueryAsync("sp_Queue_UpdateStatus",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_QueueEntryId", request.QueueEntryId),
            DbParam.In("p_NewStatus", (byte)request.NewStatus),
            DbParam.In("p_AdminUserId", request.AdminUserId),
            DbParam.Out("p_Updated", DbType.Byte)
        ], cancellationToken).ConfigureAwait(false);

        if (res.GetOutput<byte>("p_Updated") != 1)
        {
            return ApiResponse<QueueBoardDto>.Fail("Queue entry not found.", ErrorCodes.NotFound, correlationId: correlationId);
        }

        var json = System.Text.Json.JsonSerializer.Serialize(new { newStatus = request.NewStatus.ToString() });
        await _audit.LogAsync(request.RestaurantId, request.AdminUserId, "Admin", "QUEUE_STATUS_UPDATED", "QueueEntry", request.QueueEntryId.ToString(), correlationId, null, json, cancellationToken).ConfigureAwait(false);

        var board = await GetTodayBoardAsync(request.RestaurantId, cancellationToken).ConfigureAwait(false);
        board.Message = request.NewStatus == QueueStatus.Called
            ? "Guest marked as Called — please invite them in."
            : $"Status updated to {request.NewStatus}.";
        return board;
    }

    private async Task<int> GetCurrentQrVersionAsync(int restaurantId, CancellationToken cancellationToken)
    {
        var set = await _db.ExecuteReaderAsync("sp_Setting_GetAll", [DbParam.In("p_RestaurantId", restaurantId)], cancellationToken).ConfigureAwait(false);
        var row = set.Rows.FirstOrDefault(r => string.Equals(r.GetString("SettingKey"), QueueQrVersionSettingKey, StringComparison.OrdinalIgnoreCase));
        if (row is not null && int.TryParse(row.GetString("SettingValue"), out var ver) && ver > 0)
        {
            return ver;
        }
        return 1;
    }

    private string BuildSignedDoorToken(int restaurantId, int version)
    {
        var key = _encryptionSettings.QrSigningKey;
        var payload = $"q.{restaurantId}.{version}";
        var sig = _hmac.ComputeSignature(key, payload)
            .Replace('+', '-')
            .Replace('/', '_')
            .TrimEnd('=');
        var shortSig = sig.Length > 32 ? sig[..32] : sig;
        return $"{payload}.{shortSig}";
    }

    private bool TryValidateDoorToken(string? rawToken, out int restaurantId, out int version)
    {
        restaurantId = 0;
        version = 0;
        if (string.IsNullOrWhiteSpace(rawToken)) return false;

        var parts = rawToken.Trim().Split('.');
        if (parts.Length != 4 || parts[0] != "q"
            || !int.TryParse(parts[1], out restaurantId) || restaurantId <= 0
            || !int.TryParse(parts[2], out version) || version <= 0)
        {
            return false;
        }

        var expected = BuildSignedDoorToken(restaurantId, version);
        return string.Equals(rawToken.Trim(), expected, StringComparison.Ordinal);
    }

    private static QueueEntryDto MapEntry(Dictionary<string, object?> r, bool includeRestaurant) => new()
    {
        QueueEntryId = r.GetInt64("QueueEntryId"),
        RestaurantId = r.GetInt32("RestaurantId"),
        TokenNumber = r.GetInt32("TokenNumber"),
        QueueCode = r.GetString("QueueCode"),
        CustomerName = r.GetString("CustomerName"),
        MobileNumber = r.GetString("MobileNumber"),
        GuestCount = r.GetInt32("GuestCount"),
        Notes = r.GetNullableString("Notes"),
        Status = (QueueStatus)r.GetByte("Status", 1),
        JoinedAt = r.GetDateTime("JoinedAt"),
        CalledAt = r.GetNullableDateTime("CalledAt"),
        SeatedAt = r.GetNullableDateTime("SeatedAt"),
        CancelledAt = r.GetNullableDateTime("CancelledAt"),
        PartiesAhead = includeRestaurant ? r.GetInt32("PartiesAhead") : 0,
        GuestsAhead = includeRestaurant ? r.GetInt32("GuestsAhead") : 0,
        RestaurantName = includeRestaurant ? r.GetNullableString("RestaurantName") : null,
        LogoPath = includeRestaurant ? r.GetNullableString("LogoPath") : null,
        RestaurantPhone = includeRestaurant ? r.GetNullableString("RestaurantPhone") : null
    };
}
