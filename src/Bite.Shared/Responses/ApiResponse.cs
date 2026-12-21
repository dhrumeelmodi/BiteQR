namespace Bite.Shared.Responses;

/// <summary>
/// Standard API response envelope returned by every Web API and MVC AJAX endpoint.
/// </summary>
public class ApiResponse<T>
{
    public bool Success { get; set; }
    public string Message { get; set; } = string.Empty;
    public T? Data { get; set; }
    public List<string>? Errors { get; set; }
    public string? ErrorCode { get; set; }
    public string? CorrelationId { get; set; }

    public static ApiResponse<T> Ok(T data, string message = "Operation completed successfully.", string? correlationId = null) =>
        new()
        {
            Success = true,
            Message = message,
            Data = data,
            Errors = null,
            CorrelationId = correlationId
        };

    public static ApiResponse<T> Fail(string message, string? errorCode = null, List<string>? errors = null, string? correlationId = null) =>
        new()
        {
            Success = false,
            Message = message,
            Data = default,
            ErrorCode = errorCode,
            Errors = errors is { Count: > 0 } ? errors : null,
            CorrelationId = correlationId
        };
}

/// <summary>
/// Non-generic convenience wrapper for responses without typed payload data.
/// </summary>
public class ApiResponse : ApiResponse<object?>
{
    public static ApiResponse OkMessage(string message = "Operation completed successfully.", string? correlationId = null) =>
        new()
        {
            Success = true,
            Message = message,
            Data = null,
            Errors = null,
            CorrelationId = correlationId
        };

    public new static ApiResponse Fail(string message, string? errorCode = null, List<string>? errors = null, string? correlationId = null) =>
        new()
        {
            Success = false,
            Message = message,
            Data = null,
            ErrorCode = errorCode,
            Errors = errors is { Count: > 0 } ? errors : null,
            CorrelationId = correlationId
        };
}

