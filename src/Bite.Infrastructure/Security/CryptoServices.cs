using System.Security.Cryptography;
using System.Text;
using Microsoft.Extensions.Options;
using Bite.Application.Interfaces;
using Bite.Shared.Options;

namespace Bite.Infrastructure.Security;

/// <summary>
/// Versioned PBKDF2-HMAC-SHA512 password hashing (OWASP recommended 210,000 iterations).
/// Format: PBKDF2$SHA512$210000$&lt;base64-salt&gt;$&lt;base64-hash&gt;
/// </summary>
public sealed class PasswordHasher : IPasswordHasher
{
    private const string Prefix = "PBKDF2";
    private const string Algorithm = "SHA512";
    private const int SaltSizeBytes = 16;
    private const int HashSizeBytes = 32;
    private const int DefaultIterations = 210_000;

    public string Hash(string password)
    {
        if (string.IsNullOrEmpty(password))
        {
            throw new ArgumentException("Password must not be empty.", nameof(password));
        }

        var salt = RandomNumberGenerator.GetBytes(SaltSizeBytes);
        var hash = Rfc2898DeriveBytes.Pbkdf2(
            Encoding.UTF8.GetBytes(password),
            salt,
            DefaultIterations,
            HashAlgorithmName.SHA512,
            HashSizeBytes);

        return string.Join('$', Prefix, Algorithm, DefaultIterations, Convert.ToBase64String(salt), Convert.ToBase64String(hash));
    }

    public bool Verify(string password, string storedHash)
    {
        if (string.IsNullOrEmpty(password) || string.IsNullOrEmpty(storedHash))
        {
            return false;
        }

        if (!TryParse(storedHash, out var iterations, out var salt, out var expectedHash))
        {
            return false;
        }

        var actualHash = Rfc2898DeriveBytes.Pbkdf2(
            Encoding.UTF8.GetBytes(password),
            salt,
            iterations,
            HashAlgorithmName.SHA512,
            expectedHash.Length);

        return CryptographicOperations.FixedTimeEquals(actualHash, expectedHash);
    }

    public bool NeedsRehash(string storedHash)
    {
        if (!TryParse(storedHash, out var iterations, out _, out var hash))
        {
            return true;
        }

        return iterations < DefaultIterations || hash.Length < HashSizeBytes;
    }

    private static bool TryParse(string value, out int iterations, out byte[] salt, out byte[] hash)
    {
        iterations = 0;
        salt = [];
        hash = [];
        var parts = value.Split('$');
        if (parts.Length != 5
            || !string.Equals(parts[0], Prefix, StringComparison.Ordinal)
            || !string.Equals(parts[1], Algorithm, StringComparison.Ordinal)
            || !int.TryParse(parts[2], out iterations) || iterations < 10_000)
        {
            return false;
        }

        try
        {
            salt = Convert.FromBase64String(parts[3]);
            hash = Convert.FromBase64String(parts[4]);
            return salt.Length >= 8 && hash.Length >= 16;
        }
        catch (FormatException)
        {
            return false;
        }
    }
}

/// <summary>
/// Authenticated AES-256-GCM encryption utility for service payloads and stored tokens.
/// Wire format: v1.&lt;nonce-b64&gt;.&lt;tag-b64&gt;.&lt;ciphertext-b64&gt;
/// </summary>
public sealed class AesGcmProtector : IAesGcmProtector
{
    private const int NonceSize = 12;
    private const int TagSize = 16;
    private readonly byte[]? _key;

    public AesGcmProtector(IOptions<EncryptionSettings> settings)
    {
        var raw = settings.Value.PayloadEncryptionKeyBase64;
        if (!string.IsNullOrWhiteSpace(raw))
        {
            var bytes = Convert.FromBase64String(raw);
            if (bytes.Length != 32)
            {
                throw new InvalidOperationException("EncryptionSettings:PayloadEncryptionKeyBase64 must decode to exactly 32 bytes (256-bit key).");
            }
            _key = bytes;
        }
    }

    public bool IsConfigured => _key is not null;

    public string Encrypt(string plaintext)
    {
        if (_key is null)
        {
            throw new InvalidOperationException("AES-256-GCM encryption key is not configured.");
        }

        var plainBytes = Encoding.UTF8.GetBytes(plaintext);
        var nonce = RandomNumberGenerator.GetBytes(NonceSize);
        var cipher = new byte[plainBytes.Length];
        var tag = new byte[TagSize];

        using var aes = new AesGcm(_key, TagSize);
        aes.Encrypt(nonce, plainBytes, cipher, tag);

        return $"v1.{Convert.ToBase64String(nonce)}.{Convert.ToBase64String(tag)}.{Convert.ToBase64String(cipher)}";
    }

    public string Decrypt(string cipherPayload)
    {
        if (_key is null)
        {
            throw new InvalidOperationException("AES-256-GCM encryption key is not configured.");
        }

        var parts = cipherPayload.Split('.');
        if (parts.Length != 4 || parts[0] != "v1")
        {
            throw new CryptographicException("Invalid encrypted payload format.");
        }

        var nonce = Convert.FromBase64String(parts[1]);
        var tag = Convert.FromBase64String(parts[2]);
        var cipher = Convert.FromBase64String(parts[3]);
        var plain = new byte[cipher.Length];

        using var aes = new AesGcm(_key, TagSize);
        aes.Decrypt(nonce, cipher, tag, plain);
        return Encoding.UTF8.GetString(plain);
    }
}

/// <summary>
/// HMAC-SHA512 message signing and constant-time verification helper.
/// </summary>
public sealed class HmacSigner : IHmacSigner
{
    public string ComputeSignature(string key, string canonicalMessage)
    {
        ArgumentException.ThrowIfNullOrEmpty(key);
        using var hmac = new HMACSHA512(Encoding.UTF8.GetBytes(key));
        var hash = hmac.ComputeHash(Encoding.UTF8.GetBytes(canonicalMessage));
        return Convert.ToBase64String(hash);
    }

    public bool VerifySignature(string key, string canonicalMessage, string providedSignature)
    {
        if (string.IsNullOrEmpty(key) || string.IsNullOrEmpty(providedSignature))
        {
            return false;
        }

        try
        {
            var expectedBytes = Convert.FromBase64String(ComputeSignature(key, canonicalMessage));
            var providedBytes = Convert.FromBase64String(providedSignature);
            return CryptographicOperations.FixedTimeEquals(expectedBytes, providedBytes);
        }
        catch (FormatException)
        {
            return false;
        }
    }

    public string ComputeSha256Hex(string data)
    {
        var bytes = SHA256.HashData(Encoding.UTF8.GetBytes(data ?? string.Empty));
        return Convert.ToHexString(bytes).ToLowerInvariant();
    }
}

/// <summary>
/// Generates and verifies tamper-proof URL-safe HMAC-SHA512 signed table QR tokens.
/// Plain token format: &lt;base64url(r.t.v.nonce)&gt;.&lt;base64url(hmac-sha512-trunc32)&gt;
/// </summary>
public sealed class QrTokenService : IQrTokenService
{
    private readonly EncryptionSettings _settings;
    private readonly IAesGcmProtector _protector;

    public QrTokenService(IOptions<EncryptionSettings> settings, IAesGcmProtector protector)
    {
        _settings = settings.Value;
        _protector = protector;
    }

    public (string PlainToken, string TokenHash, string Nonce, string EncryptedToken) CreateSignedToken(int restaurantId, int tableId, int nextVersion)
    {
        if (string.IsNullOrWhiteSpace(_settings.QrSigningKey) || _settings.QrSigningKey.Length < 32)
        {
            throw new InvalidOperationException("EncryptionSettings:QrSigningKey must be configured with at least 32 characters.");
        }

        var nonce = Base64UrlEncode(RandomNumberGenerator.GetBytes(16));
        var payload = $"{restaurantId}.{tableId}.{nextVersion}.{nonce}";
        var encodedPayload = Base64UrlEncode(Encoding.UTF8.GetBytes(payload));
        var sigBytes = ComputeQrSignature(encodedPayload);
        var encodedSig = Base64UrlEncode(sigBytes);

        var plainToken = $"{encodedPayload}.{encodedSig}";
        var tokenHash = HashToken(plainToken);
        var encryptedToken = _protector.IsConfigured ? _protector.Encrypt(plainToken) : plainToken;

        return (plainToken, tokenHash, nonce, encryptedToken);
    }

    public bool TryVerifyTokenFormat(string rawToken, out int restaurantId, out int tableId, out int version, out string nonce)
    {
        restaurantId = 0;
        tableId = 0;
        version = 0;
        nonce = string.Empty;

        if (string.IsNullOrWhiteSpace(rawToken) || string.IsNullOrWhiteSpace(_settings.QrSigningKey))
        {
            return false;
        }

        var parts = rawToken.Split('.');
        if (parts.Length != 2)
        {
            return false;
        }

        byte[] providedSig;
        try
        {
            providedSig = Base64UrlDecode(parts[1]);
        }
        catch (FormatException)
        {
            return false;
        }

        var expectedSig = ComputeQrSignature(parts[0]);
        if (!CryptographicOperations.FixedTimeEquals(expectedSig, providedSig))
        {
            return false;
        }

        try
        {
            var payload = Encoding.UTF8.GetString(Base64UrlDecode(parts[0]));
            var fields = payload.Split('.');
            if (fields.Length != 4)
            {
                return false;
            }

            if (!int.TryParse(fields[0], out restaurantId) || restaurantId <= 0) return false;
            if (!int.TryParse(fields[1], out tableId) || tableId <= 0) return false;
            if (!int.TryParse(fields[2], out version) || version <= 0) return false;
            nonce = fields[3];
            return !string.IsNullOrWhiteSpace(nonce);
        }
        catch
        {
            return false;
        }
    }

    public string HashToken(string rawToken)
    {
        var bytes = SHA512.HashData(Encoding.UTF8.GetBytes(rawToken));
        return Convert.ToHexString(bytes).ToLowerInvariant();
    }

    public string DecryptStoredToken(string encryptedToken)
    {
        if (string.IsNullOrWhiteSpace(encryptedToken))
        {
            return string.Empty;
        }

        if (encryptedToken.StartsWith("v1.", StringComparison.Ordinal) && _protector.IsConfigured)
        {
            try
            {
                return _protector.Decrypt(encryptedToken);
            }
            catch (CryptographicException)
            {
                // Encryption key was rotated or ciphertext is unreadable; caller treats as needing QR regeneration.
                return string.Empty;
            }
        }

        return encryptedToken;
    }

    private byte[] ComputeQrSignature(string encodedPayload)
    {
        using var hmac = new HMACSHA512(Encoding.UTF8.GetBytes(_settings.QrSigningKey));
        var full = hmac.ComputeHash(Encoding.UTF8.GetBytes(encodedPayload));
        // 32 bytes (256-bit security) keeps QR URL compact for reliable phone scanning
        return full[..32];
    }

    private static string Base64UrlEncode(byte[] bytes) =>
        Convert.ToBase64String(bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_');

    private static byte[] Base64UrlDecode(string input)
    {
        var padded = input.Replace('-', '+').Replace('_', '/');
        switch (padded.Length % 4)
        {
            case 2: padded += "=="; break;
            case 3: padded += "="; break;
        }
        return Convert.FromBase64String(padded);
    }
}

