import '../../../analyzer/data/skill_database.dart';
import '../../data/cv_templates.dart';
import '../models/cv_draft.dart';

/// The role one line plays in the laid-out CV. The preview and the PDF
/// writer both render the same list of [CvLine]s, so what you preview is
/// exactly what exports.
enum CvLineKind { name, role, contact, heading, entryTitle, meta, body, bullet }

class CvLine {
  const CvLine(this.kind, this.text);
  final CvLineKind kind;
  final String text;
}

/// One item of the builder completeness checklist.
class ChecklistItem {
  const ChecklistItem({
    required this.label,
    required this.done,
    required this.hint,
  });

  final String label;
  final bool done;
  final String hint;
}

/// Turns a [CvDraft] into the ATS-safe single-column CV: laid-out lines for
/// preview/PDF, plain text for .txt/copy/ATS-parser preview, plus the
/// rule-based summary and cover-letter helpers.
///
/// ATS rules followed here (the researched standard): single column,
/// standard headings (Professional Summary, Skills, Experience, Projects,
/// Education, Certifications, Languages), contact details in the body,
/// hyphen bullets, consistent dates as typed, no tables/icons/photo.
class CvTextBuilder {
  static List<String> _linesOf(String text) => text
      .split('\n')
      .map((l) => l.trim().replaceFirst(RegExp(r'^[-•*]\s*'), ''))
      .where((l) => l.isNotEmpty)
      .toList();

  /// Skills grouped by category in a stable order, custom skills last
  /// under "Other".
  static Map<String, List<String>> groupedSkills(List<String> skills) {
    const order = ['Languages', 'Mobile', 'Web', 'Data', 'Tools', 'Core CS'];
    final grouped = <String, List<String>>{};
    for (final skill in skills) {
      final category = SkillDatabase.categories[skill] ?? 'Other';
      grouped.putIfAbsent(category, () => []).add(skill);
    }
    final out = <String, List<String>>{};
    for (final category in order) {
      if (grouped.containsKey(category)) out[category] = grouped[category]!;
    }
    for (final entry in grouped.entries) {
      out.putIfAbsent(entry.key, () => entry.value);
    }
    return out;
  }

  static List<CvLine> layout(CvDraft draft) {
    final lines = <CvLine>[];
    void add(CvLineKind kind, String text) {
      if (text.trim().isNotEmpty) lines.add(CvLine(kind, text.trim()));
    }

    add(CvLineKind.name, draft.fullName);
    add(CvLineKind.role, draft.targetRole);
    final contact = [
      draft.email.trim(),
      draft.phone.trim(),
      draft.city.trim(),
    ].where((s) => s.isNotEmpty).join(' | ');
    add(CvLineKind.contact, contact);
    final links = [
      draft.linkedin.trim(),
      draft.github.trim(),
    ].where((s) => s.isNotEmpty).join(' | ');
    add(CvLineKind.contact, links);

    if (draft.summary.trim().isNotEmpty) {
      add(CvLineKind.heading, 'Professional Summary');
      add(CvLineKind.body, draft.summary.trim());
    }

    if (draft.skills.isNotEmpty) {
      add(CvLineKind.heading, 'Skills');
      for (final entry in groupedSkills(draft.skills).entries) {
        add(CvLineKind.body, '${entry.key}: ${entry.value.join(', ')}');
      }
    }

    final experiences = draft.experiences.where((e) => !e.isEmpty).toList();
    if (experiences.isNotEmpty) {
      add(CvLineKind.heading, 'Experience');
      for (final e in experiences) {
        final title = [
          e.title.trim(),
          e.organisation.trim(),
        ].where((s) => s.isNotEmpty).join(', ');
        add(CvLineKind.entryTitle, title);
        add(CvLineKind.meta, e.dates);
        for (final bullet in _linesOf(e.bullets)) {
          add(CvLineKind.bullet, bullet);
        }
      }
    }

    final projects = draft.projects.where((e) => !e.isEmpty).toList();
    if (projects.isNotEmpty) {
      add(CvLineKind.heading, 'Projects');
      for (final e in projects) {
        final title = e.tech.trim().isEmpty
            ? e.title.trim()
            : '${e.title.trim()} (${e.tech.trim()})';
        add(CvLineKind.entryTitle, title);
        add(CvLineKind.meta, e.dates);
        for (final bullet in _linesOf(e.bullets)) {
          add(CvLineKind.bullet, bullet);
        }
      }
    }

    final education = draft.education.where((e) => !e.isEmpty).toList();
    if (education.isNotEmpty) {
      add(CvLineKind.heading, 'Education');
      for (final e in education) {
        final title = [
          e.degree.trim(),
          e.institution.trim(),
        ].where((s) => s.isNotEmpty).join(', ');
        add(CvLineKind.entryTitle, title);
        add(CvLineKind.meta, e.years);
        add(CvLineKind.body, e.details);
      }
    }

    final certifications = _linesOf(draft.certifications);
    if (certifications.isNotEmpty) {
      add(CvLineKind.heading, 'Certifications');
      for (final cert in certifications) {
        add(CvLineKind.bullet, cert);
      }
    }

    final languages = _linesOf(draft.languages.replaceAll(',', '\n'));
    if (languages.isNotEmpty) {
      add(CvLineKind.heading, 'Languages');
      add(CvLineKind.body, languages.join(', '));
    }

    return lines;
  }

  /// The exact plain text an ATS reads: standard headings, hyphen bullets,
  /// blank line between sections.
  static String plainText(CvDraft draft) {
    final out = StringBuffer();
    var previousWasHeading = false;
    for (final line in layout(draft)) {
      switch (line.kind) {
        case CvLineKind.heading:
          out.writeln();
          out.writeln(line.text);
          previousWasHeading = true;
        case CvLineKind.bullet:
          out.writeln('- ${line.text}');
          previousWasHeading = false;
        default:
          if (!previousWasHeading &&
              (line.kind == CvLineKind.entryTitle) &&
              out.isNotEmpty) {
            // Small separation between entries stays a single newline in
            // plain text; ATS parsers prefer simple structure.
          }
          out.writeln(line.text);
          previousWasHeading = false;
      }
    }
    return out.toString().trim();
  }

  static int wordCount(CvDraft draft) {
    final text = plainText(draft);
    if (text.isEmpty) return 0;
    return text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  }

  /// Rough page estimate for A4 at the template's sizes. Honest label in
  /// the UI: "about 1 page" — the PDF paginates for real.
  static double estimatePages(CvDraft draft) {
    final template = CvTemplates.byId(draft.templateId);
    // A4 usable height ~ 770pt after margins; average wrapped line counts
    // estimated at ~95 characters for body text.
    var height = 0.0;
    for (final line in layout(draft)) {
      switch (line.kind) {
        case CvLineKind.name:
          height += template.nameSize * 1.3;
        case CvLineKind.role:
          height += template.bodySize * 1.6;
        case CvLineKind.contact:
          height += template.bodySize * 1.4;
        case CvLineKind.heading:
          height += template.sectionGap + template.headingSize * 1.7;
        case CvLineKind.entryTitle:
          height += template.bodySize * 1.9;
        case CvLineKind.meta:
          height += template.bodySize * 1.3;
        case CvLineKind.body:
        case CvLineKind.bullet:
          final wrapped = (line.text.length / 92).ceil().clamp(1, 20);
          height += wrapped * template.bodySize * template.lineSpacing;
      }
    }
    return height / 740;
  }

  static List<ChecklistItem> checklist(CvDraft draft) {
    final bullets = [
      for (final e in draft.experiences) ..._linesOf(e.bullets),
      for (final e in draft.projects) ..._linesOf(e.bullets),
    ];
    final hasNumber = bullets.any((b) => RegExp(r'\d').hasMatch(b));
    return [
      ChecklistItem(
        label: 'Name and target role',
        done:
            draft.fullName.trim().isNotEmpty &&
            draft.targetRole.trim().isNotEmpty,
        hint: 'Recruiters search by role title.',
      ),
      ChecklistItem(
        label: 'Email and phone in the body',
        done: draft.email.trim().isNotEmpty && draft.phone.trim().isNotEmpty,
        hint: 'Contact in the body parses; headers/footers often do not.',
      ),
      ChecklistItem(
        label: 'Professional summary',
        done: draft.summary.trim().split(RegExp(r'\s+')).length >= 12,
        hint: 'Two or three lines: who you are, what you build, the role.',
      ),
      ChecklistItem(
        label: 'At least 6 skills named',
        done: draft.skills.length >= 6,
        hint: 'Use the exact words from the job description, honestly.',
      ),
      ChecklistItem(
        label: 'Experience or projects with bullets',
        done: bullets.length >= 3,
        hint: 'One bullet per achievement, starting with an action verb.',
      ),
      ChecklistItem(
        label: 'Numbers in your bullets',
        done: hasNumber,
        hint: 'Users, counts or percentages you can defend in an interview.',
      ),
      ChecklistItem(
        label: 'Education',
        done: draft.education.any((e) => !e.isEmpty),
        hint: 'Degree, institution and years.',
      ),
    ];
  }

  /// Rule-based summary built only from what the user entered — role,
  /// skills and project names. It invents no numbers and no experience,
  /// and the result stays fully editable.
  static String generateSummary(CvDraft draft) {
    final role = draft.targetRole.trim();
    final skills = draft.skills.take(4).toList();
    final projects = draft.projects
        .where((p) => p.title.trim().isNotEmpty)
        .map((p) => p.title.trim())
        .take(2)
        .toList();
    final education = draft.education
        .where((e) => e.degree.trim().isNotEmpty)
        .map((e) => e.degree.trim())
        .firstOrNull;

    final sentences = <String>[];
    final opener = StringBuffer();
    if (education != null) {
      opener.write('$education student');
    } else {
      opener.write('Motivated candidate');
    }
    if (role.isNotEmpty) {
      opener.write(' applying for $role roles');
    }
    if (skills.isNotEmpty) {
      opener.write(', with hands-on skills in ${_joinNatural(skills)}');
    }
    opener.write('.');
    sentences.add(opener.toString());

    if (projects.isNotEmpty) {
      sentences.add(
        'Built ${_joinNatural(projects)}'
        '${skills.isEmpty ? '' : ' using ${skills.first}'}, '
        'with a focus on clean, working software.',
      );
    }
    sentences.add(
      'Looking for an opportunity to contribute real features, learn from '
      'an experienced team, and grow as a developer.',
    );
    return sentences.join(' ');
  }

  static String _joinNatural(List<String> items) {
    if (items.isEmpty) return '';
    if (items.length == 1) return items.first;
    return '${items.sublist(0, items.length - 1).join(', ')} and '
        '${items.last}';
  }

  /// Simple rule-based cover letter from builder data only. Editable after
  /// generation; contains no invented achievements.
  static String generateCoverLetter(
    CvDraft draft, {
    required String company,
    required String role,
  }) {
    final name = draft.fullName.trim().isEmpty
        ? 'Your Name'
        : draft.fullName.trim();
    final targetRole = role.trim().isNotEmpty
        ? role.trim()
        : (draft.targetRole.trim().isEmpty
              ? 'the advertised role'
              : draft.targetRole.trim());
    final companyName = company.trim().isEmpty
        ? 'your company'
        : company.trim();
    final skills = draft.skills.take(5).toList();
    final projects = draft.projects
        .where((p) => p.title.trim().isNotEmpty)
        .map((p) => p.title.trim())
        .take(2)
        .toList();
    final education = draft.education
        .where((e) => e.degree.trim().isNotEmpty)
        .map((e) {
          final institution = e.institution.trim();
          return institution.isEmpty
              ? e.degree.trim()
              : '${e.degree.trim()} at $institution';
        })
        .firstOrNull;

    final out = StringBuffer()
      ..writeln('Dear Hiring Team at $companyName,')
      ..writeln()
      ..writeln(
        'I am writing to apply for the $targetRole position at '
        '$companyName.'
        '${education == null ? '' : ' I am currently studying $education.'}',
      )
      ..writeln();
    if (skills.isNotEmpty) {
      out.writeln(
        'My skills include ${_joinNatural(skills)}, which I have applied '
        'in practical projects rather than only in coursework.',
      );
      out.writeln();
    }
    if (projects.isNotEmpty) {
      out.writeln(
        'Recent work includes ${_joinNatural(projects)}. I would be glad '
        'to walk through what I built and what I learned from it.',
      );
      out.writeln();
    }
    out
      ..writeln(
        'I would welcome the chance to discuss how I can contribute to '
        '$companyName. Thank you for considering my application.',
      )
      ..writeln()
      ..writeln('Kind regards,')
      ..writeln(name);
    final contact = [
      draft.email.trim(),
      draft.phone.trim(),
    ].where((s) => s.isNotEmpty).join(' | ');
    if (contact.isNotEmpty) out.writeln(contact);
    return out.toString().trim();
  }

  /// Clear ATS-friendly file name, e.g. Ayesha-Khan-CV.pdf.
  static String fileName(CvDraft draft, String extension) {
    final cleaned = draft.fullName
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9 ]'), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join('-');
    final base = cleaned.isEmpty ? 'My-CV' : '$cleaned-CV';
    return '$base.$extension';
  }
}
