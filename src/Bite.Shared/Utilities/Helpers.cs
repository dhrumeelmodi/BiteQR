using System.Globalization;
using System.Security.Cryptography;
using System.Text.RegularExpressions;

namespace Bite.Shared.Utilities;

public static partial class ValidationPatterns
{
    [GeneratedRegex(@"^[6-9]\d{9}$", RegexOptions.Compiled)]
    public static partial Regex IndianMobileRegex();

    [GeneratedRegex(@"^\d{10,15}$", RegexOptions.Compiled)]
    public static partial Regex GeneralMobileRegex();

    [GeneratedRegex(@"^[^@\s]+@[^@\s]+\.[^@\s]+$", RegexOptions.Compiled | RegexOptions.IgnoreCase)]
    public static partial Regex EmailRegex();

    [GeneratedRegex(@"^[A-Za-z0-9][A-Za-z0-9\s\.\-']{1,99}$", RegexOptions.Compiled)]
    public static partial Regex PersonNameRegex();

    [GeneratedRegex(@"^\d{4,8}$", RegexOptions.Compiled)]
    public static partial Regex OtpRegex();

    [GeneratedRegex(@"^[A-Za-z0-9\-_]{1,20}$", RegexOptions.Compiled)]
    public static partial Regex TableNumberRegex();

    [GeneratedRegex(@"^ORD-\d{8}-[A-Z0-9]{6}$", RegexOptions.Compiled)]
    public static partial Regex OrderNumberRegex();
}

public static class MobileNormalizer
{
    public static string Normalize(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw))
        {
            return string.Empty;
        }

        var digits = new string(raw.Where(char.IsDigit).ToArray());
        // Strip leading country code 91 for standard 12-digit Indian mobile numbers
        if (digits.Length == 12 && digits.StartsWith("91", StringComparison.Ordinal))
        {
            digits = digits[2..];
        }
        else if (digits.Length == 11 && digits.StartsWith('0'))
        {
            digits = digits[1..];
        }

        return digits;
    }

    public static bool IsValid(string? normalized) =>
        !string.IsNullOrWhiteSpace(normalized) && ValidationPatterns.GeneralMobileRegex().IsMatch(normalized);

    public static string Mask(string? mobile)
    {
        if (string.IsNullOrWhiteSpace(mobile) || mobile.Length < 4)
        {
            return "****";
        }

        return new string('*', mobile.Length - 4) + mobile[^4..];
    }
}

public static class CurrencyHelper
{
    public static decimal RoundMoney(decimal value) =>
        Math.Round(value, 2, MidpointRounding.AwayFromZero);

    public static string Format(decimal amount, string symbol = "₹") =>
        string.Format(CultureInfo.InvariantCulture, "{0}{1:N2}", symbol, RoundMoney(amount));
}

public static class SafeFileNameHelper
{
    private static readonly HashSet<string> AllowedImageExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".jpg", ".jpeg", ".png", ".webp"
    };

    private static readonly HashSet<string> AllowedVideoExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".mp4", ".webm"
    };

    public static bool IsAllowedImageExtension(string fileName)
    {
        var ext = Path.GetExtension(fileName);
        return !string.IsNullOrWhiteSpace(ext) && AllowedImageExtensions.Contains(ext);
    }

    public static bool IsAllowedVideoExtension(string fileName)
    {
        var ext = Path.GetExtension(fileName);
        return !string.IsNullOrWhiteSpace(ext) && AllowedVideoExtensions.Contains(ext);
    }

    public static string GenerateSafeImageFileName(string originalFileName)
    {
        var ext = Path.GetExtension(originalFileName).ToLowerInvariant();
        if (!AllowedImageExtensions.Contains(ext))
        {
            throw new InvalidOperationException("Unsupported image file extension.");
        }

        var randomHex = Convert.ToHexString(RandomNumberGenerator.GetBytes(12)).ToLowerInvariant();
        return $"item_{DateTime.UtcNow:yyyyMMdd}_{randomHex}{ext}";
    }

    public static string GenerateSafeVideoFileName(string originalFileName)
    {
        var ext = Path.GetExtension(originalFileName).ToLowerInvariant();
        if (!AllowedVideoExtensions.Contains(ext))
        {
            throw new InvalidOperationException("Unsupported video file extension.");
        }

        var randomHex = Convert.ToHexString(RandomNumberGenerator.GetBytes(12)).ToLowerInvariant();
        return $"vid_{DateTime.UtcNow:yyyyMMdd}_{randomHex}{ext}";
    }
}

public static class PasswordPolicyValidator
{
    public static (bool IsValid, string? ErrorMessage) Validate(string? password)
    {
        if (string.IsNullOrWhiteSpace(password) || password.Length < 8)
            return (false, "Password must be at least 8 characters long.");
        if (password.Length > 128)
            return (false, "Password must not exceed 128 characters.");
        if (!password.Any(char.IsUpper))
            return (false, "Password must contain at least one uppercase letter.");
        if (!password.Any(char.IsLower))
            return (false, "Password must contain at least one lowercase letter.");
        if (!password.Any(char.IsDigit))
            return (false, "Password must contain at least one digit.");
        if (!password.Any(ch => !char.IsLetterOrDigit(ch)))
            return (false, "Password must contain at least one special character.");
        return (true, null);
    }
}

public static class TimeZoneHelper
{
    private static readonly TimeZoneInfo IstZone = ResolveIstZone();

    public static DateTime NowIst => TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow, IstZone);

    public static DateTime ToIst(DateTime utc)
    {
        var dt = utc.Kind == DateTimeKind.Utc ? utc : DateTime.SpecifyKind(utc, DateTimeKind.Utc);
        return TimeZoneInfo.ConvertTimeFromUtc(dt, IstZone);
    }

    public static string FormatIst(DateTime utc, string format = "dd MMM yyyy, hh:mm tt") =>
        ToIst(utc).ToString(format, CultureInfo.InvariantCulture);

    public static (DateTime StartUtc, DateTime EndUtc) GetIstDayBoundsUtc(DateTime? istDate = null)
    {
        var dayStartIst = (istDate ?? NowIst).Date;
        var startUtc = TimeZoneInfo.ConvertTimeToUtc(DateTime.SpecifyKind(dayStartIst, DateTimeKind.Unspecified), IstZone);
        var endUtc = startUtc.AddDays(1);
        return (startUtc, endUtc);
    }

    private static TimeZoneInfo ResolveIstZone()
    {
        try
        {
            return TimeZoneInfo.FindSystemTimeZoneById(
                OperatingSystem.IsWindows() ? "India Standard Time" : "Asia/Kolkata");
        }
        catch
        {
            return TimeZoneInfo.CreateCustomTimeZone("IST", TimeSpan.FromMinutes(330), "India Standard Time", "IST");
        }
    }
}

public static class OrderNumberGenerator
{
    private const string Alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

    public static string Generate(string prefix = "ORD")
    {
        var cleanPrefix = string.IsNullOrWhiteSpace(prefix) ? "ORD" : prefix.Trim().ToUpperInvariant();
        var datePart = TimeZoneHelper.NowIst.ToString("yyyyMMdd", CultureInfo.InvariantCulture);
        Span<byte> bytes = stackalloc byte[6];
        RandomNumberGenerator.Fill(bytes);
        Span<char> suffix = stackalloc char[6];
        for (var i = 0; i < 6; i++)
        {
            suffix[i] = Alphabet[bytes[i] % Alphabet.Length];
        }

        return $"{cleanPrefix}-{datePart}-{new string(suffix)}";
    }
}

