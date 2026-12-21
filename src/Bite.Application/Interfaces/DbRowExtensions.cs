using System.Globalization;

namespace Bite.Application.Interfaces;

/// <summary>
/// Safe row mapping helpers for <see cref="DbResultSet"/> dictionaries.
/// </summary>
public static class DbRowExtensions
{
    public static int GetInt32(this Dictionary<string, object?> row, string key, int defaultValue = 0) =>
        TryGet(row, key, out var v) ? Convert.ToInt32(v, CultureInfo.InvariantCulture) : defaultValue;

    public static int? GetNullableInt32(this Dictionary<string, object?> row, string key) =>
        TryGet(row, key, out var v) ? Convert.ToInt32(v, CultureInfo.InvariantCulture) : null;

    public static long GetInt64(this Dictionary<string, object?> row, string key, long defaultValue = 0) =>
        TryGet(row, key, out var v) ? Convert.ToInt64(v, CultureInfo.InvariantCulture) : defaultValue;

    public static byte GetByte(this Dictionary<string, object?> row, string key, byte defaultValue = 0) =>
        TryGet(row, key, out var v) ? Convert.ToByte(v, CultureInfo.InvariantCulture) : defaultValue;

    public static bool GetBoolean(this Dictionary<string, object?> row, string key, bool defaultValue = false) =>
        TryGet(row, key, out var v) ? Convert.ToInt32(v, CultureInfo.InvariantCulture) != 0 : defaultValue;

    public static decimal GetDecimal(this Dictionary<string, object?> row, string key, decimal defaultValue = 0m) =>
        TryGet(row, key, out var v) ? Convert.ToDecimal(v, CultureInfo.InvariantCulture) : defaultValue;

    public static string GetString(this Dictionary<string, object?> row, string key, string defaultValue = "") =>
        TryGet(row, key, out var v) ? Convert.ToString(v, CultureInfo.InvariantCulture) ?? defaultValue : defaultValue;

    public static string? GetNullableString(this Dictionary<string, object?> row, string key) =>
        TryGet(row, key, out var v) ? Convert.ToString(v, CultureInfo.InvariantCulture) : null;

    public static DateTime GetDateTime(this Dictionary<string, object?> row, string key) =>
        TryGet(row, key, out var v)
            ? DateTime.SpecifyKind(Convert.ToDateTime(v, CultureInfo.InvariantCulture), DateTimeKind.Utc)
            : DateTime.MinValue;

    public static DateTime? GetNullableDateTime(this Dictionary<string, object?> row, string key) =>
        TryGet(row, key, out var v)
            ? DateTime.SpecifyKind(Convert.ToDateTime(v, CultureInfo.InvariantCulture), DateTimeKind.Utc)
            : null;

    private static bool TryGet(Dictionary<string, object?> row, string key, out object value)
    {
        if (row.TryGetValue(key, out var raw) && raw is not null && raw is not DBNull)
        {
            value = raw;
            return true;
        }

        // Fallback case-insensitive lookup
        foreach (var pair in row)
        {
            if (string.Equals(pair.Key, key, StringComparison.OrdinalIgnoreCase) && pair.Value is not null && pair.Value is not DBNull)
            {
                value = pair.Value;
                return true;
            }
        }

        value = null!;
        return false;
    }
}

