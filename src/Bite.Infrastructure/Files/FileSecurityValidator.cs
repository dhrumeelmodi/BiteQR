using Bite.Application.Interfaces;
using Bite.Shared.Utilities;

namespace Bite.Infrastructure.Files;

/// <summary>
/// Validates uploaded food images using allowlisted extensions, size limits, and magic-byte signatures.
/// </summary>
public sealed class FileSecurityValidator : IFileSecurityValidator
{
    public async Task<(bool IsValid, string? ErrorMessage)> ValidateImageAsync(
        Stream fileStream,
        string originalFileName,
        long fileLength,
        long maxBytes,
        CancellationToken cancellationToken = default)
    {
        if (fileLength <= 0)
        {
            return (false, "Uploaded image file is empty.");
        }

        if (fileLength > maxBytes)
        {
            return (false, $"Image size exceeds the maximum allowed limit of {maxBytes / (1024 * 1024)} MB.");
        }

        if (string.IsNullOrWhiteSpace(originalFileName) || originalFileName.Contains("..") || !SafeFileNameHelper.IsAllowedImageExtension(originalFileName))
        {
            return (false, "Only JPG, JPEG, PNG, and WEBP image files are permitted.");
        }

        var header = new byte[12];
        var originalPos = fileStream.CanSeek ? fileStream.Position : 0;
        var bytesRead = await fileStream.ReadAsync(header.AsMemory(0, header.Length), cancellationToken).ConfigureAwait(false);
        if (fileStream.CanSeek)
        {
            fileStream.Position = originalPos;
        }

        if (bytesRead < 4)
        {
            return (false, "Uploaded file header is invalid.");
        }

        var ext = Path.GetExtension(originalFileName).ToLowerInvariant();
        var validSignature = ext switch
        {
            ".jpg" or ".jpeg" => header[0] == 0xFF && header[1] == 0xD8 && header[2] == 0xFF,
            ".png" => bytesRead >= 8 && header[0] == 0x89 && header[1] == 0x50 && header[2] == 0x4E && header[3] == 0x47
                      && header[4] == 0x0D && header[5] == 0x0A && header[6] == 0x1A && header[7] == 0x0A,
            ".webp" => bytesRead >= 12 && header[0] == 'R' && header[1] == 'I' && header[2] == 'F' && header[3] == 'F'
                       && header[8] == 'W' && header[9] == 'E' && header[10] == 'B' && header[11] == 'P',
            _ => false
        };

        return validSignature
            ? (true, null)
            : (false, "File content does not match the declared image type.");
    }

    public async Task<(bool IsValid, string? ErrorMessage)> ValidateVideoAsync(
        Stream fileStream,
        string originalFileName,
        long fileLength,
        long maxBytes,
        CancellationToken cancellationToken = default)
    {
        if (fileLength <= 0)
        {
            return (false, "Uploaded video file is empty.");
        }

        if (fileLength > maxBytes)
        {
            return (false, $"Video size exceeds the maximum allowed limit of {maxBytes / (1024 * 1024)} MB.");
        }

        if (string.IsNullOrWhiteSpace(originalFileName) || originalFileName.Contains("..") || !SafeFileNameHelper.IsAllowedVideoExtension(originalFileName))
        {
            return (false, "Only MP4 and WEBM video files are permitted.");
        }

        var header = new byte[12];
        var originalPos = fileStream.CanSeek ? fileStream.Position : 0;
        var bytesRead = await fileStream.ReadAsync(header.AsMemory(0, header.Length), cancellationToken).ConfigureAwait(false);
        if (fileStream.CanSeek)
        {
            fileStream.Position = originalPos;
        }

        if (bytesRead < 8)
        {
            return (false, "Uploaded video header is invalid.");
        }

        var ext = Path.GetExtension(originalFileName).ToLowerInvariant();
        var validSignature = ext switch
        {
            // ISO BMFF / MP4: bytes 4..7 are ASCII "ftyp"
            ".mp4" => header[4] == 'f' && header[5] == 't' && header[6] == 'y' && header[7] == 'p',
            // WebM / Matroska EBML header: 1A 45 DF A3
            ".webm" => header[0] == 0x1A && header[1] == 0x45 && header[2] == 0xDF && header[3] == 0xA3,
            _ => false
        };

        return validSignature
            ? (true, null)
            : (false, "File content does not match the declared video format (MP4/WEBM).");
    }
}

