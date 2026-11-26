import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/reports/csv.dart';
import '../../core/reports/report_models.dart';
import '../../l10n/app_localizations.dart';
import '../export_dir.dart';
import 'report_labels.dart';

const _fontAsset = 'assets/fonts/NotoSansMyanmar-Regular.ttf';

String _title(AppLocalizations l, ReportResult r) => typeLabel(l, r.type);

String _period(ReportResult r) =>
    r.type == ReportType.stock ? r.range.to : '${r.range.from}  →  ${r.range.to}';

String _fileName(ReportResult r, String ext) =>
    '${r.type.name}_${r.range.from}_${r.range.to}.$ext';

Future<File> _exportFile(String name) => exportFile(name);

List<String> _header(AppLocalizations l, ReportResult r) => [for (final c in r.columns) colLabel(l, c)];

List<List<String>> _body(AppLocalizations l, ReportResult r) => [
      for (final row in r.rows) [for (final v in row) cellText(l, v)],
    ];

/// Writes the report as a CSV file and (on phones) opens the share sheet.
/// Returns the saved path.
Future<String> exportCsv(AppLocalizations l, ReportResult r) async {
  final f = await _exportFile(_fileName(r, 'csv'));
  await f.writeAsString(buildCsv(_header(l, r), _body(l, r)));
  if (isMobile) await Share.shareXFiles([XFile(f.path)]);
  return f.path;
}

class PdfOutput {
  final Uint8List bytes;
  final bool fontMissing;
  const PdfOutput(this.bytes, this.fontMissing);
}

Future<PdfOutput> buildPdf(AppLocalizations l, ReportResult r) async {
  pw.Font? font;
  try {
    font = pw.Font.ttf(await rootBundle.load(_fontAsset));
  } catch (_) {
    font = null; // font file not added yet: fall back to the built-in Latin font
  }
  final doc = pw.Document(
    theme: font == null ? null : pw.ThemeData.withFont(base: font, bold: font),
  );

  final cols = r.columns;
  pw.Widget cell(String s, {bool head = false, bool right = false}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: pw.Align(
          alignment: right ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
          child: pw.Text(s,
              style: pw.TextStyle(
                  fontSize: 9, fontWeight: head ? pw.FontWeight.bold : pw.FontWeight.normal)),
        ),
      );

  final header = _header(l, r);
  final rows = _body(l, r);

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.all(28),
    build: (ctx) => [
      pw.Text(_title(l, r), style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 2),
      pw.Text(_period(r), style: pw.TextStyle(fontSize: 10)),
      pw.SizedBox(height: 10),
      if (r.totals.isNotEmpty)
        pw.Wrap(spacing: 18, runSpacing: 4, children: [
          for (final t in r.totals)
            pw.Text('${colLabel(l, t.key)}: ${cellText(l, t.value is double ? t.value.toDouble() : t.value.toInt())}',
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
        ]),
      pw.SizedBox(height: 10),
      pw.Table(
        border: pw.TableBorder(
          horizontalInside: pw.BorderSide(color: PdfColors.grey400, width: 0.5),
          bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.5),
        ),
        children: [
          pw.TableRow(
            decoration: pw.BoxDecoration(color: PdfColors.grey200),
            children: [
              for (var i = 0; i < cols.length; i++)
                cell(header[i], head: true, right: cols[i].numeric),
            ],
          ),
          for (final row in rows)
            pw.TableRow(children: [
              for (var i = 0; i < cols.length; i++) cell(row[i], right: cols[i].numeric),
            ]),
        ],
      ),
    ],
  ));

  return PdfOutput(await doc.save(), font == null);
}

/// Saves the PDF and (on phones) opens the share sheet. Returns the saved path.
Future<String> exportPdf(AppLocalizations l, ReportResult r, PdfOutput pdf) async {
  final f = await _exportFile(_fileName(r, 'pdf'));
  await f.writeAsBytes(pdf.bytes);
  if (isMobile) await Share.shareXFiles([XFile(f.path)]);
  return f.path;
}

Future<void> printPdf(PdfOutput pdf, ReportResult r) async {
  await Printing.layoutPdf(
    name: _fileName(r, 'pdf'),
    onLayout: (_) async => pdf.bytes,
  );
}