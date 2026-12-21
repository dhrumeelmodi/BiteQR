using System.Data;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using MySqlConnector;
using Bite.Application.Interfaces;
using Bite.Shared.Options;

namespace Bite.API.Data;

/// <summary>
/// THE ONLY application-level class permitted to create MySqlConnection, MySqlCommand,
/// MySqlDataReader, or MySqlTransaction instances.
/// Enforces stored-procedure-only execution (CommandType.StoredProcedure), async I/O,
/// CancellationToken propagation, connection disposal, command timeouts, and safe logging.
/// </summary>
public sealed class SecureDatabaseExecutor : IDatabaseExecutor
{
    private readonly string _connectionString;
    private readonly int _commandTimeoutSeconds;
    private readonly ILogger<SecureDatabaseExecutor> _logger;

    public SecureDatabaseExecutor(
        IConfiguration configuration,
        IOptions<ApiSettings> apiSettings,
        ILogger<SecureDatabaseExecutor> logger)
    {
        _connectionString = configuration.GetConnectionString("DefaultConnection")
            ?? throw new InvalidOperationException("Database connection string 'ConnectionStrings:DefaultConnection' is not configured.");
        _commandTimeoutSeconds = apiSettings.Value.CommandTimeoutSeconds > 0 ? apiSettings.Value.CommandTimeoutSeconds : 30;
        _logger = logger;
    }

    public async Task<DbNonQueryResult> ExecuteNonQueryAsync(
        string storedProcedure,
        IReadOnlyList<DbParam>? parameters = null,
        CancellationToken cancellationToken = default)
    {
        ValidateStoredProcedureName(storedProcedure);
        try
        {
            await using var connection = new MySqlConnection(_connectionString);
            await connection.OpenAsync(cancellationToken).ConfigureAwait(false);
            await using var command = CreateCommand(connection, null, storedProcedure, parameters);
            var affected = await command.ExecuteNonQueryAsync(cancellationToken).ConfigureAwait(false);
            return new DbNonQueryResult
            {
                AffectedRows = affected,
                OutputParameters = ExtractOutputParameters(command)
            };
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            _logger.LogError(ex, "Stored procedure non-query failed: {Procedure}", storedProcedure);
            throw;
        }
    }

    public async Task<T?> ExecuteScalarAsync<T>(
        string storedProcedure,
        IReadOnlyList<DbParam>? parameters = null,
        CancellationToken cancellationToken = default)
    {
        ValidateStoredProcedureName(storedProcedure);
        try
        {
            await using var connection = new MySqlConnection(_connectionString);
            await connection.OpenAsync(cancellationToken).ConfigureAwait(false);
            await using var command = CreateCommand(connection, null, storedProcedure, parameters);
            var result = await command.ExecuteScalarAsync(cancellationToken).ConfigureAwait(false);
            return ConvertScalar<T>(result);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            _logger.LogError(ex, "Stored procedure scalar failed: {Procedure}", storedProcedure);
            throw;
        }
    }

    public async Task<DbResultSet> ExecuteReaderAsync(
        string storedProcedure,
        IReadOnlyList<DbParam>? parameters = null,
        CancellationToken cancellationToken = default)
    {
        var sets = await ExecuteMultipleResultSetsAsync(storedProcedure, parameters, cancellationToken).ConfigureAwait(false);
        return sets.Count > 0 ? sets[0] : new DbResultSet();
    }

    public async Task<List<DbResultSet>> ExecuteMultipleResultSetsAsync(
        string storedProcedure,
        IReadOnlyList<DbParam>? parameters = null,
        CancellationToken cancellationToken = default)
    {
        ValidateStoredProcedureName(storedProcedure);
        try
        {
            await using var connection = new MySqlConnection(_connectionString);
            await connection.OpenAsync(cancellationToken).ConfigureAwait(false);
            await using var command = CreateCommand(connection, null, storedProcedure, parameters);
            await using var reader = await command.ExecuteReaderAsync(cancellationToken).ConfigureAwait(false);
            return await ReadAllResultSetsAsync(reader, cancellationToken).ConfigureAwait(false);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            _logger.LogError(ex, "Stored procedure reader failed: {Procedure}", storedProcedure);
            throw;
        }
    }

    public async Task<T> ExecuteTransactionAsync<T>(
        Func<IDbTransactionContext, Task<T>> operation,
        IsolationLevel isolationLevel = IsolationLevel.ReadCommitted,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(operation);

        await using var connection = new MySqlConnection(_connectionString);
        await connection.OpenAsync(cancellationToken).ConfigureAwait(false);
        await using var transaction = await connection.BeginTransactionAsync(isolationLevel, cancellationToken).ConfigureAwait(false);

        try
        {
            var txContext = new TransactionContext(connection, transaction, _commandTimeoutSeconds);
            var result = await operation(txContext).ConfigureAwait(false);
            await transaction.CommitAsync(cancellationToken).ConfigureAwait(false);
            return result;
        }
        catch (Exception ex)
        {
            try
            {
                await transaction.RollbackAsync(CancellationToken.None).ConfigureAwait(false);
            }
            catch (Exception rollbackEx)
            {
                _logger.LogError(rollbackEx, "Failed to roll back database transaction cleanly.");
            }

            if (ex is not OperationCanceledException)
            {
                _logger.LogError(ex, "Database transaction failed and was rolled back.");
            }

            throw;
        }
    }

    private MySqlCommand CreateCommand(
        MySqlConnection connection,
        MySqlTransaction? transaction,
        string storedProcedure,
        IReadOnlyList<DbParam>? parameters)
    {
        var command = new MySqlCommand(storedProcedure, connection, transaction)
        {
            CommandType = CommandType.StoredProcedure,
            CommandTimeout = _commandTimeoutSeconds
        };

        if (parameters is not null)
        {
            foreach (var p in parameters)
            {
                var mysqlParam = new MySqlParameter
                {
                    ParameterName = p.Name,
                    Direction = p.Direction,
                    Value = p.Direction == ParameterDirection.Output ? DBNull.Value : (p.Value ?? DBNull.Value)
                };

                if (p.DbType.HasValue)
                {
                    mysqlParam.DbType = p.DbType.Value;
                }

                if (p.Size.HasValue)
                {
                    mysqlParam.Size = p.Size.Value;
                }

                command.Parameters.Add(mysqlParam);
            }
        }

        return command;
    }

    private static Dictionary<string, object?> ExtractOutputParameters(MySqlCommand command)
    {
        var dict = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase);
        foreach (MySqlParameter param in command.Parameters)
        {
            if (param.Direction is ParameterDirection.Output or ParameterDirection.InputOutput or ParameterDirection.ReturnValue)
            {
                dict[param.ParameterName] = param.Value == DBNull.Value ? null : param.Value;
            }
        }

        return dict;
    }

    private static async Task<List<DbResultSet>> ReadAllResultSetsAsync(MySqlDataReader reader, CancellationToken cancellationToken)
    {
        var results = new List<DbResultSet>();
        do
        {
            var set = new DbResultSet();
            var fieldCount = reader.FieldCount;
            if (fieldCount > 0)
            {
                var columnNames = new string[fieldCount];
                for (var i = 0; i < fieldCount; i++)
                {
                    columnNames[i] = reader.GetName(i);
                }

                while (await reader.ReadAsync(cancellationToken).ConfigureAwait(false))
                {
                    var row = new Dictionary<string, object?>(fieldCount, StringComparer.OrdinalIgnoreCase);
                    for (var i = 0; i < fieldCount; i++)
                    {
                        var val = reader.IsDBNull(i) ? null : reader.GetValue(i);
                        row[columnNames[i]] = val;
                    }

                    set.Rows.Add(row);
                }
            }

            results.Add(set);
        }
        while (await reader.NextResultAsync(cancellationToken).ConfigureAwait(false));

        return results;
    }

    private static T? ConvertScalar<T>(object? value)
    {
        if (value is null || value is DBNull)
        {
            return default;
        }

        var targetType = Nullable.GetUnderlyingType(typeof(T)) ?? typeof(T);
        return (T)Convert.ChangeType(value, targetType);
    }

    private static void ValidateStoredProcedureName(string name)
    {
        if (string.IsNullOrWhiteSpace(name))
        {
            throw new ArgumentException("Stored procedure name is required.", nameof(name));
        }

        // Guard against accidental inline SQL being passed
        if (name.Contains(' ') || name.Contains(';') || !name.StartsWith("sp_", StringComparison.OrdinalIgnoreCase))
        {
            throw new InvalidOperationException($"Only approved stored procedure names starting with 'sp_' are permitted. Rejected: '{name}'.");
        }
    }

    private sealed class TransactionContext : IDbTransactionContext
    {
        private readonly MySqlConnection _connection;
        private readonly MySqlTransaction _transaction;
        private readonly int _timeoutSeconds;

        public TransactionContext(MySqlConnection connection, MySqlTransaction transaction, int timeoutSeconds)
        {
            _connection = connection;
            _transaction = transaction;
            _timeoutSeconds = timeoutSeconds;
        }

        public async Task<DbNonQueryResult> ExecuteNonQueryAsync(
            string storedProcedure,
            IReadOnlyList<DbParam>? parameters = null,
            CancellationToken cancellationToken = default)
        {
            ValidateStoredProcedureName(storedProcedure);
            await using var command = BuildCmd(storedProcedure, parameters);
            var affected = await command.ExecuteNonQueryAsync(cancellationToken).ConfigureAwait(false);
            return new DbNonQueryResult
            {
                AffectedRows = affected,
                OutputParameters = ExtractOutputParameters(command)
            };
        }

        public async Task<T?> ExecuteScalarAsync<T>(
            string storedProcedure,
            IReadOnlyList<DbParam>? parameters = null,
            CancellationToken cancellationToken = default)
        {
            ValidateStoredProcedureName(storedProcedure);
            await using var command = BuildCmd(storedProcedure, parameters);
            var result = await command.ExecuteScalarAsync(cancellationToken).ConfigureAwait(false);
            return ConvertScalar<T>(result);
        }

        public async Task<List<DbResultSet>> ExecuteResultSetsAsync(
            string storedProcedure,
            IReadOnlyList<DbParam>? parameters = null,
            CancellationToken cancellationToken = default)
        {
            ValidateStoredProcedureName(storedProcedure);
            await using var command = BuildCmd(storedProcedure, parameters);
            await using var reader = await command.ExecuteReaderAsync(cancellationToken).ConfigureAwait(false);
            return await ReadAllResultSetsAsync(reader, cancellationToken).ConfigureAwait(false);
        }

        private MySqlCommand BuildCmd(string storedProcedure, IReadOnlyList<DbParam>? parameters)
        {
            var command = new MySqlCommand(storedProcedure, _connection, _transaction)
            {
                CommandType = CommandType.StoredProcedure,
                CommandTimeout = _timeoutSeconds
            };

            if (parameters is not null)
            {
                foreach (var p in parameters)
                {
                    var mp = new MySqlParameter
                    {
                        ParameterName = p.Name,
                        Direction = p.Direction,
                        Value = p.Direction == ParameterDirection.Output ? DBNull.Value : (p.Value ?? DBNull.Value)
                    };
                    if (p.DbType.HasValue) mp.DbType = p.DbType.Value;
                    if (p.Size.HasValue) mp.Size = p.Size.Value;
                    command.Parameters.Add(mp);
                }
            }

            return command;
        }
    }
}

