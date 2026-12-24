using System.Text;
using ClosedXML.Excel;
using QuestPDF.Fluent;
using QuestPDF.Helpers;
using QuestPDF.Infrastructure;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Shared.Utilities;

namespace Bite.Infrastructure.Exports;

/// <summary>
/// Generates CSV, Excel (.xlsx via ClosedXML), and PDF (via QuestPDF Community) report exports.
/// </summary>
public sealed class ReportExportService : IReportExportService
{
    static ReportExportService()
    {
        QuestPDF.Settings.License = LicenseType.Community;
    }

    public byte[] ExportToCsv(TabularReportDto report, string? restaurantName = null, string? footerBrand = null)
    {
        var sb = new StringBuilder();
        var topTitle = string.IsNullOrWhiteSpace(restaurantName) ? report.ReportTitle : $"{restaurantName} - {report.ReportTitle}";
        var bottomBrand = string.IsNullOrWhiteSpace(footerBrand) ? "Bite • Developed and Designed By Catalyst Creators" : footerBrand;
        sb.AppendLine($"# {EscapeCsv(topTitle)}");
        sb.AppendLine($"# Period: {EscapeCsv(report.PeriodDescription)} | Generated (IST): {TimeZoneHelper.FormatIst(report.GeneratedAtUtc)}");
        sb.AppendLine(string.Join(',', report.Columns.Select(EscapeCsv)));

        foreach (var row in report.Rows)
        {
            sb.AppendLine(string.Join(',', row.Select(EscapeCsv)));
        }

        if (report.Summary.Count > 0)
        {
            sb.AppendLine();
            sb.AppendLine("Summary Metric,Value");
            foreach (var kv in report.Summary)
            {
                sb.AppendLine($"{EscapeCsv(kv.Key)},{EscapeCsv(kv.Value)}");
            }
        }

        sb.AppendLine();
        sb.AppendLine($"# Powered by {EscapeCsv(bottomBrand)}");

        return Encoding.UTF8.GetPreamble().Concat(Encoding.UTF8.GetBytes(sb.ToString())).ToArray();
    }

    public byte[] ExportToExcel(TabularReportDto report, string? restaurantName = null, string? footerBrand = null)
    {
        using var workbook = new XLWorkbook();
        var sheet = workbook.Worksheets.Add("Report");
        var topTitle = string.IsNullOrWhiteSpace(restaurantName) ? report.ReportTitle : $"{restaurantName} — {report.ReportTitle}";
        var bottomBrand = string.IsNullOrWhiteSpace(footerBrand) ? "Bite • Developed and Designed By Catalyst Creators" : footerBrand;

        sheet.Cell(1, 1).Value = topTitle;
        sheet.Cell(1, 1).Style.Font.Bold = true;
        sheet.Cell(1, 1).Style.Font.FontSize = 14;
        sheet.Range(1, 1, 1, Math.Max(1, report.Columns.Count)).Merge();

        sheet.Cell(2, 1).Value = $"Period: {report.PeriodDescription} | Generated (IST): {TimeZoneHelper.ToIst(report.GeneratedAtUtc):dd MMM yyyy, hh:mm tt}";
        sheet.Cell(2, 1).Style.Font.Italic = true;
        sheet.Cell(2, 1).Style.Font.FontColor = XLColor.DarkGray;
        sheet.Range(2, 1, 2, Math.Max(1, report.Columns.Count)).Merge();

        const int headerRow = 4;
        for (var c = 0; c < report.Columns.Count; c++)
        {
            var cell = sheet.Cell(headerRow, c + 1);
            cell.Value = report.Columns[c];
            cell.Style.Font.Bold = true;
            cell.Style.Fill.BackgroundColor = XLColor.FromHtml("#0F766E");
            cell.Style.Font.FontColor = XLColor.White;
            cell.Style.Border.OutsideBorder = XLBorderStyleValues.Thin;
        }

        var rowIdx = headerRow + 1;
        foreach (var row in report.Rows)
        {
            for (var c = 0; c < report.Columns.Count; c++)
            {
                var cell = sheet.Cell(rowIdx, c + 1);
                var raw = c < row.Count ? row[c] : string.Empty;
                // Prevent Excel formula injection
                if (!string.IsNullOrEmpty(raw) && (raw[0] == '=' || raw[0] == '+' || raw[0] == '-' || raw[0] == '@'))
                {
                    raw = "'" + raw;
                }
                cell.Value = raw;
                cell.Style.Border.OutsideBorder = XLBorderStyleValues.Thin;
            }
            rowIdx++;
        }

        if (report.Summary.Count > 0)
        {
            rowIdx += 1;
            sheet.Cell(rowIdx, 1).Value = "Summary";
            sheet.Cell(rowIdx, 1).Style.Font.Bold = true;
            rowIdx++;
            foreach (var kv in report.Summary)
            {
                sheet.Cell(rowIdx, 1).Value = kv.Key;
                sheet.Cell(rowIdx, 1).Style.Font.Bold = true;
                sheet.Cell(rowIdx, 2).Value = kv.Value;
                rowIdx++;
            }
        }

        rowIdx += 1;
        sheet.Cell(rowIdx, 1).Value = $"Powered by {bottomBrand}";
        sheet.Cell(rowIdx, 1).Style.Font.Italic = true;
        sheet.Cell(rowIdx, 1).Style.Font.FontColor = XLColor.DarkGray;
        sheet.Range(rowIdx, 1, rowIdx, Math.Max(1, report.Columns.Count)).Merge();

        sheet.Columns().AdjustToContents();

        using var ms = new MemoryStream();
        workbook.SaveAs(ms);
        return ms.ToArray();
    }

    public byte[] ExportToPdf(TabularReportDto report, string restaurantName, string? footerBrand = null)
    {
        var bottomBrand = string.IsNullOrWhiteSpace(footerBrand) ? "Bite • Developed and Designed By Catalyst Creators" : footerBrand;
        return Document.Create(container =>
        {
            container.Page(page =>
            {
                page.Size(report.Columns.Count > 7 ? PageSizes.A4.Landscape() : PageSizes.A4);
                page.Margin(24);
                page.DefaultTextStyle(x => x.FontSize(9).FontColor(Colors.Grey.Darken4));

                page.Header().Column(col =>
                {
                    col.Item().Row(row =>
                    {
                        row.RelativeItem().Column(c =>
                        {
                            c.Item().Text(restaurantName).Bold().FontSize(14).FontColor("#0F766E");
                            c.Item().Text(report.ReportTitle).SemiBold().FontSize(12);
                            c.Item().Text($"Period: {report.PeriodDescription}").FontSize(8.5f).FontColor(Colors.Grey.Darken1);
                        });
                        row.ConstantItem(170).AlignRight().Text($"Generated (IST):\n{TimeZoneHelper.ToIst(report.GeneratedAtUtc):dd MMM yyyy, hh:mm tt}").FontSize(8).FontColor(Colors.Grey.Darken1);
                    });
                    col.Item().PaddingVertical(6).LineHorizontal(1).LineColor("#0F766E");
                });

                page.Content().PaddingVertical(8).Column(col =>
                {
                    if (report.Summary.Count > 0)
                    {
                        col.Item().PaddingBottom(10).Background("#F0FDFA").Border(1).BorderColor("#CCFBF1").Padding(8)
                            .Row(row =>
                            {
                                foreach (var kv in report.Summary.Take(6))
                                {
                                    row.RelativeItem().Column(item =>
                                    {
                                        item.Item().Text(kv.Key).FontSize(7.5f).FontColor(Colors.Grey.Darken2);
                                        item.Item().Text(kv.Value).Bold().FontSize(9.5f).FontColor("#0F766E");
                                    });
                                }
                            });
                    }

                    if (report.Rows.Count == 0)
                    {
                        col.Item().PaddingVertical(20).AlignCenter().Text("No records found for the selected period.").Italic().FontColor(Colors.Grey.Medium);
                    }
                    else
                    {
                        col.Item().Table(table =>
                        {
                            table.ColumnsDefinition(cols =>
                            {
                                for (var i = 0; i < report.Columns.Count; i++)
                                {
                                    cols.RelativeColumn();
                                }
                            });

                            table.Header(header =>
                            {
                                foreach (var colName in report.Columns)
                                {
                                    header.Cell().Background("#0F766E").Padding(5)
                                        .Text(colName).Bold().FontSize(8).FontColor(Colors.White);
                                }
                            });

                            for (var r = 0; r < report.Rows.Count; r++)
                            {
                                var bg = r % 2 == 0 ? "#FFFFFF" : "#F8FAFC";
                                var row = report.Rows[r];
                                for (var c = 0; c < report.Columns.Count; c++)
                                {
                                    var val = c < row.Count ? row[c] : string.Empty;
                                    table.Cell().Background(bg).BorderBottom(0.5f).BorderColor("#E2E8F0").Padding(4)
                                        .Text(val).FontSize(8);
                                }
                            }
                        });
                    }
                });

                page.Footer().Row(row =>
                {
                    row.RelativeItem().AlignLeft().Text($"Powered by {bottomBrand}").FontSize(8).FontColor(Colors.Grey.Darken1);
                    row.RelativeItem().AlignRight().Text(x =>
                    {
                        x.Span("Page ").FontSize(8).FontColor(Colors.Grey.Darken1);
                        x.CurrentPageNumber().FontSize(8).FontColor(Colors.Grey.Darken1);
                        x.Span(" of ").FontSize(8).FontColor(Colors.Grey.Darken1);
                        x.TotalPages().FontSize(8).FontColor(Colors.Grey.Darken1);
                    });
                });
            });
        }).GeneratePdf();
    }

    private static string EscapeCsv(string? value)
    {
        var s = value ?? string.Empty;
        // Neutralize spreadsheet formula injection
        if (s.Length > 0 && (s[0] == '=' || s[0] == '+' || s[0] == '-' || s[0] == '@'))
        {
            s = "'" + s;
        }
        return s.Contains(',') || s.Contains('"') || s.Contains('\n') || s.Contains('\r')
            ? "\"" + s.Replace("\"", "\"\"") + "\""
            : s;
    }
}

