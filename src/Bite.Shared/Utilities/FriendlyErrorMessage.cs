using System.Text.Json;

namespace Bite.Shared.Utilities;

/// <summary>
/// Translates technical exceptions and HTTP status codes into clear, polite,
/// human-readable messages suitable for end users (never exposing raw SQL,
/// stack traces, class names, or mechanical error strings).
/// </summary>
public static class FriendlyErrorMessage
{
    public static string ForException(Exception? exception)
    {
        if (exception is null)
        {
            return "Something went wrong on our side. Please try again in a moment.";
        }

        var ex = UnwrapUseful(exception);
        var typeName = ex.GetType().Name;
        var raw = ex.Message ?? string.Empty;

        // Database / MySQL errors (checked by type name + safe message cues so Bite.Shared stays DB-provider agnostic)
        if (typeName.Contains("MySql", StringComparison.OrdinalIgnoreCase)
            || typeName.Contains("DbException", StringComparison.OrdinalIgnoreCase)
            || typeName.Contains("SqlException", StringComparison.OrdinalIgnoreCase))
        {
            if (ContainsAny(raw, "Duplicate entry", "UNIQUE constraint", "duplicate key"))
                return "This entry already exists. Please use a different value and try again.";
            if (ContainsAny(raw, "foreign key constraint", "Cannot delete or update a parent row"))
                return "This record is linked to existing orders or data, so it cannot be changed or removed right now.";
            if (ContainsAny(raw, "Check constraint", "CHK_"))
                return "Some details you entered don't match the required format. Please check and try again.";
            if (ContainsAny(raw, "Data too long", "truncated"))
                return "One of the fields is a bit too long. Please shorten your text and try again.";
            if (ContainsAny(raw, "Unable to connect", "Connection refused", "Access denied", "timeout", "Deadlock", "Lock wait"))
                return "We're having trouble saving or loading your data right now. Please wait a moment and try again.";
            return "We couldn't complete that change in our system right now. Please try again in a moment.";
        }

        return ex switch
        {
            UnauthorizedAccessException => "You don't have permission to perform this action. Please sign in again if needed.",
            OperationCanceledException or TimeoutException => "That took longer than expected. Please check your connection and try again.",
            HttpRequestException => "We couldn't reach our ordering service right now. Please try again in a few seconds.",
            FileNotFoundException or DirectoryNotFoundException => "We couldn't find the requested file. Please refresh the page and try again.",
            IOException => "We couldn't read or save that file right now. Please try again.",
            JsonException or FormatException => "Some information sent was not in the right format. Please review your details and try again.",
            ArgumentException => "Some required details look invalid or missing. Please double-check and try again.",
            InvalidOperationException => "This action can't be completed right now. Please refresh the page and try again.",
            _ => "Something went wrong while completing your request. Please try again in a moment."
        };
    }

    public static string ForHttpStatus(int statusCode) => statusCode switch
    {
        400 => "Please check the information you entered and try again.",
        401 => "Your session has expired. Please sign in again to continue.",
        403 => "You don't have permission to perform this action.",
        404 => "We couldn't find what you were looking for. It may have been removed or moved.",
        408 => "The request took too long. Please try again.",
        409 => "This change conflicts with existing data. Please refresh and try again.",
        413 => "The file you tried to upload is too large. Please choose a smaller file.",
        429 => "Too many requests right now. Please wait a few seconds and try again.",
        502 or 503 or 504 => "Our ordering service is temporarily busy. Please try again in a moment.",
        _ => "Something went wrong on our side. Please try again in a moment."
    };

    private static Exception UnwrapUseful(Exception ex)
    {
        var current = ex;
        while (current is AggregateException agg && agg.InnerExceptions.Count == 1)
        {
            current = agg.InnerExceptions[0];
        }
        return current.InnerException is not null
               && (current.GetType().Name.Contains("TargetInvocation", StringComparison.OrdinalIgnoreCase)
                   || current.Message.Contains("One or more errors", StringComparison.OrdinalIgnoreCase))
            ? current.InnerException
            : current;
    }

    private static bool ContainsAny(string text, params string[] cues)
    {
        foreach (var cue in cues)
        {
            if (text.Contains(cue, StringComparison.OrdinalIgnoreCase))
                return true;
        }
        return false;
    }
}

