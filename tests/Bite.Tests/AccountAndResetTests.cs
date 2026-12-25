using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using Moq;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Application.Services;
using Bite.Infrastructure.Security;
using Bite.Shared.Constants;
using Bite.Shared.Options;
using Bite.Shared.Utilities;
using Xunit;

namespace Bite.Tests;

public sealed class AccountAndResetTests
{
    private readonly EncryptionSettings _enc = new()
    {
        OtpHashKey = "UNIT_TEST_ADMIN_RESET_HMAC_KEY_MINIMUM_32_CHARACTERS_LONG_XYZ"
    };

    [Theory]
    [InlineData("Short1!", false)]
    [InlineData("alllowercase1!", false)]
    [InlineData("ALLUPPERCASE1!", false)]
    [InlineData("NoDigitsHere!", false)]
    [InlineData("NoSpecial123", false)]
    [InlineData("StrongPass@2026!", true)]
    public void PasswordPolicyValidator_EnforcesComplexity(string pwd, bool expectedValid)
    {
        var (ok, _) = PasswordPolicyValidator.Validate(pwd);
        Assert.Equal(expectedValid, ok);
    }

    [Fact]
    public async Task AdminAccountService_BlocksSelfDeleteAndSelfDeactivate()
    {
        var db = new Mock<IDatabaseExecutor>();
        var service = new AdminAccountService(db.Object, new PasswordHasher(), Mock.Of<IAuditLogService>());

        var delRes = await service.DeleteAsync(new AdminByIdRequestDto { RestaurantId = 1, AdminUserId = 5 }, actorAdminUserId: 5, "c1");
        Assert.False(delRes.Success);
        Assert.Equal(ErrorCodes.Conflict, delRes.ErrorCode);

        var deactRes = await service.SetActiveAsync(new AdminSetActiveRequestDto { RestaurantId = 1, AdminUserId = 5, IsActive = false, ActorAdminUserId = 5 }, "c2");
        Assert.False(deactRes.Success);
        Assert.Equal(ErrorCodes.Conflict, deactRes.ErrorCode);
    }

    [Fact]
    public async Task AdminPasswordResetService_EmailOtpFlow_NoProdLeak_AndResetsPassword()
    {
        string? storedOtpHash = null;
        string? storedSessionHash = null;
        string? updatedPasswordHash = null;
        var consumed = false;
        var attempts = 0;

        var currentHash = new PasswordHasher().Hash("OldStrongPass@1!");

        var db = new Mock<IDatabaseExecutor>();
        db.Setup(d => d.ExecuteReaderAsync("sp_Admin_GetByEmail", It.IsAny<IReadOnlyList<DbParam>?>(), It.IsAny<CancellationToken>()))
            .ReturnsAsync(() =>
            {
                var rs = new DbResultSet();
                rs.Rows.Add(new Dictionary<string, object?>
                {
                    ["AdminUserId"] = 1,
                    ["RestaurantId"] = 1,
                    ["FullName"] = "System Admin",
                    ["Email"] = "admin@example.local",
                    ["PasswordHash"] = currentHash,
                    ["IsActive"] = true
                });
                return rs;
            });

        db.Setup(d => d.ExecuteReaderAsync("sp_Restaurant_GetById", It.IsAny<IReadOnlyList<DbParam>?>(), It.IsAny<CancellationToken>()))
            .ReturnsAsync(() =>
            {
                var rs = new DbResultSet();
                rs.Rows.Add(new Dictionary<string, object?> { ["RestaurantId"] = 1, ["Name"] = "Cafe Alpha" });
                return rs;
            });

        db.Setup(d => d.ExecuteReaderAsync("sp_AdminOtp_GetLatest", It.IsAny<IReadOnlyList<DbParam>?>(), It.IsAny<CancellationToken>()))
            .ReturnsAsync(() =>
            {
                var rs = new DbResultSet();
                if (storedOtpHash is not null)
                {
                    rs.Rows.Add(new Dictionary<string, object?>
                    {
                        ["AdminOtpId"] = 77L,
                        ["OtpHash"] = storedOtpHash,
                        ["SessionBindingHash"] = storedSessionHash,
                        ["ExpiresAtUtc"] = DateTime.UtcNow.AddMinutes(5),
                        ["AttemptCount"] = attempts,
                        ["MaxAttempts"] = 5,
                        ["IsConsumed"] = consumed,
                        ["LastSentAtUtc"] = DateTime.UtcNow.AddSeconds(-120),
                        ["RequestsInWindow"] = 1,
                        ["WindowStartedAtUtc"] = DateTime.UtcNow.AddMinutes(-2)
                    });
                }
                return rs;
            });

        db.Setup(d => d.ExecuteNonQueryAsync("sp_AdminOtp_Save", It.IsAny<IReadOnlyList<DbParam>?>(), It.IsAny<CancellationToken>()))
            .Callback<string, IReadOnlyList<DbParam>?, CancellationToken>((_, prms, _) =>
            {
                storedOtpHash = prms!.First(p => p.Name == "p_OtpHash").Value?.ToString();
                storedSessionHash = prms!.First(p => p.Name == "p_SessionBindingHash").Value?.ToString();
            })
            .ReturnsAsync(new DbNonQueryResult { AffectedRows = 1 });

        db.Setup(d => d.ExecuteNonQueryAsync("sp_AdminOtp_RecordAttempt", It.IsAny<IReadOnlyList<DbParam>?>(), It.IsAny<CancellationToken>()))
            .Callback(() => attempts++)
            .ReturnsAsync(new DbNonQueryResult { AffectedRows = 1 });

        db.Setup(d => d.ExecuteNonQueryAsync("sp_AdminOtp_MarkConsumed", It.IsAny<IReadOnlyList<DbParam>?>(), It.IsAny<CancellationToken>()))
            .Callback(() => consumed = true)
            .ReturnsAsync(new DbNonQueryResult { AffectedRows = 1 });

        db.Setup(d => d.ExecuteNonQueryAsync("sp_Admin_UpdatePasswordHash", It.IsAny<IReadOnlyList<DbParam>?>(), It.IsAny<CancellationToken>()))
            .Callback<string, IReadOnlyList<DbParam>?, CancellationToken>((_, prms, _) =>
            {
                updatedPasswordHash = prms!.First(p => p.Name == "p_PasswordHash").Value?.ToString();
                currentHash = updatedPasswordHash!;
            })
            .ReturnsAsync(new DbNonQueryResult { AffectedRows = 1 });

        db.Setup(d => d.ExecuteNonQueryAsync("sp_Admin_UnlockAccount", It.IsAny<IReadOnlyList<DbParam>?>(), It.IsAny<CancellationToken>()))
            .ReturnsAsync(new DbNonQueryResult { AffectedRows = 1 });
        db.Setup(d => d.ExecuteNonQueryAsync("sp_Admin_RevokeAllRefreshTokens", It.IsAny<IReadOnlyList<DbParam>?>(), It.IsAny<CancellationToken>()))
            .ReturnsAsync(new DbNonQueryResult { AffectedRows = 1 });

        string? sentCode = null;
        string? sentBrand = null;
        var emailSender = new Mock<IEmailSender>();
        emailSender.Setup(e => e.SendPasswordResetOtpAsync(
                It.IsAny<string>(), It.IsAny<string>(), It.IsAny<string>(), It.IsAny<string>(), It.IsAny<int>(), It.IsAny<CancellationToken>()))
            .Callback<string, string, string, string, int, CancellationToken>((_, _, brand, code, _, _) =>
            {
                sentBrand = brand;
                sentCode = code;
            })
            .ReturnsAsync(true);

        var hasher = new PasswordHasher();
        var service = new AdminPasswordResetService(
            db.Object, emailSender.Object, new HmacSigner(), hasher, Mock.Of<IAuditLogService>(),
            Options.Create(new OtpSettings()),
            Options.Create(_enc),
            Options.Create(new EmailSettings { Provider = "Mock" }),
            Options.Create(new ApplicationSettings()),
            NullLogger<AdminPasswordResetService>.Instance);

        var sendRes = await service.SendOtpAsync(new ForgotPasswordSendOtpRequestDto
        {
            Email = "admin@example.local", SessionBindingId = "s-reset-1"
        }, isDevelopment: true);

        Assert.True(sendRes.Success);
        Assert.Equal("Cafe Alpha", sentBrand); // Uses dynamic DB restaurant name!
        Assert.NotNull(sentCode);

        var wrongRes = await service.VerifyOtpAsync(new ForgotPasswordVerifyOtpRequestDto
        {
            Email = "admin@example.local", OtpCode = sentCode == "000000" ? "111111" : "000000", SessionBindingId = "s-reset-1"
        });
        Assert.False(wrongRes.Success);
        Assert.Equal(1, attempts);

        var verifyRes = await service.VerifyOtpAsync(new ForgotPasswordVerifyOtpRequestDto
        {
            Email = "admin@example.local", OtpCode = sentCode!, SessionBindingId = "s-reset-1"
        });
        Assert.True(verifyRes.Success);
        Assert.True(consumed);
        Assert.NotNull(verifyRes.Data?.ResetTicket);

        var resetRes = await service.ResetPasswordAsync(new ForgotPasswordResetRequestDto
        {
            Email = "admin@example.local",
            ResetTicket = verifyRes.Data!.ResetTicket!,
            SessionBindingId = "s-reset-1",
            NewPassword = "NewStrongPassword@99!"
        }, "corr-reset");
        Assert.True(resetRes.Success);
        Assert.NotNull(updatedPasswordHash);
        Assert.True(hasher.Verify("NewStrongPassword@99!", updatedPasswordHash!));

        // Strict single-use verification: replaying the same reset ticket MUST fail after password change!
        var replayRes = await service.ResetPasswordAsync(new ForgotPasswordResetRequestDto
        {
            Email = "admin@example.local",
            ResetTicket = verifyRes.Data!.ResetTicket!,
            SessionBindingId = "s-reset-1",
            NewPassword = "AnotherPassword@88!"
        }, "corr-replay");
        Assert.False(replayRes.Success);
        Assert.Equal(ErrorCodes.Unauthorized, replayRes.ErrorCode);
    }
}

