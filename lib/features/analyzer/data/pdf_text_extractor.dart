import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Minimal PDF text-layer extractor, written in pure Dart so it works on
/// web and mobile with no native dependency.
///
/// Most CV PDFs (Word, Google Docs, Canva, LaTeX exports) store their text
/// in content streams, usually Flate-compressed, as `BT ... (text) Tj ET`
/// or `[...] TJ` operators. This extractor finds those streams, inflates
/// them with [ZLibDecoder], and pulls the literal and hex strings out.
///
/// What it honestly cannot do: scanned/image PDFs have no text layer at
/// all — [extract] then returns an empty string and the caller should say
/// so instead of inventing text.
class PdfTextExtractor {
  static String extract(Uint8List bytes) {
    final parts = <String>[];
    var searchFrom = 0;
    while (true) {
      final streamStart = _indexOf(bytes, _streamMarker, searchFrom);
      if (streamStart < 0) break;
      final dataStart = streamStart + _streamMarker.length;
      final streamEnd = _indexOf(bytes, _endStreamMarker, dataStart);
      if (streamEnd < 0) break;
      final raw = bytes.sublist(dataStart, streamEnd);
      final decoded = _inflateOrRaw(raw);
      if (decoded.isNotEmpty) {
        parts.add(_extractTextFromContent(decoded));
      }
      searchFrom = streamEnd + _endStreamMarker.length;
    }
    return _clean(parts.join('\n'));
  }

  static final _streamMarker = ascii.encode('stream');
  static final _endStreamMarker = ascii.encode('endstream');

  static int _indexOf(Uint8List bytes, List<int> pattern, int from) {
    outer:
    for (var i = from; i <= bytes.length - pattern.length; i++) {
      for (var j = 0; j < pattern.length; j++) {
        if (bytes[i + j] != pattern[j]) continue outer;
      }
      return i;
    }
    return -1;
  }

  /// Tries Flate inflation first; falls back to the raw bytes (some PDFs
  /// store uncompressed streams). Returns an empty string if neither works.
  static String _inflateOrRaw(Uint8List raw) {
    // Skip the line break that follows the "stream" keyword.
    var start = 0;
    while (start < raw.length && (raw[start] == 0x0D || raw[start] == 0x0A)) {
      start++;
    }
    // Trim a trailing line break before "endstream".
    var end = raw.length;
    while (end > start && (raw[end - 1] == 0x0D || raw[end - 1] == 0x0A)) {
      end--;
    }
    final trimmed = raw.sublist(start, end);
    try {
      final inflated = ZLibDecoder().decodeBytes(trimmed);
      // A Flate stream inflates to real content; uncompressed data yields
      // an empty list here, so fall through to the raw bytes below.
      if (inflated.isNotEmpty) return latin1.decode(inflated);
    } catch (_) {
      // Not a Flate stream — fall through to the raw bytes.
    }
    try {
      return latin1.decode(trimmed);
    } catch (_) {
      return '';
    }
  }

  /// Pulls the text out of one decoded content stream: every BT...ET block,
  /// every literal string shown with Tj, and every array shown with TJ.
  static String _extractTextFromContent(String content) {
    final out = StringBuffer();
    // BT and ET are operators, so they must stand on their own — the
    // letters also appear inside ordinary words (MARKE**T**ING, SUB**T**ITLE).
    final btBlocks = RegExp(
      r'(?:^|\s)BT\s+(.*?)(\sET)(?=\s|$)',
      dotAll: true,
      multiLine: true,
    ).allMatches(content);
    for (final block in btBlocks) {
      final body = block.group(1)!;
      // Literal strings: (text) Tj — with escapes \( \) \\ and octal \ddd.
      for (final m in RegExp(r'\((?:[^()\\]|\\.)*\)\s*Tj').allMatches(body)) {
        out.write(_unescapeLiteral(m.group(0)!));
        out.write(' ');
      }
      // Arrays: [(text) -120 (more)] TJ — join the string parts.
      for (final m in RegExp(r'\[(.*?)\]\s*TJ', dotAll: true).allMatches(body)) {
        final arrayBody = m.group(1)!;
        for (final s in RegExp(r'\((?:[^()\\]|\\.)*\)').allMatches(arrayBody)) {
          out.write(_unescapeLiteral(s.group(0)!));
        }
        out.write(' ');
      }
      // Hex strings: <48656C6C6F> Tj.
      for (final m in RegExp(r'<([0-9A-Fa-f\s]+)>\s*Tj').allMatches(body)) {
        out.write(_decodeHex(m.group(1)!));
        out.write(' ');
      }
    }
    return out.toString();
  }

  static String _unescapeLiteral(String token) {
    // token is "(... ) Tj" — strip the parens and the Tj operator.
    final inner = token.substring(1, token.lastIndexOf(')'));
    final out = StringBuffer();
    var i = 0;
    while (i < inner.length) {
      final c = inner[i];
      if (c == '\\' && i + 1 < inner.length) {
        final next = inner[i + 1];
        if (next == 'n') {
          out.write('\n');
          i += 2;
        } else if (next == 'r') {
          out.write('\r');
          i += 2;
        } else if (next == 't') {
          out.write('\t');
          i += 2;
        } else if (next == '(' || next == ')' || next == '\\') {
          out.write(next);
          i += 2;
        } else if (RegExp(r'[0-7]').hasMatch(next)) {
          // Octal escape: up to 3 digits.
          var digits = '';
          var j = i + 1;
          while (j < inner.length &&
              j < i + 4 &&
              RegExp(r'[0-7]').hasMatch(inner[j])) {
            digits += inner[j];
            j++;
          }
          out.write(String.fromCharCode(int.parse(digits, radix: 8)));
          i = j;
        } else {
          out.write(next);
          i += 2;
        }
      } else {
        out.write(c);
        i++;
      }
    }
    return out.toString();
  }

  static String _decodeHex(String hex) {
    final cleaned = hex.replaceAll(RegExp(r'\s'), '');
    final bytes = <int>[];
    for (var i = 0; i + 1 < cleaned.length; i += 2) {
      bytes.add(int.parse(cleaned.substring(i, i + 2), radix: 16));
    }
    return latin1.decode(bytes);
  }

  static String _clean(String text) {
    return text
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n\s*\n+'), '\n')
        .trim();
  }
}
