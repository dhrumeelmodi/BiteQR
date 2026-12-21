using System.Text.Json;

namespace Bite.Web.Helpers;

public static class SessionExtensions
{
    private static readonly JsonSerializerOptions JsonOptions = new() { PropertyNamingPolicy = JsonNamingPolicy.CamelCase };

    public static void SetJson<T>(this ISession session, string key, T value) =>
        session.SetString(key, JsonSerializer.Serialize(value, JsonOptions));

    public static T? GetJson<T>(this ISession session, string key)
    {
        var raw = session.GetString(key);
        return string.IsNullOrWhiteSpace(raw) ? default : JsonSerializer.Deserialize<T>(raw, JsonOptions);
    }
}

