import 'package:flutter/material.dart';

import '../../data/cv_templates.dart';
import '../../domain/models/cv_draft.dart';
import '../../domain/services/cv_text_builder.dart';

/// On-screen preview of the exported CV: the same laid-out lines, template
/// sizes and accent colour the PDF writer uses, on a white "paper" card in
/// both light and dark mode (paper is white; body text stays near-black).
class CvPreview extends StatelessWidget {
  const CvPreview({super.key, required this.draft});

  final CvDraft draft;

  @override
  Widget build(BuildContext context) {
    final template = CvTemplates.byId(draft.templateId);
    final accent = CvAccents.byId(draft.accentId).color;
    final lines = CvTextBuilder.layout(draft);
    // Preview scale: template point sizes read well at roughly 1.05x on
    // screen; compact stays compact.
    const scale = 1.05;
    const ink = Color(0xFF1A1A1A);
    const muted = Color(0xFF555555);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFB9AE97), width: 1.2),
      ),
      padding: const EdgeInsets.all(22),
      child: lines.isEmpty
          ? const Text(
              'Your CV preview will appear here as you type. '
              'Start with your name and target role, or tap '
              '“Fill an example”.',
              style: TextStyle(color: muted, fontSize: 13),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final line in lines)
                  _lineWidget(
                    line,
                    template: template,
                    accent: accent,
                    scale: scale,
                    ink: ink,
                    muted: muted,
                  ),
              ],
            ),
    );
  }

  Widget _lineWidget(
    CvLine line, {
    required CvTemplate template,
    required Color accent,
    required double scale,
    required Color ink,
    required Color muted,
  }) {
    switch (line.kind) {
      case CvLineKind.name:
        return Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: Text(
            line.text,
            style: TextStyle(
              fontSize: template.nameSize * scale,
              fontWeight: FontWeight.w700,
              color: accent,
              height: 1.15,
            ),
          ),
        );
      case CvLineKind.role:
        return Text(
          line.text,
          style: TextStyle(
            fontSize: (template.bodySize + 1) * scale,
            fontWeight: FontWeight.w600,
            color: ink,
          ),
        );
      case CvLineKind.contact:
        return Text(
          line.text,
          style: TextStyle(
            fontSize: (template.bodySize - 0.5) * scale,
            color: muted,
          ),
        );
      case CvLineKind.heading:
        return Padding(
          padding: EdgeInsets.only(top: template.sectionGap, bottom: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                template.headingUppercase ? line.text.toUpperCase() : line.text,
                style: TextStyle(
                  fontSize: template.headingSize * scale,
                  fontWeight: FontWeight.w700,
                  color: accent,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 3),
              Container(height: template.ruleWidth, color: accent),
            ],
          ),
        );
      case CvLineKind.entryTitle:
        return Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Text(
            line.text,
            style: TextStyle(
              fontSize: (template.bodySize + 0.5) * scale,
              fontWeight: FontWeight.w600,
              color: ink,
            ),
          ),
        );
      case CvLineKind.meta:
        return Text(
          line.text,
          style: TextStyle(
            fontSize: (template.bodySize - 0.5) * scale,
            color: muted,
          ),
        );
      case CvLineKind.body:
        return Text(
          line.text,
          style: TextStyle(
            fontSize: template.bodySize * scale,
            height: template.lineSpacing,
            color: ink,
          ),
        );
      case CvLineKind.bullet:
        return Padding(
          padding: const EdgeInsets.only(left: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '- ',
                style: TextStyle(
                  fontSize: template.bodySize * scale,
                  height: template.lineSpacing,
                  color: ink,
                ),
              ),
              Expanded(
                child: Text(
                  line.text,
                  style: TextStyle(
                    fontSize: template.bodySize * scale,
                    height: template.lineSpacing,
                    color: ink,
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }
}
