import 'dart:convert';
import 'dart:typed_data';

import '../domain/models/cv_draft.dart';
import '../domain/services/cv_text_builder.dart';
import 'cv_templates.dart';

/// Minimal pure-Dart PDF writer for the exported CV — no new dependency.
///
/// Produces a real, text-based PDF (selectable/searchable text, exactly
/// what an ATS parses): A4, single column, standard Helvetica /
/// Helvetica-Bold, accent-coloured name and headings with a rule, hyphen
/// bullets, word wrapping and multi-page pagination.
///
/// Honest limit: the standard PDF fonts cover Latin text. Characters
/// outside that set (for example Urdu script) are simplified in the PDF;
/// the .txt export always keeps the full original text. The UI says so.
class CvPdfWriter {
  static const double _pageWidth = 595.28; // A4 points
  static const double _pageHeight = 841.89;
  static const double _margin = 48;
  static double get _usableWidth => _pageWidth - _margin * 2;

  static Uint8List build(CvDraft draft) {
    final template = CvTemplates.byId(draft.templateId);
    final accent = CvAccents.byId(draft.accentId).color;
    final accentRgb = _rgb(accent.r, accent.g, accent.b);
    final inkRgb = _rgb(0.10, 0.10, 0.10);
    final mutedRgb = _rgb(0.32, 0.32, 0.32);

    final pages = <List<String>>[];
    var ops = <String>[];
    var y = _pageHeight - _margin;

    void newPage() {
      pages.add(ops);
      ops = <String>[];
      y = _pageHeight - _margin;
    }

    void ensureSpace(double needed) {
      if (y - needed < _margin) newPage();
    }

    void drawText(
      String text, {
      required double size,
      required bool bold,
      required String rgb,
      double indent = 0,
    }) {
      final font = bold ? 'F2' : 'F1';
      ops.add(
        'BT /$font ${_num(size)} Tf $rgb rg '
        '${_num(_margin + indent)} ${_num(y)} Td '
        '(${_escape(_asciiSafe(text))}) Tj ET',
      );
    }

    void drawWrapped(
      String text, {
      required double size,
      required bool bold,
      required String rgb,
      double indent = 0,
      String prefix = '',
    }) {
      final lineHeight = size * template.lineSpacing;
      final maxChars = _maxChars(size, bold, _usableWidth - indent);
      final wrapped = _wrap(text, maxChars - prefix.length);
      for (var i = 0; i < wrapped.length; i++) {
        ensureSpace(lineHeight);
        y -= lineHeight;
        drawText(
          i == 0 ? '$prefix${wrapped[i]}' : wrapped[i],
          size: size,
          bold: bold,
          rgb: rgb,
          indent: i == 0 ? indent : indent + (prefix.isEmpty ? 0 : 10),
        );
      }
    }

    for (final line in CvTextBuilder.layout(draft)) {
      switch (line.kind) {
        case CvLineKind.name:
          ensureSpace(template.nameSize * 1.4);
          y -= template.nameSize * 1.15;
          drawText(
            line.text,
            size: template.nameSize,
            bold: true,
            rgb: accentRgb,
          );
          y -= 4;
        case CvLineKind.role:
          drawWrapped(
            line.text,
            size: template.bodySize + 1,
            bold: true,
            rgb: inkRgb,
          );
        case CvLineKind.contact:
          drawWrapped(
            line.text,
            size: template.bodySize - 0.5,
            bold: false,
            rgb: mutedRgb,
          );
        case CvLineKind.heading:
          ensureSpace(template.sectionGap + template.headingSize * 2.2);
          y -= template.sectionGap;
          y -= template.headingSize * 1.15;
          drawText(
            template.headingUppercase ? line.text.toUpperCase() : line.text,
            size: template.headingSize,
            bold: true,
            rgb: accentRgb,
          );
          y -= 5;
          ops.add(
            '$accentRgb rg ${_num(_margin)} ${_num(y)} '
            '${_num(_usableWidth)} ${_num(template.ruleWidth)} re f',
          );
          y -= 3;
        case CvLineKind.entryTitle:
          y -= template.bodySize * 0.7;
          drawWrapped(
            line.text,
            size: template.bodySize + 0.5,
            bold: true,
            rgb: inkRgb,
          );
        case CvLineKind.meta:
          drawWrapped(
            line.text,
            size: template.bodySize - 0.5,
            bold: false,
            rgb: mutedRgb,
          );
        case CvLineKind.body:
          drawWrapped(
            line.text,
            size: template.bodySize,
            bold: false,
            rgb: inkRgb,
          );
        case CvLineKind.bullet:
          drawWrapped(
            line.text,
            size: template.bodySize,
            bold: false,
            rgb: inkRgb,
            indent: 6,
            prefix: '- ',
          );
      }
    }
    pages.add(ops);
    if (pages.length == 1 && pages.first.isEmpty) {
      // Blank draft: still emit one valid page.
      pages[0] = [
        'BT /F1 11 Tf 0.1 0.1 0.1 rg ${_num(_margin)} '
            '${_num(_pageHeight - _margin - 14)} Td (CV) Tj ET',
      ];
    }

    return _assemble(pages);
  }

  /// Average Helvetica character width is about half the font size
  /// (slightly wider in bold) — close enough for clean wrapping.
  static int _maxChars(double size, bool bold, double width) {
    final charWidth = size * (bold ? 0.54 : 0.50);
    return (width / charWidth).floor().clamp(20, 200);
  }

  static List<String> _wrap(String text, int maxChars) {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final lines = <String>[];
    var current = '';
    for (final word in words) {
      if (current.isEmpty) {
        current = word;
      } else if (current.length + 1 + word.length <= maxChars) {
        current = '$current $word';
      } else {
        lines.add(current);
        current = word;
      }
      // A single very long token (URL) is hard-split so it cannot run
      // off the page.
      while (current.length > maxChars) {
        lines.add(current.substring(0, maxChars));
        current = current.substring(maxChars);
      }
    }
    if (current.isNotEmpty) lines.add(current);
    return lines.isEmpty ? [''] : lines;
  }

  static String _rgb(double r, double g, double b) =>
      '${_num(r)} ${_num(g)} ${_num(b)}';

  static String _num(double value) {
    final fixed = value.toStringAsFixed(2);
    return fixed.endsWith('.00') ? fixed.substring(0, fixed.length - 3) : fixed;
  }

  /// Maps common non-ASCII punctuation/accents to ASCII and drops the
  /// rest, so the content stream stays valid for the standard fonts.
  static String _asciiSafe(String text) {
    const replacements = {
      '—': '-',
      '–': '-',
      '•': '-',
      '‘': "'",
      '’': "'",
      '“': '"',
      '”': '"',
      '…': '...',
      'é': 'e',
      'è': 'e',
      'á': 'a',
      'à': 'a',
      'í': 'i',
      'ó': 'o',
      'ú': 'u',
      'ñ': 'n',
      'ü': 'u',
      'ö': 'o',
      'ä': 'a',
      'ç': 'c',
    };
    final out = StringBuffer();
    for (final rune in text.runes) {
      final char = String.fromCharCode(rune);
      if (rune >= 32 && rune < 127) {
        out.write(char);
      } else if (replacements.containsKey(char)) {
        out.write(replacements[char]);
      }
      // Anything else is dropped rather than written as broken bytes.
    }
    return out.toString().replaceAll(RegExp(r' {2,}'), ' ').trim();
  }

  static String _escape(String text) => text
      .replaceAll('\\', '\\\\')
      .replaceAll('(', '\\(')
      .replaceAll(')', '\\)');

  /// Assembles the PDF objects with a correct cross-reference table.
  /// Content streams are left uncompressed: the file stays small for a CV
  /// and the text layer is plainly readable by parsers (and by this app's
  /// own PdfTextExtractor in tests).
  static Uint8List _assemble(List<List<String>> pages) {
    // Object layout:
    // 1 catalog, 2 pages, 3 font F1, 4 font F2,
    // then per page: page object + content object.
    final objects = <String>[];
    final pageObjectIds = <int>[];
    for (var i = 0; i < pages.length; i++) {
      pageObjectIds.add(5 + i * 2);
    }

    objects.add('<< /Type /Catalog /Pages 2 0 R >>');
    objects.add(
      '<< /Type /Pages /Kids '
      '[${pageObjectIds.map((id) => '$id 0 R').join(' ')}] '
      '/Count ${pages.length} >>',
    );
    objects.add('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');
    objects.add('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>');

    for (var i = 0; i < pages.length; i++) {
      final contentId = pageObjectIds[i] + 1;
      objects.add(
        '<< /Type /Page /Parent 2 0 R '
        '/MediaBox [0 0 ${_num(_pageWidth)} ${_num(_pageHeight)}] '
        '/Contents $contentId 0 R '
        '/Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> >>',
      );
      final stream = pages[i].join('\n');
      objects.add(
        '<< /Length ${ascii.encode(stream).length} >>\n'
        'stream\n$stream\nendstream',
      );
    }

    final out = StringBuffer('%PDF-1.4\n');
    final offsets = <int>[];
    for (var i = 0; i < objects.length; i++) {
      offsets.add(ascii.encode(out.toString()).length);
      out.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
    }
    final xrefStart = ascii.encode(out.toString()).length;
    out.write('xref\n0 ${objects.length + 1}\n');
    out.write('0000000000 65535 f \n');
    for (final offset in offsets) {
      out.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
    }
    out.write(
      'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n'
      'startxref\n$xrefStart\n%%EOF',
    );
    return Uint8List.fromList(ascii.encode(out.toString()));
  }
}
