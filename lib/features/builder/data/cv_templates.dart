import 'package:flutter/material.dart';

/// ATS-safe CV templates and accent colours.
///
/// Every template is a single column with standard headings and selectable
/// text — no tables, columns, icons, photos or skill bars, because those
/// are exactly what ATS parsers choke on. Templates differ only in
/// typography, spacing and heading style.
class CvTemplate {
  const CvTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.defaultAccentId,
    required this.nameSize,
    required this.headingSize,
    required this.bodySize,
    required this.lineSpacing,
    required this.sectionGap,
    required this.headingUppercase,
    required this.ruleWidth,
  });

  final String id;
  final String name;
  final String description;
  final String defaultAccentId;

  /// Point sizes used by both the on-screen preview (scaled) and the PDF.
  final double nameSize;
  final double headingSize;
  final double bodySize;

  /// Line height multiplier for body text.
  final double lineSpacing;

  /// Extra points of space before each section heading.
  final double sectionGap;
  final bool headingUppercase;

  /// Thickness of the rule under section headings, in points.
  final double ruleWidth;
}

class CvTemplates {
  static const List<CvTemplate> all = [
    CvTemplate(
      id: 'classic',
      name: 'Classic',
      description: 'Navy, traditional headings. Safe for every employer.',
      defaultAccentId: 'navy',
      nameSize: 22,
      headingSize: 12,
      bodySize: 10.5,
      lineSpacing: 1.35,
      sectionGap: 14,
      headingUppercase: true,
      ruleWidth: 1,
    ),
    CvTemplate(
      id: 'modern',
      name: 'Modern',
      description: 'Teal, larger name, bolder section rules.',
      defaultAccentId: 'teal',
      nameSize: 25,
      headingSize: 12.5,
      bodySize: 10.5,
      lineSpacing: 1.4,
      sectionGap: 16,
      headingUppercase: true,
      ruleWidth: 2,
    ),
    CvTemplate(
      id: 'compact',
      name: 'Compact',
      description: 'Ink, tighter spacing. Fits more on one page.',
      defaultAccentId: 'ink',
      nameSize: 18,
      headingSize: 10.5,
      bodySize: 9.5,
      lineSpacing: 1.25,
      sectionGap: 10,
      headingUppercase: true,
      ruleWidth: 0.75,
    ),
  ];

  static CvTemplate byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all.first);
}

/// Accent colour choices for headings and the name. Flat, print-safe
/// colours only — the body text always stays near-black for readability.
class CvAccent {
  const CvAccent({required this.id, required this.name, required this.color});

  final String id;
  final String name;
  final Color color;
}

class CvAccents {
  static const List<CvAccent> all = [
    CvAccent(id: 'navy', name: 'Navy', color: Color(0xFF0F2A43)),
    CvAccent(id: 'teal', name: 'Teal', color: Color(0xFF0E6B6B)),
    CvAccent(id: 'maroon', name: 'Maroon', color: Color(0xFF7A1F2B)),
    CvAccent(id: 'ink', name: 'Ink', color: Color(0xFF222222)),
  ];

  static CvAccent byId(String id) =>
      all.firstWhere((a) => a.id == id, orElse: () => all.first);
}
