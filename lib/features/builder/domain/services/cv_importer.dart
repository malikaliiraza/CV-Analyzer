import '../../../analyzer/data/skill_database.dart';
import '../models/cv_draft.dart';

/// Result of parsing an existing CV: the builder draft plus the metadata
/// the improver needs to describe its changes truthfully.
class ParsedCv {
  const ParsedCv({
    required this.draft,
    required this.sectionsFound,
    required this.explicitSkills,
    required this.unparsedLines,
  });

  final CvDraft draft;

  /// Canonical section names that had a recognisable heading.
  final Set<String> sectionsFound;

  /// Skills literally listed in a Skills section (before detected skills
  /// from the rest of the CV are merged in).
  final List<String> explicitSkills;

  /// Substantive lines that had no clear home. They are still placed
  /// somewhere visible in the draft; the improver asks the user to check
  /// the placement.
  final List<String> unparsedLines;
}

class _Line {
  const _Line(this.text, {this.blankBefore = false, this.indented = false});
  final String text;
  final bool blankBefore;
  final bool indented;
}

enum _Section {
  header,
  summary,
  experience,
  projects,
  education,
  skills,
  certifications,
  languages,
  unknown,
}

/// Full parser for an existing CV ("Make my CV best").
///
/// Recovers name, target role, contact, city, links, summary, skills,
/// experience entries, project entries, education entries, certifications
/// and languages from pasted/imported CV text. Only facts literally in the
/// text are carried over — nothing is invented. Achievements/awards lines
/// land in Certifications (the closest standard ATS heading). Lines with
/// no clear home are placed visibly (summary or a project bullet) and
/// reported in [ParsedCv.unparsedLines] so the user can review placement.
class CvImporter {
  static CvDraft fromText(String text) => parse(text).draft;

  static const Map<String, _Section> _headings = {
    'summary': _Section.summary,
    'professional summary': _Section.summary,
    'career summary': _Section.summary,
    'objective': _Section.summary,
    'career objective': _Section.summary,
    'profile': _Section.summary,
    'professional profile': _Section.summary,
    'about me': _Section.summary,
    'about': _Section.summary,
    'experience': _Section.experience,
    'work experience': _Section.experience,
    'professional experience': _Section.experience,
    'employment': _Section.experience,
    'employment history': _Section.experience,
    'work history': _Section.experience,
    'internships': _Section.experience,
    'internship experience': _Section.experience,
    'projects': _Section.projects,
    'personal projects': _Section.projects,
    'academic projects': _Section.projects,
    'key projects': _Section.projects,
    'selected projects': _Section.projects,
    'education': _Section.education,
    'academic background': _Section.education,
    'academic history': _Section.education,
    'educational background': _Section.education,
    'qualifications': _Section.education,
    'skills': _Section.skills,
    'technical skills': _Section.skills,
    'core skills': _Section.skills,
    'key skills': _Section.skills,
    'tech stack': _Section.skills,
    'technical expertise': _Section.skills,
    'tools and technologies': _Section.skills,
    'certifications': _Section.certifications,
    'certificates': _Section.certifications,
    'certification': _Section.certifications,
    'courses': _Section.certifications,
    'relevant courses': _Section.certifications,
    'achievements': _Section.certifications,
    'awards': _Section.certifications,
    'honours': _Section.certifications,
    'honors': _Section.certifications,
    'awards and achievements': _Section.certifications,
    'languages': _Section.languages,
    'language skills': _Section.languages,
  };

  static const Map<_Section, String> _sectionNames = {
    _Section.summary: 'Summary',
    _Section.experience: 'Experience',
    _Section.projects: 'Projects',
    _Section.education: 'Education',
    _Section.skills: 'Skills',
    _Section.certifications: 'Certifications',
    _Section.languages: 'Languages',
  };

  static ParsedCv parse(String text) {
    final lines = _splitLines(text);
    final bySection = <_Section, List<_Line>>{};
    final sectionsFound = <String>{};
    var current = _Section.header;

    for (final line in lines) {
      final heading = _matchHeading(line.text);
      // "Languages: Dart, Python" inside a Skills section is a category
      // prefix, not the Languages heading.
      final isSkillCategory =
          current == _Section.skills &&
          heading != null &&
          heading.$1 == _Section.languages &&
          heading.$2.contains(',');
      if (heading != null && !isSkillCategory) {
        current = heading.$1;
        final name = _sectionNames[current];
        if (name != null) sectionsFound.add(name);
        final rest = heading.$2.trim();
        if (rest.isNotEmpty) {
          bySection.putIfAbsent(current, () => []).add(_Line(rest));
        }
        continue;
      }
      bySection.putIfAbsent(current, () => []).add(line);
    }

    final header = bySection[_Section.header] ?? const <_Line>[];
    final unparsed = <String>[];

    // --- Header: name, role, city, leftover substantive lines ------------
    var fullName = '';
    var nameIndex = -1;
    for (var i = 0; i < header.length && i < 4; i++) {
      final candidate = header[i].text;
      if (_looksLikeName(candidate)) {
        fullName = candidate;
        nameIndex = i;
        break;
      }
      if (candidate.toLowerCase().contains('curriculum') ||
          candidate.toLowerCase() == 'resume' ||
          candidate.toLowerCase() == 'cv') {
        continue;
      }
      break;
    }

    var targetRole = '';
    var city = '';
    final headerLeftovers = <String>[];
    for (var i = 0; i < header.length; i++) {
      if (i == nameIndex) continue;
      final line = header[i].text;
      if (_isContactLine(line)) {
        // A role can share the contact line: "Flutter Developer | a@b.c".
        if (targetRole.isEmpty) {
          final firstPart = line.split('|').first.trim();
          if (_looksLikeRole(firstPart) && !firstPart.contains('@')) {
            targetRole = firstPart;
          }
        }
        continue;
      }
      if (targetRole.isEmpty &&
          i <= nameIndex + 3 &&
          _looksLikeRole(line) &&
          line.length <= 60) {
        targetRole = line.split('|').first.trim();
        continue;
      }
      if (city.isEmpty && _looksLikeCity(line)) {
        city = line;
        continue;
      }
      headerLeftovers.add(line);
    }

    // --- Contact -----------------------------------------------------------
    final email =
        RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}')
            .firstMatch(text)
            ?.group(0) ??
        '';
    var phone = '';
    for (final m in RegExp(r'\+?[\d][\d\s\-()]{8,}\d').allMatches(text)) {
      final candidate = m.group(0)!.trim();
      final digits = candidate.replaceAll(RegExp(r'\D'), '');
      if (digits.length >= 10 && digits.length <= 13) {
        phone = candidate;
        break;
      }
    }
    String linkFor(String domain) {
      final match = RegExp(
        '(?:https?://)?(?:www\\.)?$domain[^\\s|]*',
        caseSensitive: false,
      ).firstMatch(text);
      return match?.group(0)?.trim() ?? '';
    }

    // --- Sections ------------------------------------------------------------
    var summary = _joinParagraph(bySection[_Section.summary] ?? const []);
    final experiences = _parseEntries(
      bySection[_Section.experience] ?? const [],
      isProject: false,
    ).map((e) => e.toExperience()).toList();
    final projects = _parseEntries(
      bySection[_Section.projects] ?? const [],
      isProject: true,
    ).map((e) => e.toProject()).toList();
    final education = _parseEducation(
      bySection[_Section.education] ?? const [],
    );
    final explicitSkills = _parseSkillsSection(
      bySection[_Section.skills] ?? const [],
    );
    final certifications = _plainLines(
      bySection[_Section.certifications] ?? const [],
    );
    final languages = _plainLines(bySection[_Section.languages] ?? const [])
        .join(', ');

    // Unknown sections: keep the lines visible in Certifications rather
    // than dropping them, and report them for placement review.
    final unknownLines = _plainLines(bySection[_Section.unknown] ?? const []);
    if (unknownLines.isNotEmpty) {
      unparsed.addAll(unknownLines);
      certifications.addAll(unknownLines);
    }

    // Heading-less / header substantive lines: paragraphs about projects
    // become a visible project bullet; the rest becomes the summary when
    // there is none, otherwise it is appended to the summary.
    for (final leftover in headerLeftovers) {
      final lower = leftover.toLowerCase();
      final mentionsProject =
          lower.contains('project') &&
          (lower.contains('done') ||
              lower.contains('built') ||
              lower.contains('developed') ||
              lower.contains('created') ||
              lower.contains('worked'));
      if (mentionsProject && leftover.length > 25) {
        projects.add(
          ProjectEntry(title: 'University projects', bullets: leftover),
        );
        unparsed.add(leftover);
      } else if (summary.isEmpty) {
        summary = leftover;
      } else {
        summary = '$summary $leftover';
        unparsed.add(leftover);
      }
    }

    // Skills: explicit section tokens plus everything detected in the CV.
    final detected = SkillDatabase.detectSkills(text);
    final skills = <String>[];
    final seen = <String>{};
    for (final skill in [...explicitSkills, ...detected]) {
      if (seen.add(skill.toLowerCase())) skills.add(skill);
    }

    final draft = CvDraft(
      id: CvDraft.newId(),
      title: fullName.isEmpty ? 'Imported CV' : '$fullName (imported)',
      fullName: fullName,
      targetRole: targetRole,
      email: email,
      phone: phone,
      city: city,
      linkedin: linkFor(r'linkedin\.com'),
      github: linkFor(r'github\.com'),
      summary: summary.trim(),
      skills: skills,
      experiences: experiences,
      projects: projects,
      education: education,
      certifications: certifications.join('\n'),
      languages: languages,
    );

    return ParsedCv(
      draft: draft,
      sectionsFound: sectionsFound,
      explicitSkills: explicitSkills,
      unparsedLines: unparsed,
    );
  }

  // --- Line splitting / headings -------------------------------------------

  static List<_Line> _splitLines(String text) {
    final out = <_Line>[];
    var blankBefore = false;
    for (final raw in text.split('\n')) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) {
        blankBefore = true;
        continue;
      }
      out.add(
        _Line(
          trimmed,
          blankBefore: blankBefore,
          indented: raw.startsWith(' ') || raw.startsWith('\t'),
        ),
      );
      blankBefore = false;
    }
    return out;
  }

  /// Returns (section, rest-of-line) when [line] is a heading, including
  /// ALL-CAPS, trailing colon, and inline "Education: BS ..." forms.
  static (_Section, String)? _matchHeading(String line) {
    final cleaned = line
        .replaceFirst(RegExp(r'^[•\-\*#\s]+'), '')
        .replaceAll(RegExp(r'[:\-–—\s]+$'), '')
        .trim();
    final lower = cleaned.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    final direct = _headings[lower];
    if (direct != null) return (direct, '');

    final colon = line.indexOf(':');
    if (colon > 0 && colon <= 32) {
      final prefix = line
          .substring(0, colon)
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'\s+'), ' ');
      final section = _headings[prefix];
      if (section != null) return (section, line.substring(colon + 1));
    }
    return null;
  }

  static bool _looksLikeName(String line) {
    final words = line.split(RegExp(r'\s+'));
    return words.length >= 2 &&
        words.length <= 5 &&
        !line.contains('@') &&
        !line.contains('|') &&
        !RegExp(r'\d').hasMatch(line) &&
        !line.toLowerCase().contains('curriculum') &&
        line.length <= 40 &&
        !_looksLikeRole(line);
  }

  static bool _looksLikeRole(String line) => RegExp(
    r'\b(developer|engineer|designer|analyst|intern|programmer|'
    r'scientist|tester|teacher|doctor|manager|student)\b',
    caseSensitive: false,
  ).hasMatch(line);

  static bool _isContactLine(String line) {
    final lower = line.toLowerCase();
    return line.contains('@') ||
        lower.contains('linkedin.com') ||
        lower.contains('github.com') ||
        lower.contains('http') ||
        RegExp(r'\+?\d[\d\s\-()]{8,}\d').hasMatch(line);
  }

  static bool _looksLikeCity(String line) {
    if (line.contains('@') || RegExp(r'\d').hasMatch(line)) return false;
    final words = line.split(RegExp(r'\s+'));
    if (words.length > 4 || line.length > 32) return false;
    if (line.contains(',')) {
      // "Sahiwal, Pakistan" / "Lahore, Punjab" — short, no sentence verbs.
      return !line.endsWith('.') && !_looksLikeRole(line);
    }
    // A lone capitalised word in the header, e.g. "Sahiwal".
    return words.length == 1 &&
        RegExp(r'^[A-Z][a-zA-Z]+$').hasMatch(line) &&
        !_looksLikeRole(line);
  }

  static String _joinParagraph(List<_Line> lines) => lines
      .map((l) => _stripBullet(l.text))
      .where((l) => l.isNotEmpty)
      .join(' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static List<String> _plainLines(List<_Line> lines) => lines
      .map((l) => _stripBullet(l.text))
      .where((l) => l.isNotEmpty)
      .toList();

  static String _stripBullet(String line) =>
      line.replaceFirst(RegExp(r'^[•·▪◦\-\*\+]\s*'), '').trim();

  static bool _isBullet(String line) =>
      RegExp(r'^[•·▪◦\-\*\+]\s+').hasMatch(line) || line.startsWith('•');

  // --- Dates -----------------------------------------------------------------

  static final RegExp _dateRange = RegExp(
    r'(\b(?:jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*\.?\s+\d{4}'
    r'|\b\d{1,2}/\d{4}|\b\d{4})'
    r'\s*(?:-|–|—|to)\s*'
    r'((?:jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*\.?\s+\d{4}'
    r'|\d{1,2}/\d{4}|\d{4}|present|current|now)',
    caseSensitive: false,
  );

  /// Extracts a date range (or a trailing single year) from [line].
  /// Returns (lineWithoutDates, dates).
  static (String, String) _extractDates(String line) {
    final range = _dateRange.firstMatch(line);
    if (range != null) {
      final dates = range.group(0)!.trim();
      final rest = (line.substring(0, range.start) + line.substring(range.end))
          .replaceAll(RegExp(r'[\s|,\-–—]+$'), '')
          .replaceAll(RegExp(r'^[\s|,\-–—()]+'), '')
          .trim();
      return (rest, dates);
    }
    // Single year only when it sits at the end after a separator, so a
    // title like "Hackathon 2025 Winner" keeps its year.
    final year = RegExp(r'[\s|,\-–—(]((?:19|20)\d{2})\)?\s*$').firstMatch(line);
    if (year != null) {
      final rest = line
          .substring(0, year.start)
          .replaceAll(RegExp(r'[\s|,\-–—(]+$'), '')
          .trim();
      if (rest.isNotEmpty) return (rest, year.group(1)!);
    }
    return (line, '');
  }

  static bool _isDatesOnly(String line) {
    final (rest, dates) = _extractDates(line);
    return dates.isNotEmpty && rest.isEmpty;
  }

  // --- Experience / Projects entries -----------------------------------------

  static List<_Entry> _parseEntries(
    List<_Line> lines, {
    required bool isProject,
  }) {
    final entries = <_Entry>[];
    _Entry? current;

    void startEntry(String titleLine) {
      final entry = _Entry();
      final (withoutDates, dates) = _extractDates(titleLine);
      entry.dates = dates;
      final (title, org) = _splitTitleOrg(withoutDates, isProject: isProject);
      entry.title = title;
      entry.org = org;
      entries.add(entry);
      current = entry;
    }

    for (final line in lines) {
      final text = line.text;
      if (_isBullet(text)) {
        final bullet = _stripBullet(text);
        // Project lists often write each project as one bullet:
        // "• NASA Explorer — Flutter app using NASA APIs; 77 tests".
        if (isProject && _looksLikeProjectBullet(bullet)) {
          final (title, description) = _splitProjectBullet(bullet);
          final entry = _Entry()
            ..title = title
            ..org = SkillDatabase.detectSkills(description).join(', ')
            ..bullets.add(description);
          entries.add(entry);
          current = entry;
          continue;
        }
        if (current == null) {
          current = _Entry();
          entries.add(current!);
        }
        current!.bullets.add(bullet);
        continue;
      }

      if (_isDatesOnly(text)) {
        if (current != null && current!.dates.isEmpty) {
          current!.dates = _extractDates(text).$2;
        }
        continue;
      }

      final isContinuation =
          current != null &&
          current!.bullets.isNotEmpty &&
          (line.indented ||
              RegExp(r'^[a-z]').hasMatch(text) ||
              text.startsWith('and ') ||
              text.startsWith('with '));
      if (isContinuation) {
        final last = current!.bullets.length - 1;
        current!.bullets[last] = '${current!.bullets[last]} $text';
        continue;
      }

      // A long sentence after an entry with no bullets yet is a
      // description bullet, not a new title.
      if (current != null &&
          current!.bullets.isEmpty &&
          text.length > 90 &&
          text.endsWith('.')) {
        current!.bullets.add(text);
        continue;
      }

      startEntry(text);
    }

    return entries.where((e) => !e.isEmpty).toList();
  }

  static bool _looksLikeProjectBullet(String bullet) {
    final separator = RegExp(r'\s[—–]\s|\s-\s|:\s').firstMatch(bullet);
    if (separator == null) return false;
    final title = bullet.substring(0, separator.start).trim();
    final words = title.split(RegExp(r'\s+'));
    if (words.isEmpty || words.length > 5) return false;
    // Achievement bullets start with a verb; project titles do not.
    const verbs = {
      'built',
      'developed',
      'designed',
      'created',
      'launched',
      'improved',
      'implemented',
      'managed',
      'led',
      'tested',
      'deployed',
      'fixed',
      'automated',
      'delivered',
      'maintained',
      'collaborated',
    };
    return !verbs.contains(words.first.toLowerCase());
  }

  static (String, String) _splitProjectBullet(String bullet) {
    final separator = RegExp(r'\s[—–]\s|\s-\s|:\s').firstMatch(bullet)!;
    return (
      bullet.substring(0, separator.start).trim(),
      bullet.substring(separator.end).trim(),
    );
  }

  /// Splits "Title, Organisation", "Title at Org", "Title | Org",
  /// "Title (Org)" and project "Title (Tech)".
  static (String, String) _splitTitleOrg(
    String line, {
    required bool isProject,
  }) {
    var title = line.trim();
    var org = '';

    final paren = RegExp(r'^(.*?)\s*\(([^)]+)\)\s*$').firstMatch(title);
    if (paren != null && paren.group(1)!.trim().isNotEmpty) {
      title = paren.group(1)!.trim();
      org = paren.group(2)!.trim();
      return (title, org);
    }

    for (final separator in [' | ', ' — ', ' – ', ' - ']) {
      final index = title.indexOf(separator);
      if (index > 0) {
        org = title.substring(index + separator.length).trim();
        title = title.substring(0, index).trim();
        return (title, org);
      }
    }

    final at = RegExp(r'\s+at\s+', caseSensitive: false).firstMatch(title);
    if (at != null && !isProject) {
      org = title.substring(at.end).trim();
      title = title.substring(0, at.start).trim();
      return (title, org);
    }

    final comma = title.indexOf(',');
    if (comma > 0) {
      org = title.substring(comma + 1).trim();
      title = title.substring(0, comma).trim();
    }
    return (title, org);
  }

  // --- Education ---------------------------------------------------------------

  static List<EducationEntry> _parseEducation(List<_Line> lines) {
    final entries = <EducationEntry>[];
    String degree = '', institution = '', years = '', details = '';

    void flush() {
      if (degree.isEmpty && institution.isEmpty && details.isEmpty) return;
      entries.add(
        EducationEntry(
          degree: degree,
          institution: institution,
          years: years,
          details: details,
        ),
      );
      degree = institution = years = details = '';
    }

    final degreePattern = RegExp(
      r'\b(bs|ms|bsc|msc|b\.?s|m\.?s|bachelor|master|phd|intermediate|'
      r'matric|fsc|ics|bba|mba|degree|diploma)\b',
      caseSensitive: false,
    );
    final institutionPattern = RegExp(
      r'\b(university|college|school|institute|academy)\b',
      caseSensitive: false,
    );
    final detailPattern = RegExp(
      r'\b(cgpa|gpa|coursework|honours|honors|thesis|relevant)\b',
      caseSensitive: false,
    );

    for (final line in lines) {
      final text = _stripBullet(line.text);
      if (text.isEmpty) continue;
      if (_isDatesOnly(text)) {
        if (years.isEmpty) years = _extractDates(text).$2;
        continue;
      }
      if (detailPattern.hasMatch(text) && !degreePattern.hasMatch(text)) {
        details = details.isEmpty ? text : '$details. $text';
        continue;
      }
      if (degreePattern.hasMatch(text)) {
        if (degree.isNotEmpty) flush();
        final (withoutDates, dates) = _extractDates(text);
        years = dates;
        final parts = withoutDates
            .split(',')
            .map((p) => p.trim())
            .where((p) => p.isNotEmpty)
            .toList();
        if (parts.isEmpty) continue;
        degree = parts.first;
        if (parts.length > 1) institution = parts.sublist(1).join(', ');
        final cgpa = RegExp(
          r'\b(cgpa|gpa)\s*:?\s*[\d.]+',
          caseSensitive: false,
        ).firstMatch(text);
        if (cgpa != null && details.isEmpty) details = cgpa.group(0)!;
        continue;
      }
      if (institutionPattern.hasMatch(text)) {
        final (withoutDates, dates) = _extractDates(text);
        if (institution.isEmpty) {
          institution = withoutDates;
          if (years.isEmpty) years = dates;
        } else {
          flush();
          institution = withoutDates;
          years = dates;
        }
        continue;
      }
      // Anything else in Education is detail text for the current entry.
      details = details.isEmpty ? text : '$details. $text';
    }
    flush();
    return entries;
  }

  // --- Skills section ------------------------------------------------------------

  static List<String> _parseSkillsSection(List<_Line> lines) {
    final skills = <String>[];
    final seen = <String>{};
    for (final line in lines) {
      var text = _stripBullet(line.text);
      // Category prefix: "Languages: Python, C++" — keep the tokens only.
      final colon = text.indexOf(':');
      if (colon > 0 && colon <= 28) {
        text = text.substring(colon + 1);
      }
      for (final rawToken in text.split(RegExp(r'[,|;•·]'))) {
        var token = rawToken.trim().replaceAll(RegExp(r'\.$'), '').trim();
        if (token.isEmpty || token.length > 40) continue;
        if (token.split(RegExp(r'\s+')).length > 4) continue;
        // Canonicalise known spellings ("React.js" -> React).
        final detected = SkillDatabase.detectSkills(token);
        if (detected.length == 1) token = detected.first;
        if (seen.add(token.toLowerCase())) skills.add(token);
      }
    }
    return skills;
  }
}

class _Entry {
  String title = '';
  String org = '';
  String dates = '';
  final List<String> bullets = [];

  bool get isEmpty =>
      title.isEmpty && org.isEmpty && dates.isEmpty && bullets.isEmpty;

  ExperienceEntry toExperience() => ExperienceEntry(
    title: title,
    organisation: org,
    dates: dates,
    bullets: bullets.join('\n'),
  );

  ProjectEntry toProject() => ProjectEntry(
    title: title,
    tech: org,
    dates: dates,
    bullets: bullets.join('\n'),
  );
}
