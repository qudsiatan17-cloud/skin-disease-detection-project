import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../l10n/app_strings.dart';
import '../models/scan_record.dart';
import 'history_store.dart';

/// Builds a one-page PDF summary of a scan to show a doctor, then opens the
/// phone's share sheet (WhatsApp, Gmail, Drive, print, save...).
///
/// The PDF is in English: the built-in PDF font has no Urdu letters.
class ReportPdf {
  static const _teal = PdfColor.fromInt(0xFF0E7C86);
  static const _ink = PdfColor.fromInt(0xFF15323A);
  static const _muted = PdfColor.fromInt(0xFF5F7B81);
  static const _classColors = {
    'BCC': PdfColor.fromInt(0xFFE8833A),
    'MEL': PdfColor.fromInt(0xFFD64545),
    'NEV': PdfColor.fromInt(0xFF2E9E6B),
  };

  static Future<void> share(ScanRecord r) async {
    final bytes = await build(r);
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'skin_scan_${r.id}.pdf',
    );
  }

  static Future<Uint8List> build(ScanRecord r) async {
    final photo = await HistoryStore.instance.photoOf(r);
    Uint8List? small;
    if (photo != null) {
      small = await Isolate.run(() => _resizeForPdf(photo));
    }

    final label = r.topLabel;
    final color = _classColors[label] ?? _teal;
    String en(String key) => _ascii(trLang(AppLanguage.en, key));

    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            // Header
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: const pw.BoxDecoration(
                color: _teal,
                borderRadius: pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Skin Lesion Checker - Scan Summary',
                      style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 4),
                  pw.Text('Date: ${formatDateTime(r.createdAt)}',
                      style: const pw.TextStyle(
                          color: PdfColors.white, fontSize: 11)),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // Photo + result
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (small != null)
                  pw.Container(
                    width: 170,
                    height: 170,
                    margin: const pw.EdgeInsets.only(right: 16),
                    child: pw.Image(pw.MemoryImage(small),
                        fit: pw.BoxFit.cover),
                  ),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Model result',
                          style: const pw.TextStyle(
                              color: _muted, fontSize: 11)),
                      pw.SizedBox(height: 4),
                      pw.Text(en('name_$label'),
                          style: pw.TextStyle(
                              color: color,
                              fontSize: 16,
                              fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(height: 4),
                      pw.Text(
                          'Confidence: ${(r.topScore * 100).toStringAsFixed(1)}%',
                          style: const pw.TextStyle(fontSize: 12)),
                      pw.SizedBox(height: 10),
                      pw.Text('Triage: ${en('triageLevel_$label')}',
                          style: pw.TextStyle(
                              color: color,
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(height: 4),
                      pw.Text(en('triage_$label'),
                          style: const pw.TextStyle(fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 18),

            // Scores
            pw.Text('Scores for all classes',
                style: pw.TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            for (var i = 0; i < r.labels.length; i++)
              _scoreRow(en('name_${r.labels[i]}'), r.scores[i],
                  _classColors[r.labels[i]] ?? _teal),
            pw.SizedBox(height: 14),

            // Care tips
            pw.Text('Care tips',
                style: pw.TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            for (var i = 1; i <= 4; i++)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 4),
                child: pw.Text('- ${en('tips_${label}_$i')}',
                    style: const pw.TextStyle(fontSize: 11)),
              ),
            pw.Spacer(),

            // Disclaimer
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFFFFF4E4),
                border: pw.Border.all(
                    color: const PdfColor.fromInt(0xFFE8963A)),
              ),
              child: pw.Text(en('disclaimerBody'),
                  style: const pw.TextStyle(fontSize: 10)),
            ),
            pw.SizedBox(height: 6),
            pw.Text(
                'Generated on the phone by an EfficientNetB0 model '
                '(classes: BCC, MEL, NEV).',
                style: const pw.TextStyle(color: _muted, fontSize: 9)),
          ],
        ),
      ),
    );
    return doc.save();
  }

  static pw.Widget _scoreRow(String name, double score, PdfColor color) {
    const barWidth = 220.0;
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Row(
        children: [
          pw.SizedBox(
              width: 190,
              child: pw.Text(name, style: const pw.TextStyle(fontSize: 11))),
          pw.Container(
            width: barWidth,
            height: 9,
            color: PdfColors.grey200,
            alignment: pw.Alignment.centerLeft,
            child: pw.Container(
              width: barWidth * score.clamp(0.0, 1.0),
              height: 9,
              color: color,
            ),
          ),
          pw.SizedBox(width: 8),
          pw.Text('${(score * 100).toStringAsFixed(1)}%',
              style: const pw.TextStyle(fontSize: 11)),
        ],
      ),
    );
  }

  /// The default PDF font only knows basic Latin letters.
  static String _ascii(String s) => s
      .replaceAll('—', '-')
      .replaceAll('–', '-')
      .replaceAll('×', 'x')
      .replaceAll('…', '...')
      .replaceAll('’', "'")
      .replaceAll(RegExp(r'[^\x20-\x7E]'), '');
}

/// Longest side 600 px, JPEG, so the PDF stays small.
Uint8List _resizeForPdf(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return bytes;
  final small = decoded.width >= decoded.height
      ? img.copyResize(decoded, width: 600)
      : img.copyResize(decoded, height: 600);
  return Uint8List.fromList(img.encodeJpg(small, quality: 80));
}
