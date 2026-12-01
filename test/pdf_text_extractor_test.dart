import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cv_analyzer/features/analyzer/data/pdf_text_extractor.dart';
import 'package:flutter_test/flutter_test.dart';

/// Builds a minimal one-page PDF around a content stream, the way Word or
/// Google Docs exports one: Flate-compressed by default.
Uint8List _buildPdf(String contentStream, {bool compress = true}) {
  final streamBytes = compress
      ? ZLibEncoder().encodeBytes(utf8.encode(contentStream))
      : utf8.encode(contentStream);
  final header = utf8.encode(
    '%PDF-1.4\n'
    '1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n'
    '2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n'
    '3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] '
    '/Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >> endobj\n'
    '5 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica >> endobj\n'
    '4 0 obj << /Length ${streamBytes.length}'
    '${compress ? ' /Filter /FlateDecode' : ''} >> stream\n',
  );
  final footer = utf8.encode('\nendstream\nendobj\n%%EOF');
  final out = Uint8List(
    header.length + streamBytes.length + footer.length,
  );
  out.setRange(0, header.length, header);
  out.setRange(header.length, header.length + streamBytes.length, streamBytes);
  out.setRange(
    header.length + streamBytes.length,
    out.length,
    footer,
  );
  return out;
}

void main() {
  group('PdfTextExtractor', () {
    test('extracts text from a Flate-compressed Tj stream', () {
      final pdf = _buildPdf(
        'BT /F1 12 Tf 72 720 Td (Malik Ali Raza) Tj ET\n'
        'BT /F1 12 Tf 72 700 Td (Flutter Developer) Tj ET',
      );
      final text = PdfTextExtractor.extract(pdf);
      expect(text, contains('Malik Ali Raza'));
      expect(text, contains('Flutter Developer'));
    });

    test('extracts text from an uncompressed Tj stream', () {
      final pdf = _buildPdf(
        'BT /F1 12 Tf 72 720 Td (Hello World) Tj ET',
        compress: false,
      );
      expect(PdfTextExtractor.extract(pdf), contains('Hello World'));
    });

    test('extracts text from a TJ array', () {
      final pdf = _buildPdf(
        'BT /F1 12 Tf 72 720 Td [(Built) -120 (a finance app)] TJ ET',
      );
      final text = PdfTextExtractor.extract(pdf);
      expect(text, contains('Built'));
      expect(text, contains('a finance app'));
    });

    test('unescapes parentheses inside literal strings', () {
      final pdf = _buildPdf(
        r'BT /F1 12 Tf 72 720 Td (Hisaab Kitaab \(finance\)) Tj ET',
      );
      expect(
        PdfTextExtractor.extract(pdf),
        contains('Hisaab Kitaab (finance)'),
      );
    });

    test('does not truncate at ET inside a word like MARKETING', () {
      final pdf = _buildPdf(
        'BT /F1 12 Tf 72 720 Td (MARKETING Manager) Tj ET',
      );
      expect(PdfTextExtractor.extract(pdf), contains('MARKETING Manager'));
    });

    test('returns empty string when there is no text layer', () {
      // A PDF with no content stream at all (e.g. a scanned image page).
      final pdf = Uint8List.fromList(
        utf8.encode('%PDF-1.4\n1 0 obj << /Type /Catalog >> endobj\n%%EOF'),
      );
      expect(PdfTextExtractor.extract(pdf), isEmpty);
    });
  });
}
