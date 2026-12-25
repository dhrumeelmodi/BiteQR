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
    private readonly ApplicationSettings _appSettings;
    private readonly ILogger<SmtpEmailSender> _logger;

    public SmtpEmailSender(
        IOptions<EmailSettings> settings,
        ILogger<SmtpEmailSender> logger,
        IOptions<ApplicationSettings>? appSettings = null)
    {
        _settings = settings.Value;
        _appSettings = appSettings?.Value ?? new ApplicationSettings();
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
            var minutes = Math.Max(1, (int)Math.Ceiling(expirySeconds / 60.0));
            var displayBrand = string.IsNullOrWhiteSpace(restaurantName) ? "Bite" : restaurantName.Trim();
            var safeBrand = WebUtility.HtmlEncode(displayBrand);
            var safeName = WebUtility.HtmlEncode(string.IsNullOrWhiteSpace(recipientName) ? "Administrator" : recipientName.Trim());
            var safeOtp = WebUtility.HtmlEncode(otpCode);
            var safeYear = DateTime.UtcNow.Year;
            var senderName = string.IsNullOrWhiteSpace(_settings.FromName) ? $"{displayBrand} Security" : _settings.FromName;

            var footerApp = string.IsNullOrWhiteSpace(_appSettings.ApplicationName) ? "Bite" : _appSettings.ApplicationName.Trim();
            var createdBy = string.IsNullOrWhiteSpace(_appSettings.DevelopedBy) ? "Catalyst Creators" : _appSettings.DevelopedBy.Trim();
            var safeFooterApp = WebUtility.HtmlEncode(footerApp);
            var safeCreatedBy = WebUtility.HtmlEncode(createdBy);

            var plainText =
                $"{displayBrand} — Password Reset Code\n\n" +
                $"Hello {recipientName},\n\n" +
                $"Use this one-time verification code to reset your Admin Console password:\n\n" +
                $"    {otpCode}\n\n" +
                $"This code expires in {minutes} minute(s) and can only be used once.\n" +
                "Never share this code with anyone. If you did not request a password reset, you can safely ignore this email.\n\n" +
                $"Powered by {footerApp} • Created & Developed By {createdBy}";

            var htmlBody = $@"<!DOCTYPE html>
<html lang=""en"">
<head>
  <meta charset=""utf-8"" />
  <meta name=""viewport"" content=""width=device-width,initial-scale=1.0"" />
  <title>{safeBrand} Verification Code</title>
</head>
<body style=""margin:0;padding:0;background-color:#F7F5F0;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#1C1F1E;"">
  <table role=""presentation"" width=""100%"" cellspacing=""0"" cellpadding=""0"" border=""0"" style=""background-color:#F7F5F0;padding:32px 12px;"">
    <tr>
      <td align=""center"">
        <table role=""presentation"" width=""100%"" cellspacing=""0"" cellpadding=""0"" border=""0"" style=""max-width:520px;background-color:#FFFFFF;border:1px solid #E4DFD3;border-radius:18px;overflow:hidden;box-shadow:0 8px 24px rgba(28,31,30,0.08);"">
          <tr>
            <td style=""background-color:#0B6E66;padding:24px 28px;border-bottom:4px solid #E8A33D;"">
              <div style=""font-size:11px;font-weight:700;letter-spacing:1.4px;text-transform:uppercase;color:#CDEAE5;margin-bottom:4px;"">Admin Security Verification</div>
              <div style=""font-size:22px;font-weight:800;color:#FFFFFF;letter-spacing:-0.3px;"">{safeBrand}</div>
            </td>
          </tr>
          <tr>
            <td style=""padding:28px 28px 20px;"">
              <p style=""margin:0 0 12px;font-size:15px;line-height:1.5;color:#1C1F1E;"">Hello <strong>{safeName}</strong>,</p>
              <p style=""margin:0 0 22px;font-size:14.5px;line-height:1.6;color:#5C625F;"">
                We received a request to reset the password for your <strong>{safeBrand}</strong> Admin Console account. Enter the one-time verification code below to continue:
              </p>

              <table role=""presentation"" width=""100%"" cellspacing=""0"" cellpadding=""0"" border=""0"" style=""margin:0 0 20px;"">
                <tr>
                  <td align=""center"" style=""background-color:#E7F3F0;border:1.5px dashed #0B6E66;border-radius:14px;padding:20px 16px;"">
                    <div style=""font-size:11px;font-weight:700;letter-spacing:1.2px;text-transform:uppercase;color:#063F38;margin-bottom:8px;"">One-Time Verification Code</div>
                    <div style=""font-family:'SFMono-Regular',Consolas,'Liberation Mono',Menlo,monospace;font-size:34px;font-weight:800;letter-spacing:10px;color:#0B6E66;padding-left:10px;"">{safeOtp}</div>
                    <div style=""margin-top:10px;font-size:12.5px;color:#063F38;font-weight:600;"">Valid for {minutes} minute(s) &bull; Single use only</div>
                  </td>
                </tr>
              </table>

              <table role=""presentation"" width=""100%"" cellspacing=""0"" cellpadding=""0"" border=""0"" style=""margin:0 0 18px;"">
                <tr>
                  <td style=""background-color:#FDF3E1;border-left:4px solid #E8A33D;border-radius:8px;padding:12px 14px;font-size:12.5px;line-height:1.5;color:#6B4208;"">
                    <strong>Security tip:</strong> Never share this code with anyone. {safeBrand} staff will never ask for your password reset code over phone or chat.
                  </td>
                </tr>
              </table>

              <p style=""margin:0;font-size:13px;line-height:1.55;color:#7D837F;"">
                If you didn&rsquo;t request this reset, you can safely ignore this email &mdash; your account password will stay unchanged.
              </p>
            </td>
          </tr>
          <tr>
            <td style=""background-color:#F7F5F0;border-top:1px solid #E4DFD3;padding:16px 28px;text-align:center;"">
              <div style=""font-size:12px;color:#5C625F;margin-bottom:4px;"">Powered by <strong>{safeFooterApp}</strong> &bull; Created &amp; Developed By <strong>{safeCreatedBy}</strong></div>
              <div style=""font-size:11px;color:#7D837F;"">&copy; {safeYear} {safeBrand}. Please do not reply directly to this message.</div>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>";

            using var message = new MailMessage
            {
                From = new MailAddress(_settings.FromEmail, senderName),
                Subject = $"{displayBrand} — Your Password Reset Code"
            };
            message.AlternateViews.Add(AlternateView.CreateAlternateViewFromString(plainText, System.Text.Encoding.UTF8, "text/plain"));
            message.AlternateViews.Add(AlternateView.CreateAlternateViewFromString(htmlBody, System.Text.Encoding.UTF8, "text/html"));
            message.To.Add(new MailAddress(toEmail, recipientName));

            using var smtp = new SmtpClient(_settings.SmtpHost, _settings.SmtpPort)
            {
                DeliveryMethod = SmtpDeliveryMethod.Network,
                UseDefaultCredentials = false,
                EnableSsl = _settings.EnableSsl,
                Timeout = Math.Max(5, _settings.TimeoutSeconds) * 1000
            };

            if (!string.IsNullOrWhiteSpace(_settings.Username))
            {
                smtp.Credentials = new NetworkCredential(_settings.Username, _settings.Password);
            }

            await smtp.SendMailAsync(message, cancellationToken).ConfigureAwait(false);
            _logger.LogInformation("Password reset OTP email dispatched via SMTP to {MaskedEmail}.", MockEmailSender.MaskEmail(toEmail));
            return true;
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            _logger.LogError(ex, "SMTP password reset email dispatch failed for {MaskedEmail}.", MockEmailSender.MaskEmail(toEmail));
            return false;
        }
    }
}

