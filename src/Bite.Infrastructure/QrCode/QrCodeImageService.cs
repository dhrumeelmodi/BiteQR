using System.Buffers.Binary;
using System.IO.Compression;
using System.Text;
using Bite.Application.Interfaces;

namespace Bite.Infrastructure.QrCode;

/// <summary>
/// Generates ISO/IEC 18004 QR code PNG images (Byte mode, ECC Level L) using pure .NET
/// (zero third-party image library dependencies, zero license restrictions, 100% offline).
/// </summary>
public sealed class QrCodeImageService : IQrCodeImageService
{
    private const int EcLevelL = 1;
    private const int G15 = 0x537;
    private const int G18 = 0x1F25;
    private const int G15Mask = 0x5412;

    private static readonly int[] ExpTable = BuildExpTable();
    private static readonly int[] LogTable = BuildLogTable(ExpTable);

    private static readonly int[][] PatternPositionTable =
    [
        [],
        [6, 18], [6, 22], [6, 26], [6, 30], [6, 34],
        [6, 22, 38], [6, 24, 42], [6, 26, 46], [6, 28, 50], [6, 30, 54],
        [6, 32, 58], [6, 34, 62], [6, 26, 46, 66], [6, 26, 48, 70]
    ];

    private static readonly int[][] LevelLRsBlocks =
    [
        [1, 26, 19],
        [1, 44, 34],
        [1, 70, 55],
        [1, 100, 80],
        [1, 134, 108],
        [2, 86, 68],
        [2, 98, 78],
        [2, 121, 97],
        [2, 146, 116],
        [2, 86, 68, 2, 87, 69],
        [4, 101, 81],
        [2, 116, 92, 2, 117, 93],
        [4, 133, 107],
        [3, 145, 115, 1, 146, 116],
        [5, 109, 87, 1, 110, 88]
    ];

    public byte[] GeneratePng(string payloadUrl, int targetPixels = 360)
    {
        const int quietZoneModules = 4;
        var matrix = BuildMatrix(payloadUrl);
        var moduleCount = matrix.GetLength(0);
        var totalModules = moduleCount + (quietZoneModules * 2);
        var scale = Math.Max(2, targetPixels / totalModules);
        var size = totalModules * scale;

        // Build raw PNG scanlines (filter byte 0 + RGB pixels per row)
        var rowStride = 1 + (size * 3);
        var raw = new byte[rowStride * size];
        Array.Fill(raw, (byte)255); // White background

        for (var y = 0; y < size; y++)
        {
            raw[y * rowStride] = 0; // PNG filter type: None
        }

        const byte darkR = 15, darkG = 26, darkB = 24; // #0F1A18 ultra-high-contrast near-black on white
        for (var r = 0; r < moduleCount; r++)
        {
            for (var c = 0; c < moduleCount; c++)
            {
                if (!matrix[r, c]) continue;
                var startY = (r + quietZoneModules) * scale;
                var startX = (c + quietZoneModules) * scale;
                for (var dy = 0; dy < scale; dy++)
                {
                    var rowBase = (startY + dy) * rowStride + 1;
                    for (var dx = 0; dx < scale; dx++)
                    {
                        var idx = rowBase + ((startX + dx) * 3);
                        raw[idx] = darkR;
                        raw[idx + 1] = darkG;
                        raw[idx + 2] = darkB;
                    }
                }
            }
        }

        return EncodeRgbPng(size, size, raw);
    }

    private static byte[] EncodeRgbPng(int width, int height, byte[] rawScanlines)
    {
        using var ms = new MemoryStream();
        // PNG signature
        ms.Write([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);

        // IHDR
        Span<byte> ihdr = stackalloc byte[13];
        BinaryPrimitives.WriteInt32BigEndian(ihdr[..4], width);
        BinaryPrimitives.WriteInt32BigEndian(ihdr[4..8], height);
        ihdr[8] = 8; // Bit depth
        ihdr[9] = 2; // Color type: Truecolor RGB
        ihdr[10] = 0; // Compression
        ihdr[11] = 0; // Filter
        ihdr[12] = 0; // Interlace
        WritePngChunk(ms, "IHDR"u8, ihdr);

        // IDAT (ZLib-compressed scanlines)
        byte[] compressed;
        using (var compMs = new MemoryStream())
        {
            using (var zlib = new ZLibStream(compMs, CompressionLevel.Optimal, leaveOpen: true))
            {
                zlib.Write(rawScanlines, 0, rawScanlines.Length);
            }
            compressed = compMs.ToArray();
        }
        WritePngChunk(ms, "IDAT"u8, compressed);

        // IEND
        WritePngChunk(ms, "IEND"u8, []);
        return ms.ToArray();
    }

    private static void WritePngChunk(Stream stream, ReadOnlySpan<byte> chunkType, ReadOnlySpan<byte> data)
    {
        Span<byte> lenBuf = stackalloc byte[4];
        BinaryPrimitives.WriteInt32BigEndian(lenBuf, data.Length);
        stream.Write(lenBuf);
        stream.Write(chunkType);
        stream.Write(data);

        var crc = ComputeCrc32(chunkType, data);
        BinaryPrimitives.WriteUInt32BigEndian(lenBuf, crc);
        stream.Write(lenBuf);
    }

    private static uint ComputeCrc32(ReadOnlySpan<byte> a, ReadOnlySpan<byte> b)
    {
        uint crc = 0xFFFF_FFFF;
        crc = UpdateCrc(crc, a);
        crc = UpdateCrc(crc, b);
        return crc ^ 0xFFFF_FFFF;
    }

    private static uint UpdateCrc(uint crc, ReadOnlySpan<byte> bytes)
    {
        foreach (var bt in bytes)
        {
            crc ^= bt;
            for (var i = 0; i < 8; i++)
            {
                crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xEDB8_8320 : crc >> 1;
            }
        }
        return crc;
    }

    public string GeneratePngDataUri(string payloadUrl, int targetPixels = 360) =>
        "data:image/png;base64," + Convert.ToBase64String(GeneratePng(payloadUrl, targetPixels));

    public static bool[,] BuildMatrix(string text)
    {
        if (string.IsNullOrEmpty(text))
            throw new ArgumentException("QR payload must not be empty.", nameof(text));

        var payloadBytes = Encoding.UTF8.GetBytes(text);
        var version = SelectVersion(payloadBytes.Length);
        var blocks = GetRsBlocks(version);
        var encodedData = EncodeData(version, payloadBytes, blocks);

        var bestMask = 0;
        var bestPenalty = int.MaxValue;
        for (var mask = 0; mask < 8; mask++)
        {
            var candidate = RenderCandidate(version, encodedData, mask, isTest: true);
            var penalty = CalculateLostPoint(candidate);
            if (penalty < bestPenalty)
            {
                bestPenalty = penalty;
                bestMask = mask;
            }
        }

        return RenderCandidate(version, encodedData, bestMask, isTest: false);
    }

    private static int SelectVersion(int byteLength)
    {
        for (var version = 1; version <= LevelLRsBlocks.Length; version++)
        {
            var totalDataBytes = 0;
            var spec = LevelLRsBlocks[version - 1];
            for (var i = 0; i < spec.Length; i += 3) totalDataBytes += spec[i] * spec[i + 2];
            var lenBits = version < 10 ? 8 : 16;
            if (4 + lenBits + (byteLength * 8) <= totalDataBytes * 8) return version;
        }
        throw new InvalidOperationException($"QR payload too long ({byteLength} bytes).");
    }

    private static List<(int TotalCount, int DataCount)> GetRsBlocks(int version)
    {
        var spec = LevelLRsBlocks[version - 1];
        var result = new List<(int, int)>();
        for (var i = 0; i < spec.Length; i += 3)
            for (var c = 0; c < spec[i]; c++)
                result.Add((spec[i + 1], spec[i + 2]));
        return result;
    }

    private static byte[] EncodeData(int version, byte[] payloadBytes, List<(int TotalCount, int DataCount)> rsBlocks)
    {
        var totalDataCount = rsBlocks.Sum(b => b.DataCount);
        var totalDataBits = totalDataCount * 8;
        var bitBuffer = new List<bool>(totalDataBits);

        AppendBits(bitBuffer, 4, 4);
        AppendBits(bitBuffer, payloadBytes.Length, version < 10 ? 8 : 16);
        foreach (var b in payloadBytes) AppendBits(bitBuffer, b, 8);
        for (var i = 0; i < 4 && bitBuffer.Count < totalDataBits; i++) bitBuffer.Add(false);
        while (bitBuffer.Count % 8 != 0) bitBuffer.Add(false);

        var dataBytes = new List<byte>(totalDataCount);
        for (var i = 0; i < bitBuffer.Count; i += 8)
        {
            byte val = 0;
            for (var bit = 0; bit < 8; bit++)
                if (bitBuffer[i + bit]) val |= (byte)(1 << (7 - bit));
            dataBytes.Add(val);
        }

        var usePad0 = true;
        while (dataBytes.Count < totalDataCount)
        {
            dataBytes.Add(usePad0 ? (byte)0xEC : (byte)0x11);
            usePad0 = !usePad0;
        }

        var dcData = new byte[rsBlocks.Count][];
        var ecData = new byte[rsBlocks.Count][];
        int maxDc = 0, maxEc = 0, offset = 0;
        var dataArr = dataBytes.ToArray();

        for (var r = 0; r < rsBlocks.Count; r++)
        {
            var (totalCount, dcCount) = rsBlocks[r];
            var ecCount = totalCount - dcCount;
            maxDc = Math.Max(maxDc, dcCount);
            maxEc = Math.Max(maxEc, ecCount);
            dcData[r] = new byte[dcCount];
            Array.Copy(dataArr, offset, dcData[r], 0, dcCount);
            offset += dcCount;

            var ecPoly = GetErrorCorrectPolynomial(ecCount);
            var rawPoly = new int[dcCount + ecCount];
            for (var i = 0; i < dcCount; i++) rawPoly[i] = dcData[r][i];
            var remainder = PolyMod(rawPoly, ecPoly);
            ecData[r] = new byte[ecCount];
            for (var i = 0; i < ecCount; i++)
            {
                var modIdx = i + remainder.Length - ecCount;
                ecData[r][i] = modIdx >= 0 ? (byte)remainder[modIdx] : (byte)0;
            }
        }

        var interleaved = new byte[rsBlocks.Sum(b => b.TotalCount)];
        var outIndex = 0;
        for (var i = 0; i < maxDc; i++)
            for (var r = 0; r < rsBlocks.Count; r++)
                if (i < dcData[r].Length) interleaved[outIndex++] = dcData[r][i];
        for (var i = 0; i < maxEc; i++)
            for (var r = 0; r < rsBlocks.Count; r++)
                if (i < ecData[r].Length) interleaved[outIndex++] = ecData[r][i];

        return interleaved;
    }

    private static bool[,] RenderCandidate(int version, byte[] data, int maskPattern, bool isTest)
    {
        var count = (version * 4) + 17;
        var modules = new bool?[count, count];
        SetupProbePattern(modules, count, 0, 0);
        SetupProbePattern(modules, count, count - 7, 0);
        SetupProbePattern(modules, count, 0, count - 7);
        SetupAlignmentPatterns(modules, version);
        SetupTimingPattern(modules, count);
        SetupTypeInfo(modules, count, maskPattern, isTest);
        if (version >= 7) SetupVersionInfo(modules, count, version, isTest);
        MapData(modules, count, data, maskPattern);

        var result = new bool[count, count];
        for (var r = 0; r < count; r++)
            for (var c = 0; c < count; c++)
                result[r, c] = modules[r, c] == true;
        return result;
    }

    private static void SetupProbePattern(bool?[,] modules, int count, int row, int col)
    {
        for (var r = -1; r <= 7; r++)
        {
            if (row + r < 0 || row + r >= count) continue;
            for (var c = -1; c <= 7; c++)
            {
                if (col + c < 0 || col + c >= count) continue;
                modules[row + r, col + c] =
                    (r >= 0 && r <= 6 && (c == 0 || c == 6)) ||
                    (c >= 0 && c <= 6 && (r == 0 || r == 6)) ||
                    (r >= 2 && r <= 4 && c >= 2 && c <= 4);
            }
        }
    }

    private static void SetupAlignmentPatterns(bool?[,] modules, int version)
    {
        var pos = PatternPositionTable[version - 1];
        for (var i = 0; i < pos.Length; i++)
            for (var j = 0; j < pos.Length; j++)
            {
                var row = pos[i];
                var col = pos[j];
                if (modules[row, col] != null) continue;
                for (var r = -2; r <= 2; r++)
                    for (var c = -2; c <= 2; c++)
                        modules[row + r, col + c] = Math.Abs(r) == 2 || Math.Abs(c) == 2 || (r == 0 && c == 0);
            }
    }

    private static void SetupTimingPattern(bool?[,] modules, int count)
    {
        for (var i = 8; i < count - 8; i++)
        {
            modules[i, 6] ??= (i % 2 == 0);
            modules[6, i] ??= (i % 2 == 0);
        }
    }

    private static void SetupTypeInfo(bool?[,] modules, int count, int maskPattern, bool isTest)
    {
        var bits = GetBchTypeInfo((EcLevelL << 3) | maskPattern);
        for (var i = 0; i < 15; i++)
        {
            var mod = !isTest && ((bits >> i) & 1) == 1;
            if (i < 6) modules[i, 8] = mod;
            else if (i < 8) modules[i + 1, 8] = mod;
            else modules[count - 15 + i, 8] = mod;

            if (i < 8) modules[8, count - i - 1] = mod;
            else if (i < 9) modules[8, 15 - i] = mod;
            else modules[8, 15 - i - 1] = mod;
        }
        modules[count - 8, 8] = !isTest;
    }

    private static void SetupVersionInfo(bool?[,] modules, int count, int version, bool isTest)
    {
        var bits = GetBchTypeNumber(version);
        for (var i = 0; i < 18; i++)
        {
            var mod = !isTest && ((bits >> i) & 1) == 1;
            modules[i / 3, (i % 3) + count - 11] = mod;
            modules[(i % 3) + count - 11, i / 3] = mod;
        }
    }

    private static void MapData(bool?[,] modules, int count, byte[] data, int maskPattern)
    {
        var inc = -1;
        var row = count - 1;
        var bitIndex = 7;
        var byteIndex = 0;
        for (var col = count - 1; col > 0; col -= 2)
        {
            if (col == 6) col--;
            while (true)
            {
                for (var c = 0; c < 2; c++)
                {
                    if (modules[row, col - c] == null)
                    {
                        var dark = byteIndex < data.Length && (((data[byteIndex] >> bitIndex) & 1) == 1);
                        if (GetMask(maskPattern, row, col - c)) dark = !dark;
                        modules[row, col - c] = dark;
                        bitIndex--;
                        if (bitIndex == -1) { byteIndex++; bitIndex = 7; }
                    }
                }
                row += inc;
                if (row < 0 || row >= count) { row -= inc; inc = -inc; break; }
            }
        }
    }

    private static bool GetMask(int mask, int i, int j) => mask switch
    {
        0 => (i + j) % 2 == 0,
        1 => i % 2 == 0,
        2 => j % 3 == 0,
        3 => (i + j) % 3 == 0,
        4 => ((i / 2) + (j / 3)) % 2 == 0,
        5 => ((i * j) % 2) + ((i * j) % 3) == 0,
        6 => (((i * j) % 2) + ((i * j) % 3)) % 2 == 0,
        7 => (((i * j) % 3) + ((i + j) % 2)) % 2 == 0,
        _ => throw new ArgumentOutOfRangeException(nameof(mask))
    };

    private static int GetBchTypeInfo(int data)
    {
        var d = data << 10;
        while (GetBchDigit(d) - GetBchDigit(G15) >= 0) d ^= G15 << (GetBchDigit(d) - GetBchDigit(G15));
        return ((data << 10) | d) ^ G15Mask;
    }

    private static int GetBchTypeNumber(int data)
    {
        var d = data << 12;
        while (GetBchDigit(d) - GetBchDigit(G18) >= 0) d ^= G18 << (GetBchDigit(d) - GetBchDigit(G18));
        return (data << 12) | d;
    }

    private static int GetBchDigit(int data)
    {
        var digit = 0;
        while (data != 0) { digit++; data = (int)((uint)data >> 1); }
        return digit;
    }

    private static int[] GetErrorCorrectPolynomial(int ecLength)
    {
        var poly = new[] { 1 };
        for (var i = 0; i < ecLength; i++) poly = PolyMultiply(poly, [1, GExp(i)]);
        return poly;
    }

    private static int[] PolyMultiply(int[] a, int[] b)
    {
        var num = new int[a.Length + b.Length - 1];
        for (var i = 0; i < a.Length; i++)
            for (var j = 0; j < b.Length; j++)
                if (a[i] != 0 && b[j] != 0) num[i + j] ^= GExp(GLog(a[i]) + GLog(b[j]));
        return num;
    }

    private static int[] PolyMod(int[] dividend, int[] divisor)
    {
        var current = (int[])dividend.Clone();
        while (true)
        {
            var start = 0;
            while (start < current.Length && current[start] == 0) start++;
            if (current.Length - start < divisor.Length)
            {
                var trimmed = new int[current.Length - start];
                Array.Copy(current, start, trimmed, 0, trimmed.Length);
                return trimmed;
            }
            var ratio = GLog(current[start]) - GLog(divisor[0]);
            for (var i = 0; i < divisor.Length; i++)
                if (divisor[i] != 0) current[start + i] ^= GExp(GLog(divisor[i]) + ratio);
        }
    }

    private static int CalculateLostPoint(bool[,] m)
    {
        var count = m.GetLength(0);
        var lost = 0;
        for (var r = 0; r < count; r++)
            for (var c = 0; c < count; c++)
            {
                var same = 0;
                for (var dr = -1; dr <= 1; dr++)
                {
                    if (r + dr < 0 || r + dr >= count) continue;
                    for (var dc = -1; dc <= 1; dc++)
                    {
                        if (c + dc < 0 || c + dc >= count || (dr == 0 && dc == 0)) continue;
                        if (m[r, c] == m[r + dr, c + dc]) same++;
                    }
                }
                if (same > 5) lost += 3 + same - 5;
            }

        for (var r = 0; r < count - 1; r++)
            for (var c = 0; c < count - 1; c++)
            {
                var s = (m[r, c] ? 1 : 0) + (m[r + 1, c] ? 1 : 0) + (m[r, c + 1] ? 1 : 0) + (m[r + 1, c + 1] ? 1 : 0);
                if (s == 0 || s == 4) lost += 3;
            }

        var darkCount = 0;
        for (var r = 0; r < count; r++)
            for (var c = 0; c < count; c++)
                if (m[r, c]) darkCount++;

        var ratio = Math.Abs((100.0 * darkCount / count / count) - 50.0) / 5.0;
        return lost + (int)(ratio * 10);
    }

    private static void AppendBits(List<bool> buffer, int value, int length)
    {
        for (var i = 0; i < length; i++) buffer.Add(((value >> (length - i - 1)) & 1) == 1);
    }

    private static int GLog(int n) => n < 1 ? throw new ArgumentOutOfRangeException(nameof(n)) : LogTable[n];

    private static int GExp(int n)
    {
        while (n < 0) n += 255;
        while (n >= 256) n -= 255;
        return ExpTable[n];
    }

    private static int[] BuildExpTable()
    {
        var table = new int[256];
        for (var i = 0; i < 8; i++) table[i] = 1 << i;
        for (var i = 8; i < 256; i++) table[i] = table[i - 4] ^ table[i - 5] ^ table[i - 6] ^ table[i - 8];
        return table;
    }

    private static int[] BuildLogTable(int[] exp)
    {
        var table = new int[256];
        for (var i = 0; i < 255; i++) table[exp[i]] = i;
        return table;
    }
}
