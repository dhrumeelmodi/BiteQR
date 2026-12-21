using System.Net;
using System.Net.Mail;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Bite.Application.Interfaces;
using Bite.Shared.Options;

namespace Bite.Infrastructure.Email;

/// <summary>
/// Development-only mock email sender. Never logs plaintext OTP codes.
/// Startup rejects this provider in non-Development environments.
/// </summary>
public sealed class MockEmailSender : IEmailSender
{
    private readonly ILogger<MockEmailSender> _logger;

    public MockEmailSender(ILogger<MockEmailSender> logger) => _logger = logger;

    public Task<bool> SendPasswordResetOtpAsync(
        string toEmail,
        string recipientName,
        string restaurantName,
        string otpCode,
        int expirySeconds,
        CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("[DEV MOCK EMAIL] Password reset OTP dispatched to {MaskedEmail} (expires in {ExpirySeconds}s).",
            MaskEmail(toEmail), expirySeconds);
        return Task.FromResult(true);
    }

    internal static string MaskEmail(string email)
    {
        var at = email.IndexOf('@');
        if (at <= 1) return "***";
        var local = email[..at];
        var domain = email[at..];
        return local[0] + new string('*', Math.Min(5, local.Length - 1)) + domain;
    }
}

/// <summary>
/// Production SMTP email sender using TLS and configuration-driven credentials.
/// Zero external package dependencies; zero hardcoded URLs or credentials.
/// </summary>
public sealed class SmtpEmailSender : IEmailSender
{
    private readonly EmailSettings _settings;
    private readonly ILogger<SmtpEmailSender> _logger;

    public SmtpEmailSender(IOptions<EmailSettings> settings, ILogger<SmtpEmailSender> logger)
    {
        _settings = settings.Value;
        _logger = logger;
    }

    public async Task<bool> SendPasswordResetOtpAsync(
        string toEmail,
        string recipientName,
        string restaurantName,
        string otpCode,
        int expirySeconds,
        CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(_settings.SmtpHost) || string.IsNullOrWhiteSpace(_settings.FromEmail))
        {
            _logger.LogError("EmailSettings:SmtpHost and FromEmail must be configured for SMTP dispatch.");
            return false;
        }

        try
        {
            var minutes = Math.Max(1, expirySeconds / 60);
            var safeBrand = WebUtility.HtmlEncode(restaurantName);
            var safeName = WebUtility.HtmlEncode(recipientName);
            var safeOtp = WebUtility.HtmlEncode(otpCode);

            using var message = new MailMessage
            {
                From = new MailAddress(_settings.FromEmail, string.IsNullOrWhiteSpace(_settings.FromName) ? restaurantName : _settings.FromName),
                Subject = $"{restaurantName} — Password Reset Verification Code",
                IsBodyHtml = true,
                Body = $@"<div style=""font-family:Segoe UI,Arial,sans-serif;max-width:480px;margin:0 auto;padding:24px;border:1px solid #e4e9ee;border-radius:12px;background:#ffffff;"">
                    <h2 style=""color:#0b6e66;margin:0 0 12px;"">{safeBrand}</h2>
                    <p style=""color:#334155;"">Hello {safeName},</p>
                    <p style=""color:#334155;"">Use the verification code below to reset your admin password. This code expires in <strong>{minutes} minute(s)</strong> and can only be used once:</p>
                    <div style=""font-size:28px;font-weight:800;letter-spacing:8px;text-align:center;background:#e9f6f4;color:#0b6e66;padding:16px;border-radius:8px;margin:20px 0;"">{safeOtp}</div>
                    <p style=""color:#64748b;font-size:12px;"">If you did not request a password reset, you can safely ignore this email.</p>
                </div>"
            };
            message.To.Add(new MailAddress(toEmail, recipientName));

            using var smtp = new SmtpClient(_settings.SmtpHost, _settings.SmtpPort)
            {
                EnableSsl = _settings.EnableSsl,
                Timeout = Math.Max(5, _settings.TimeoutSeconds) * 1000
            };

            if (!string.IsNullOrWhiteSpace(_settings.Username))
            {
                smtp.Credentials = new NetworkCredential(_settings.Username, _settings.Password);
            }

            await smtp.SendMailAsync(message, cancellationToken).ConfigureAwait(false);
            return true;
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            _logger.LogError(ex, "SMTP password reset email dispatch failed for {MaskedEmail}.", MockEmailSender.MaskEmail(toEmail));
            return false;
        }
    }
}

