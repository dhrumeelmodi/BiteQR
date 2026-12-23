using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using Moq;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Application.Services;
using Bite.Domain.Constants;
using Bite.Domain.Enums;
using Bite.Infrastructure.Exports;
using Bite.Infrastructure.Files;
using Bite.Infrastructure.Notifications;
using Bite.Infrastructure.QrCode;
using Bite.Infrastructure.Security;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Utilities;
using Xunit;

namespace Bite.Tests;

public sealed class SecurityAndCryptoTests
{
    private readonly EncryptionSettings _enc = new()
    {
        PayloadEncryptionKeyBase64 = Convert.ToBase64String(Enumerable.Range(1, 32).Select(i => (byte)i).ToArray()),
        QrSigningKey = "UNIT_TEST_QR_HMAC_SHA512_KEY_MINIMUM_32_CHARACTERS_LONG_ABC",
        OtpHashKey = "UNIT_TEST_OTP_HMAC_SHA512_KEY_MINIMUM_32_CHARACTERS_LONG_XYZ",
        ServiceHmacKey = "UNIT_TEST_SERVICE_HMAC_SHA512_KEY_MINIMUM_32_CHARACTERS_LONG"
    };

    [Fact]
    public void PasswordHasher_HashesAndVerifies_WithPbkdf2Sha512()
    {
        var hasher = new PasswordHasher();
        var hash = hasher.Hash("StrongPass@2026!");

        Assert.StartsWith("PBKDF2$SHA512$210000$", hash);
        Assert.True(hasher.Verify("StrongPass@2026!", hash));
        Assert.False(hasher.Verify("WrongPass@2026!", hash));
        Assert.False(hasher.NeedsRehash(hash));
    }

    [Fact]
    public void AesGcmProtector_RoundTripsAndDetectsTampering()
    {
        var protector = new AesGcmProtector(Options.Create(_enc));
        var cipher = protector.Encrypt("{\"mobile\":\"9825012345\"}");

        Assert.StartsWith("v1.", cipher);
        Assert.Equal("{\"mobile\":\"9825012345\"}", protector.Decrypt(cipher));

        // Tamper final byte
        var tampered = cipher[..^2] + (cipher.EndsWith("AA") ? "BB" : "AA");
        Assert.ThrowsAny<Exception>(() => protector.Decrypt(tampered));
    }

    [Fact]
    public void HmacSigner_VerifiesValidAndRejectsTamperedMessage()
    {
        var signer = new HmacSigner();
        var canonical = "POST|/api/v1/orders/create|1700000000|nonce123|abc";
        var sig = signer.ComputeSignature(_enc.ServiceHmacKey, canonical);

        Assert.True(signer.VerifySignature(_enc.ServiceHmacKey, canonical, sig));
        Assert.False(signer.VerifySignature(_enc.ServiceHmacKey, canonical + "x", sig));
        Assert.False(signer.VerifySignature(_enc.ServiceHmacKey, canonical, "invalid=="));
    }

    [Fact]
    public void QrTokenService_ValidTokenPasses_AndTamperedTokenFails()
    {
        var protector = new AesGcmProtector(Options.Create(_enc));
        var qrService = new QrTokenService(Options.Create(_enc), protector);

        var (plain, hash, nonce, encrypted) = qrService.CreateSignedToken(restaurantId: 1, tableId: 7, nextVersion: 2);

        Assert.True(qrService.TryVerifyTokenFormat(plain, out var rid, out var tid, out var ver, out var parsedNonce));
        Assert.Equal(1, rid);
        Assert.Equal(7, tid);
        Assert.Equal(2, ver);
        Assert.Equal(nonce, parsedNonce);
        Assert.Equal(plain, qrService.DecryptStoredToken(encrypted));
        Assert.Equal(128, hash.Length); // SHA-512 hex

        // Tamper first character of signature (guarantees a real decoded bit changes)
        var dotIdx = plain.IndexOf('.');
        var sigChars = plain[(dotIdx + 1)..].ToCharArray();
        sigChars[0] = sigChars[0] == 'A' ? 'B' : 'A';
        var tampered = plain[..(dotIdx + 1)] + new string(sigChars);
        Assert.False(qrService.TryVerifyTokenFormat(tampered, out _, out _, out _, out _));
    }

    [Fact]
    public void QrCodeImageService_ProducesValidPngSignature()
    {
        var service = new QrCodeImageService();
        var png = service.GeneratePng("/m/sample-token-12345", 240);

        Assert.True(png.Length > 200);
        Assert.Equal(new byte[] { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A }, png[..8]);
    }

    [Fact]
    public async Task FileSecurityValidator_AcceptsRealPngHeader_RejectsFakeExtension()
    {
        var validator = new FileSecurityValidator();
        var fakeExe = new MemoryStream([0x4D, 0x5A, 0x90, 0x00, 0x03, 0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00]);
        var (okFake, _) = await validator.ValidateImageAsync(fakeExe, "dish.png", fakeExe.Length, 2 * 1024 * 1024);
        Assert.False(okFake);

        var realPng = new MemoryStream([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D]);
        var (okReal, err) = await validator.ValidateImageAsync(realPng, "dish.png", realPng.Length, 2 * 1024 * 1024);
        Assert.True(okReal, err);
    }

    [Theory]
    [InlineData("9825012345", "9825012345", true)]
    [InlineData("+91 98250-12345", "9825012345", true)]
    [InlineData("09825012345", "9825012345", true)]
    [InlineData("653269568555", "653269568555", false)]
    [InlineData("1234567890", "1234567890", false)]
    [InlineData("12345", "12345", false)]
    [InlineData("abcdefghij", "", false)]
    public void MobileNormalizer_ValidatesCorrectly(string input, string expected, bool expectedValid)
    {
        var normalized = MobileNormalizer.Normalize(input);
        Assert.Equal(expected, normalized);
        Assert.Equal(expectedValid, MobileNormalizer.IsValid(normalized));
    }

    [Theory]
    [InlineData("Dhrumeel Modi", true)]
    [InlineData("A. P. J. Abdul-Kalam", true)]
    [InlineData("dhrumeel232324324", false)]
    [InlineData("12345", false)]
    [InlineData("A", false)]
    public void PersonNameRegex_RejectsDigits(string input, bool expectedValid)
    {
        Assert.Equal(expectedValid, ValidationPatterns.PersonNameRegex().IsMatch(input));
    }

    [Fact]
    public void OrderStateTransitions_EnforceWorkflow()
    {
        Assert.True(OrderStateTransitions.CanTransition(OrderStatus.Pending, OrderStatus.Accepted));
        Assert.True(OrderStateTransitions.CanTransition(OrderStatus.Accepted, OrderStatus.Preparing));
        Assert.True(OrderStateTransitions.CanTransition(OrderStatus.Preparing, OrderStatus.Ready));
        Assert.True(OrderStateTransitions.CanTransition(OrderStatus.Ready, OrderStatus.Completed));
        Assert.True(OrderStateTransitions.CanTransition(OrderStatus.Pending, OrderStatus.Cancelled));
        Assert.False(OrderStateTransitions.CanTransition(OrderStatus.Completed, OrderStatus.Cancelled));
        Assert.False(OrderStateTransitions.CanTransition(OrderStatus.Cancelled, OrderStatus.Pending));
        Assert.False(OrderStateTransitions.CanTransition(OrderStatus.Pending, OrderStatus.Completed));
    }
}

public sealed class OrderServiceTests
{
    [Fact]
    public async Task OrderService_AllowsDirectOrderWithoutOtp_AndValidatesGuestDetails()
    {
        var db = new Mock<IDatabaseExecutor>();
        var service = new OrderService(
            db.Object,
            new InProcessOrderNotificationBroadcaster(NullLogger<InProcessOrderNotificationBroadcaster>.Instance),
            Mock.Of<IAuditLogService>(),
            Options.Create(new ApplicationSettings()),
            NullLogger<OrderService>.Instance);

        var invalidRes = await service.CreateOrderAsync(new CreateOrderRequestDto
        {
            RestaurantId = 1,
            TableId = 2,
            CustomerName = "",
            MobileNumber = "123",
            Email = "bad-email",
            Items = []
        }, "corr-invalid");

        Assert.False(invalidRes.Success);
        Assert.Equal(ErrorCodes.ValidationFailed, invalidRes.ErrorCode);
        Assert.NotNull(invalidRes.Errors);
        Assert.True(invalidRes.Errors!.Count >= 3);
        db.VerifyNoOtherCalls();
    }

    [Fact]
    public async Task OrderService_PlacesDirectOrder_WithoutOtpVerification()
    {
        var db = new Mock<IDatabaseExecutor>();
        db.Setup(d => d.ExecuteReaderAsync("sp_Restaurant_GetById", It.IsAny<IReadOnlyList<DbParam>?>(), It.IsAny<CancellationToken>()))
            .ReturnsAsync(() =>
            {
                var rs = new DbResultSet();
                rs.Rows.Add(new Dictionary<string, object?> { ["RestaurantId"] = 1, ["TaxRatePercent"] = 5.00m });
                return rs;
            });

        db.Setup(d => d.ExecuteTransactionAsync(It.IsAny<Func<IDbTransactionContext, Task<long>>>(), It.IsAny<System.Data.IsolationLevel>(), It.IsAny<CancellationToken>()))
            .ReturnsAsync(77L);

        db.Setup(d => d.ExecuteMultipleResultSetsAsync("sp_Order_GetById", It.IsAny<IReadOnlyList<DbParam>?>(), It.IsAny<CancellationToken>()))
            .ReturnsAsync(() =>
            {
                var header = new DbResultSet();
                header.Rows.Add(new Dictionary<string, object?>
                {
                    ["OrderId"] = 77L,
                    ["OrderNumber"] = "ORD-20261220-TEST77",
                    ["RestaurantId"] = 1,
                    ["TableId"] = 2,
                    ["TableNumber"] = "T02",
                    ["TableLabel"] = "Window 2",
                    ["CustomerId"] = 10L,
                    ["CustomerName"] = "Aarav Patel",
                    ["CustomerMobile"] = "9825012345",
                    ["Status"] = (byte)1,
                    ["SubtotalAmount"] = 300.00m,
                    ["TaxRatePercent"] = 5.00m,
                    ["TaxAmount"] = 15.00m,
                    ["GrandTotal"] = 315.00m,
                    ["OrderedAt"] = DateTime.UtcNow
                });
                return [header, new DbResultSet(), new DbResultSet()];
            });

        var service = new OrderService(
            db.Object,
            new InProcessOrderNotificationBroadcaster(NullLogger<InProcessOrderNotificationBroadcaster>.Instance),
            Mock.Of<IAuditLogService>(),
            Options.Create(new ApplicationSettings()),
            NullLogger<OrderService>.Instance);

        var res = await service.CreateOrderAsync(new CreateOrderRequestDto
        {
            RestaurantId = 1,
            TableId = 2,
            CustomerName = "Aarav Patel",
            MobileNumber = "9825012345",
            Items = [new OrderItemRequestDto { FoodItemId = 1, Quantity = 2 }]
        }, "corr-direct");

        Assert.True(res.Success);
        Assert.NotNull(res.Data);
        Assert.Equal(77L, res.Data!.OrderId);
        Assert.Equal(315.00m, res.Data.GrandTotal);
    }

    [Fact]
    public async Task OrderService_HandlesItemUnavailableRollbackGracefully()
    {
        var db = new Mock<IDatabaseExecutor>();
        db.Setup(d => d.ExecuteReaderAsync("sp_Restaurant_GetById", It.IsAny<IReadOnlyList<DbParam>?>(), It.IsAny<CancellationToken>()))
            .ReturnsAsync(() =>
            {
                var rs = new DbResultSet();
                rs.Rows.Add(new Dictionary<string, object?> { ["RestaurantId"] = 1, ["TaxRatePercent"] = 5.00m });
                return rs;
            });

        db.Setup(d => d.ExecuteTransactionAsync(It.IsAny<Func<IDbTransactionContext, Task<long>>>(), It.IsAny<System.Data.IsolationLevel>(), It.IsAny<CancellationToken>()))
            .ThrowsAsync(new InvalidOperationException("ITEM_UNAVAILABLE"));

        var service = new OrderService(
            db.Object,
            new InProcessOrderNotificationBroadcaster(NullLogger<InProcessOrderNotificationBroadcaster>.Instance),
            Mock.Of<IAuditLogService>(),
            Options.Create(new ApplicationSettings()),
            NullLogger<OrderService>.Instance);

        var res = await service.CreateOrderAsync(new CreateOrderRequestDto
        {
            RestaurantId = 1,
            TableId = 2,
            CustomerName = "Test Guest",
            MobileNumber = "9825012345",
            Items = [new OrderItemRequestDto { FoodItemId = 99, Quantity = 1 }]
        }, "corr-2");

        Assert.False(res.Success);
        Assert.Equal(ErrorCodes.ItemUnavailable, res.ErrorCode);
    }

    [Fact]
    public void ReportExportService_GeneratesCsvExcelAndPdfBytes()
    {
        var exporter = new ReportExportService();
        var report = new TabularReportDto
        {
            ReportTitle = "Daily Order Report",
            ReportType = "daily",
            PeriodDescription = "2026-12-20",
            Columns = ["Order #", "Table", "Total (₹)"],
            Rows = [["ORD-20261220-ABC123", "T01", "672.00"], ["=SUM(A1)", "T02", "519.75"]],
            Summary = new Dictionary<string, string> { ["Completed Revenue"] = "₹672.00" }
        };

        var csv = exporter.ExportToCsv(report);
        var xlsx = exporter.ExportToExcel(report);
        var pdf = exporter.ExportToPdf(report, "Spice Garden Bistro");

        Assert.True(csv.Length > 20);
        Assert.Contains("'=SUM(A1)", System.Text.Encoding.UTF8.GetString(csv)); // Formula injection neutralized
        Assert.True(xlsx.Length > 1000);
        Assert.Equal((byte)'P', xlsx[0]); // ZIP/XLSX magic header PK
        Assert.True(pdf.Length > 1000);
        Assert.Equal("%PDF"u8.ToArray(), pdf[..4]);
    }
}

