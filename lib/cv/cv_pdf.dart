import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'cv_model.dart';

/// The printed CV. Real text, so it can be searched, copied and read by the
/// software that filters applications.
Future<Uint8List> buildCvPdf(CvValues values, String lang) async {
  Future<pw.Font> font(String name) async => pw.Font.ttf(await rootBundle.load('fonts/$name.ttf'));
  final regular = await font('FamiljenGrotesk-400');
  final bold = await font('FamiljenGrotesk-700');
  final spare = await font('NotoSans-Regular');

  const print = PdfColor.fromInt(0xFF14202B);
  const soft = PdfColor.fromInt(0xFF566573);
  const voice = PdfColor.fromInt(0xFF1D3F9E);
  const rail = 112.0;

  final name = cvName(values);
  final job = (values['profesion'] ?? '').trim();
  final contact = cvContact(values);

  final doc = pw.Document(
    title: name.isEmpty ? 'CV' : '$name, CV',
    author: name,
    subject: job,
    theme: pw.ThemeData.withFont(base: regular, bold: bold, fontFallback: [spare]).copyWith(
      defaultTextStyle: pw.TextStyle(
        font: regular,
        fontBold: bold,
        fontFallback: [spare],
        fontSize: 10.5,
        lineSpacing: 2.6,
        color: print,
      ),
    ),
  );
  final strong = pw.TextStyle(fontWeight: pw.FontWeight.bold);

  // Small rows instead of one tall block, so a long job can cross to the next page.
  pw.Widget row(String? label, pw.Widget child, double top) => pw.Padding(
        padding: pw.EdgeInsets.only(top: top),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(
              width: rail,
              child: label == null
                  ? null
                  : pw.Padding(
                      padding: const pw.EdgeInsets.only(right: 10),
                      child: pw.Text(label, style: strong),
                    ),
            ),
            pw.Expanded(child: child),
          ],
        ),
      );
  pw.Widget bullet(String text) => pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(width: 12, child: pw.Text('•', style: const pw.TextStyle(color: voice))),
          pw.Expanded(child: pw.Text(text)),
        ],
      );

  final rows = <pw.Widget>[];
  for (final part in cvParts(values, lang)) {
    String? label = part.label;
    for (final (i, entry) in part.entries.indexed) {
      final pieces = <pw.Widget>[
        for (final line in entry.lines)
          for (final chunk in chunks(line)) pw.Text(chunk),
        for (final line in entry.bullets)
          for (final (n, chunk) in chunks(line).indexed)
            n == 0 ? bullet(chunk) : pw.Padding(padding: const pw.EdgeInsets.only(left: 12), child: pw.Text(chunk)),
      ];
      if (entry.title != null) {
        final title = pw.Text(entry.title!, style: strong);
        // A title never stays alone at the foot of a page.
        final first = pieces.isEmpty ? null : pieces.removeAt(0);
        pieces.insert(
          0,
          first == null
              ? title
              : pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: [title, pw.SizedBox(height: 2), first],
                ),
        );
      }
      for (final (n, piece) in pieces.indexed) {
        rows.add(row(label, piece, n > 0 ? 2.5 : (i > 0 ? (entry.title == null ? 4 : 10) : 19)));
        label = null;
      }
    }
  }

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(42, 44, 42, 40),
    maxPages: 40,
    footer: (page) => page.pagesCount < 2
        ? pw.SizedBox()
        : pw.Container(
            alignment: pw.Alignment.centerRight,
            padding: const pw.EdgeInsets.only(top: 12),
            child: pw.Text(
              '$name  ${page.pageNumber}/${page.pagesCount}'.trim(),
              style: const pw.TextStyle(fontSize: 8.5, color: soft),
            ),
          ),
    build: (_) => [
      if (name.isNotEmpty)
        pw.Text(name, style: pw.TextStyle(fontSize: 34, fontWeight: pw.FontWeight.bold, letterSpacing: -.6)),
      if (job.isNotEmpty)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 4),
          child: pw.Text(job, style: const pw.TextStyle(fontSize: 14, color: voice)),
        ),
      if (contact.isNotEmpty)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 10, bottom: 4),
          child: pw.Wrap(
            spacing: 18,
            runSpacing: 3,
            children: [
              for (final c in contact)
                if (linkFor(c) case final url?)
                  pw.UrlLink(destination: url, child: pw.Text(c, style: const pw.TextStyle(color: soft)))
                else
                  pw.Text(c, style: const pw.TextStyle(color: soft)),
            ],
          ),
        ),
      ...rows,
    ],
  ));
  return doc.save();
}

/// Emails and web addresses become links in the PDF.
String? linkFor(String text) {
  if (RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)) return 'mailto:$text';
  if (RegExp(r'^https?://\S+$').hasMatch(text)) return text;
  if (RegExp(r'^[a-z0-9-]+(\.[a-z0-9-]+)+(/\S*)?$', caseSensitive: false).hasMatch(text)) {
    return 'https://$text';
  }
  return null;
}

/// A paragraph longer than a page cannot be placed, so it is cut at sentences.
List<String> chunks(String text, [int size = 900]) {
  final out = <String>[];
  var rest = text.trim();
  while (rest.length > size) {
    var cut = rest.lastIndexOf('. ', size);
    if (cut < size ~/ 3) cut = rest.lastIndexOf(' ', size);
    if (cut <= 0) cut = size - 1;
    out.add(rest.substring(0, cut + 1).trim());
    rest = rest.substring(cut + 1).trim();
  }
  if (rest.isNotEmpty) out.add(rest);
  return out;
}

/// "Elena Marín Soto CV.pdf", without what file systems refuse.
String cvFileName(CvValues values) {
  final name = cvName(values).replaceAll(RegExp(r'[\\/:*?"<>|]'), '').trim();
  return name.isEmpty ? 'CV.pdf' : '$name CV.pdf';
}
