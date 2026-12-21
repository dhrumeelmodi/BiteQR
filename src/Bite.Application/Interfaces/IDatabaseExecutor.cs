using System.Data;

namespace Bite.Application.Interfaces;

/// <summary>
/// Database-provider-neutral stored procedure parameter definition.
/// Keeps Application and Domain decoupled from MySqlConnector types.
/// </summary>
public sealed class DbParam
{
    public string Name { get; init; } = string.Empty;
    public object? Value { get; init; }
    public DbType? DbType { get; init; }
    public ParameterDirection Direction { get; init; } = ParameterDirection.Input;
    public int? Size { get; init; }

    public static DbParam In(string name, object? value, DbType? dbType = null) =>
        new() { Name = name, Value = value ?? DBNull.Value, DbType = dbType, Direction = ParameterDirection.Input };

    public static DbParam Out(string name, DbType dbType, int? size = null) =>
        new() { Name = name, DbType = dbType, Size = size, Direction = ParameterDirection.Output };
}

/// <summary>
/// Represents a single result-set read from a stored procedure without holding an open connection.
/// </summary>
public sealed class DbResultSet
{
    public List<Dictionary<string, object?>> Rows { get; } = [];

    public int Count => Rows.Count;
    public Dictionary<string, object?>? FirstOrDefault => Rows.Count > 0 ? Rows[0] : null;
}

/// <summary>
/// Result returned from a non-query stored procedure execution, including OUTPUT parameter values.
/// </summary>
public sealed class DbNonQueryResult
{
    public int AffectedRows { get; init; }
    public Dictionary<string, object?> OutputParameters { get; init; } = new(StringComparer.OrdinalIgnoreCase);

    public T GetOutput<T>(string parameterName)
    {
        if (!OutputParameters.TryGetValue(parameterName, out var val) || val is null || val is DBNull)
        {
            return default!;
        }

        var targetType = Nullable.GetUnderlyingType(typeof(T)) ?? typeof(T);
        return (T)Convert.ChangeType(val, targetType);
    }
}

/// <summary>
/// Transaction-scoped stored procedure executor used inside <see cref="IDatabaseExecutor.ExecuteTransactionAsync{T}"/>.
/// </summary>
public interface IDbTransactionContext
{
    Task<DbNonQueryResult> ExecuteNonQueryAsync(string storedProcedure, IReadOnlyList<DbParam>? parameters = null, CancellationToken cancellationToken = default);
    Task<T?> ExecuteScalarAsync<T>(string storedProcedure, IReadOnlyList<DbParam>? parameters = null, CancellationToken cancellationToken = default);
    Task<List<DbResultSet>> ExecuteResultSetsAsync(string storedProcedure, IReadOnlyList<DbParam>? parameters = null, CancellationToken cancellationToken = default);
}

/// <summary>
/// Abstraction implemented ONLY by Bite.API.Data.SecureDatabaseExecutor.
/// No other class may create database connections or commands.
/// </summary>
public interface IDatabaseExecutor
{
    Task<DbNonQueryResult> ExecuteNonQueryAsync(string storedProcedure, IReadOnlyList<DbParam>? parameters = null, CancellationToken cancellationToken = default);
    Task<T?> ExecuteScalarAsync<T>(string storedProcedure, IReadOnlyList<DbParam>? parameters = null, CancellationToken cancellationToken = default);
    Task<DbResultSet> ExecuteReaderAsync(string storedProcedure, IReadOnlyList<DbParam>? parameters = null, CancellationToken cancellationToken = default);
    Task<List<DbResultSet>> ExecuteMultipleResultSetsAsync(string storedProcedure, IReadOnlyList<DbParam>? parameters = null, CancellationToken cancellationToken = default);
    Task<T> ExecuteTransactionAsync<T>(Func<IDbTransactionContext, Task<T>> operation, IsolationLevel isolationLevel = IsolationLevel.ReadCommitted, CancellationToken cancellationToken = default);
}

