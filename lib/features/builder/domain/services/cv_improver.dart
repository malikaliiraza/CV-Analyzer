import '../../../analyzer/domain/models/cv_analysis.dart';
import '../../../analyzer/domain/services/cv_analyzer.dart';
import '../../../analyzer/domain/services/job_match.dart';
import '../models/cv_draft.dart';
import 'cv_importer.dart';
import 'cv_text_builder.dart';

/// The result of "Make my CV best": the improved draft plus an honest
/// report of what was fixed automatically and what still needs the user.
class ImprovementReport {
  const ImprovementReport({
    required this.draft,
    required this.changesMade,
    required this.stillToFix,
    required this.beforeScore,
    required this.afterScore,
  });

  final CvDraft draft;

  /// Concrete, truthful descriptions of automatic fixes.
  final List<String> changesMade;

  /// Things only the user can fix. Never auto-filled, never invented.
  final List<String> stillToFix;

  /// ATS score of the uploaded CV.
  final int beforeScore;

  /// ATS score of the improved draft's generated plain text.
  final int afterScore;
}

/// "Make my CV best" — rebuilds an uploaded CV in ATS format and applies
/// every fix that is safe to automate.
///
/// Safe fixes only: standard structure/headings, contact at the top, a
/// summary generated from facts already in the CV (when missing or
/// generic), skills already claimed anywhere in the CV grouped into the
/// Skills section, bullet clean-up with a small safe verb map, normalised
/// dates and links. Numbers, skills, experience and achievements are
/// NEVER invented — those go to [ImprovementReport.stillToFix], including
/// missing job-description skills, which are reported, never auto-added.
class CvImprover {
  static ImprovementReport improve(
    CvDraft parsed,
    CvAnalysis analysis, {
    String? jobDescription,
    String? originalText,
  }) {
    final metadata = originalText == null
        ? null
        : CvImporter.parse(originalText);
    final changes = <String>[];
    final stillToFix = <String>[];

    var draft = parsed;

    // --- Target role from best fit (only when there is real evidence) ----
    var targetRole = draft.targetRole.trim();
    if (targetRole.isEmpty) {
      final best = analysis.bestRoleFit;
      if (best != null && best.percent >= 20) {
        targetRole = best.role.title;
        changes.add(
          'Set your target role to ${best.role.title}, your '
          'best role fit',
        );
      }
    }
    draft = draft.copyWith(targetRole: targetRole);

    // --- Skills: everything already claimed, deduped -----------------------
    final detected = analysis.foundSkills;
    final skills = <String>[];
    final seenSkills = <String>{};
    for (final skill in [...draft.skills, ...detected]) {
      if (seenSkills.add(skill.toLowerCase())) skills.add(skill);
    }
    final explicitCount = metadata?.explicitSkills.length;
    if (explicitCount != null && skills.length > explicitCount) {
      changes.add(
        'Added ${skills.length - explicitCount} skill(s) your CV already '
        'mentioned into the Skills section',
      );
    }
    draft = draft.copyWith(skills: skills);

    // --- Bullets: clean, dedupe, safe verb rewrites -------------------------
    var rewritten = 0;
    var duplicatesRemoved = 0;
    (String, int, int) cleanBullets(String raw) {
      final out = <String>[];
      final seen = <String>{};
      var rewrites = 0;
      var dupes = 0;
      for (final line in raw.split('\n')) {
        final cleaned = _cleanBullet(line);
        if (cleaned.$1.isEmpty) continue;
        if (!seen.add(cleaned.$1.toLowerCase())) {
          dupes++;
          continue;
        }
        if (cleaned.$2) rewrites++;
        out.add(cleaned.$1);
      }
      return (out.join('\n'), rewrites, dupes);
    }

    final experiences = <ExperienceEntry>[];
    for (final e in draft.experiences) {
      final (bullets, r, d) = cleanBullets(e.bullets);
      rewritten += r;
      duplicatesRemoved += d;
      experiences.add(
        ExperienceEntry(
          title: e.title.trim(),
          organisation: e.organisation.trim(),
          dates: _normaliseDates(e.dates),
          bullets: bullets,
        ),
      );
    }
    final projects = <ProjectEntry>[];
    for (final p in draft.projects) {
      final (bullets, r, d) = cleanBullets(p.bullets);
      rewritten += r;
      duplicatesRemoved += d;
      projects.add(
        ProjectEntry(
          title: p.title.trim(),
          tech: p.tech.trim(),
          dates: _normaliseDates(p.dates),
          bullets: bullets,
        ),
      );
    }
    final education = [
      for (final e in draft.education)
        EducationEntry(
          degree: e.degree.trim(),
          institution: e.institution.trim(),
          years: _normaliseDates(e.years),
          details: e.details.trim(),
        ),
    ];
    draft = draft.copyWith(
      experiences: experiences,
      projects: projects,
      education: education,
    );
    if (rewritten > 0) {
      changes.add(
        'Rewrote $rewritten bullet(s) to start with a strong action verb',
      );
    }
    if (duplicatesRemoved > 0) {
      changes.add('Removed $duplicatesRemoved duplicate bullet(s)');
    }

    // --- Dates / links -------------------------------------------------------
    final datesChanged = [
      for (var i = 0; i < experiences.length; i++)
        if (experiences[i].dates != parsed.experiences[i].dates) 1,
      for (var i = 0; i < projects.length; i++)
        if (projects[i].dates != parsed.projects[i].dates) 1,
      for (var i = 0; i < education.length; i++)
        if (education[i].years != parsed.education[i].years) 1,
    ].length;
    if (datesChanged > 0) {
      changes.add(
        'Standardised $datesChanged date range(s), '
        'for example "2024-2028" to "2024 - 2028"',
      );
    }
    final linkedin = _cleanLink(draft.linkedin);
    final github = _cleanLink(draft.github);
    if (linkedin != draft.linkedin || github != draft.github) {
      changes.add('Cleaned your profile links to a consistent form');
    }
    draft = draft.copyWith(linkedin: linkedin, github: github);

    // --- Summary ---------------------------------------------------------------
    final originalSummary = draft.summary.trim();
    var summaryGenerated = false;
    if (_summaryIsWeak(originalSummary)) {
      final generated = _generateSummary(draft);
      if (generated.isNotEmpty && generated != originalSummary) {
        draft = draft.copyWith(summary: generated);
        summaryGenerated = true;
        changes.add(
          originalSummary.isEmpty
              ? 'Added a Professional Summary from your role, skills and '
                    'education already in the CV'
              : 'Rewrote the generic summary using your role, skills and '
                    'education already in the CV',
        );
      }
    } else {
      final tidied = _tidySummary(originalSummary);
      if (tidied != originalSummary) {
        draft = draft.copyWith(summary: tidied);
        changes.add('Tidied your summary punctuation and spacing');
      }
    }

    // --- Structure changes (truthful, from the export format) -----------------
    final recovered = <String>[
      if (experiences.isNotEmpty)
        '${experiences.length} experience ${experiences.length == 1 ? 'entry' : 'entries'}',
      if (projects.isNotEmpty)
        '${projects.length} project${projects.length == 1 ? '' : 's'}',
      if (education.isNotEmpty)
        '${education.length} education ${education.length == 1 ? 'entry' : 'entries'}',
    ];
    if (recovered.isNotEmpty) {
      changes.insert(
        0,
        'Recovered ${recovered.join(', ')} from your uploaded CV',
      );
    }
    changes.add(
      'Rebuilt the CV in a single-column ATS format with standard section '
      'headings (Professional Summary, Skills, Experience, Projects, '
      'Education)',
    );
    if (draft.email.trim().isNotEmpty ||
        draft.phone.trim().isNotEmpty ||
        draft.linkedin.trim().isNotEmpty ||
        draft.github.trim().isNotEmpty) {
      changes.add(
        'Placed your contact details at the top, in the body of '
        'the CV where an ATS reads them',
      );
    }
    if (skills.isNotEmpty) {
      final groups = CvTextBuilder.groupedSkills(skills).length;
      changes.add(
        'Grouped ${skills.length} skill(s) by category '
        '($groups group${groups == 1 ? '' : 's'}) in the Skills section',
      );
    }

    // Title for the saved draft.
    draft = draft.copyWith(
      title: draft.fullName.trim().isEmpty
          ? 'Improved CV'
          : '${draft.fullName.trim()} - Improved CV',
      updatedAt: DateTime.now(),
    );

    // --- Still to fix (never invented) -----------------------------------------
    if (draft.fullName.trim().isEmpty) {
      stillToFix.add('Add your full name at the top of the CV');
    }
    if (draft.targetRole.trim().isEmpty) {
      stillToFix.add('Add the target role you are applying for');
    }
    if (draft.email.trim().isEmpty) {
      stillToFix.add('Add your email address so recruiters can reach you');
    }
    if (draft.phone.trim().isEmpty) {
      stillToFix.add(
        'Add your phone number — most Pakistani recruiters '
        'call or WhatsApp first',
      );
    }
    if (draft.linkedin.trim().isEmpty && draft.github.trim().isEmpty) {
      stillToFix.add('Add a LinkedIn or GitHub link that proves your work');
    }
    if (summaryGenerated) {
      stillToFix.add(
        'Review the generated summary and edit it so it '
        'sounds like you',
      );
    }

    final allBullets = [
      for (final e in experiences)
        ...e.bullets.split('\n').where((b) => b.trim().isNotEmpty),
      for (final p in projects)
        ...p.bullets.split('\n').where((b) => b.trim().isNotEmpty),
    ];
    final bulletsWithoutNumbers = allBullets
        .where((b) => !RegExp(r'\d').hasMatch(b))
        .length;
    if (allBullets.isNotEmpty && bulletsWithoutNumbers > 0) {
      stillToFix.add(
        'Add a number to $bulletsWithoutNumbers bullet(s): users, %, '
        'counts — only numbers you can defend in an interview',
      );
    }
    if (experiences.isEmpty && projects.isEmpty) {
      stillToFix.add(
        'Add Experience or Projects with bullets — students '
        'without jobs should list 2-3 real projects',
      );
    }
    if (education.isEmpty) {
      stillToFix.add('Add your Education: degree, institution and years');
    }
    if (skills.length < 6) {
      stillToFix.add(
        'Name more of the tools you actually used — the CV '
        'currently shows ${skills.length} skill(s)',
      );
    }

    // Missing skills: job description first, then best-fit role.
    final jd = jobDescription?.trim() ?? '';
    if (jd.isNotEmpty) {
      final match = JobMatch.matchSkills(skills, jd);
      if (match.missingSkills.isNotEmpty) {
        stillToFix.add(
          'The job description asks for ${match.missingSkills.join(', ')} '
          '— add only if you genuinely have them',
        );
      }
    }
    final best = analysis.bestRoleFit;
    if (best != null && best.missingSkills.isNotEmpty) {
      final missing = best.missingSkills
          .where((s) => !skills.contains(s))
          .toList();
      if (missing.isNotEmpty) {
        stillToFix.add(
          'For ${best.role.title}, the missing skills are '
          '${missing.join(', ')} — add only if you genuinely have them',
        );
      }
    }

    final afterText = CvTextBuilder.plainText(draft);
    final afterAnalysis = CvAnalyzer.analyze(afterText);
    if (afterAnalysis.wordCount < 150) {
      stillToFix.add(
        'Your CV is very short (${afterAnalysis.wordCount} words). Aim '
        'for 250-600 words: add project details and achievements',
      );
    } else if (afterAnalysis.wordCount > 900) {
      stillToFix.add(
        'Your CV is very long (${afterAnalysis.wordCount} words). Aim '
        'for under 900 words — one page for a student CV',
      );
    }
    final unparsed = metadata?.unparsedLines ?? const <String>[];
    if (unparsed.isNotEmpty) {
      stillToFix.add(
        'Check the placement of ${unparsed.length} line(s) that had no '
        'clear section in your uploaded CV — they were kept visible in '
        'the builder',
      );
    }

    return ImprovementReport(
      draft: draft,
      changesMade: changes,
      stillToFix: stillToFix,
      beforeScore: analysis.score,
      afterScore: afterAnalysis.score,
    );
  }

  // --- Summary -----------------------------------------------------------------

  static bool _summaryIsWeak(String summary) {
    final trimmed = summary.trim();
    if (trimmed.isEmpty) return true;
    final words = trimmed.split(RegExp(r'\s+')).length;
    if (words < 12) return true;
    final lower = trimmed.toLowerCase();
    const genericMarkers = [
      'hardworking',
      'hard working',
      'honest',
      'want a job',
      'good company',
      'i am a student',
      'i know computer',
      'learn fast',
      'good at studies',
      'seeking a challenging',
      'dynamic environment',
      'team player',
      'self-motivated',
      'self motivated',
    ];
    return genericMarkers.any(lower.contains);
  }

  /// Summary from facts already in the draft only. No digits are added
  /// beyond what the draft itself contains (degree names, role, skills,
  /// project titles).
  static String _generateSummary(CvDraft draft) {
    // Reuse the builder helper, then make sure a student with only
    // education still gets a concrete, honest opener.
    final generated = CvTextBuilder.generateSummary(draft);
    return generated.trim();
  }

  static String _tidySummary(String summary) {
    var out = summary.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (out.isNotEmpty) {
      out = out[0].toUpperCase() + out.substring(1);
      if (!RegExp(r'[.!?]$').hasMatch(out)) out = '$out.';
    }
    return out;
  }

  // --- Bullets -------------------------------------------------------------------

  static const Map<String, String> _ingToPast = {
    'developing': 'Developed',
    'designing': 'Designed',
    'building': 'Built',
    'creating': 'Created',
    'managing': 'Managed',
    'testing': 'Tested',
    'maintaining': 'Maintained',
    'implementing': 'Implemented',
    'leading': 'Led',
    'improving': 'Improved',
    'launching': 'Launched',
    'automating': 'Automated',
    'writing': 'Wrote',
    'fixing': 'Fixed',
    'deploying': 'Deployed',
    'collaborating': 'Collaborated',
    'presenting': 'Presented',
    'mentoring': 'Mentored',
    'organizing': 'Organized',
    'organising': 'Organized',
    'analyzing': 'Analyzed',
    'analysing': 'Analyzed',
    'supporting': 'Supported',
    'assisting': 'Assisted',
    'handling': 'Handled',
    'delivering': 'Delivered',
    'shipping': 'Shipped',
    'solving': 'Solved',
    'working': 'Worked',
  };

  static const Map<String, String> _pastVerbs = {
    'developed': 'Developed',
    'built': 'Built',
    'designed': 'Designed',
    'created': 'Created',
    'launched': 'Launched',
    'improved': 'Improved',
    'implemented': 'Implemented',
    'managed': 'Managed',
    'led': 'Led',
    'tested': 'Tested',
    'deployed': 'Deployed',
    'fixed': 'Fixed',
    'automated': 'Automated',
    'delivered': 'Delivered',
    'maintained': 'Maintained',
    'collaborated': 'Collaborated',
    'presented': 'Presented',
    'mentored': 'Mentored',
    'shipped': 'Shipped',
    'solved': 'Solved',
    'wrote': 'Wrote',
    'organized': 'Organized',
    'organised': 'Organized',
  };

  /// Returns (cleaned bullet, wasRewritten).
  static (String, bool) _cleanBullet(String raw) {
    var text = raw
        .trim()
        .replaceFirst(RegExp(r'^[•·▪◦\-\*\+]\s*'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (text.isEmpty) return ('', false);
    var rewritten = false;

    // "Responsible for developing X" -> "Developed X"
    final responsible = RegExp(
      r'^responsible for (\w+ing)\b\s*(.*)$',
      caseSensitive: false,
    ).firstMatch(text);
    if (responsible != null) {
      final past = _ingToPast[responsible.group(1)!.toLowerCase()];
      if (past != null) {
        text = '$past ${responsible.group(2)!}'.trim();
        rewritten = true;
      }
    }

    // "Worked on developing X" -> "Developed X"
    if (!rewritten) {
      final workedOn = RegExp(
        r'^worked on (\w+ing)\b\s*(.*)$',
        caseSensitive: false,
      ).firstMatch(text);
      if (workedOn != null) {
        final past = _ingToPast[workedOn.group(1)!.toLowerCase()];
        if (past != null) {
          text = '$past ${workedOn.group(2)!}'.trim();
          rewritten = true;
        }
      }
    }

    // "I developed X" / "I have developed X" -> "Developed X"
    if (!rewritten) {
      final pronoun = RegExp(
        r'^i (?:have |had )?(\w+)\b\s*(.*)$',
        caseSensitive: false,
      ).firstMatch(text);
      if (pronoun != null) {
        final past = _pastVerbs[pronoun.group(1)!.toLowerCase()];
        if (past != null) {
          text = '$past ${pronoun.group(2)!}'.trim();
          rewritten = true;
        }
      }
    }

    // Capitalise first letter; consistent trailing punctuation (no full
    // stop at the end of a bullet).
    text = text[0].toUpperCase() + text.substring(1);
    text = text.replaceAll(RegExp(r'\.+$'), '').trim();
    return (text, rewritten);
  }

  // --- Dates / links ---------------------------------------------------------------

  static String _normaliseDates(String dates) {
    var out = dates.trim().replaceAll(RegExp(r'\s+'), ' ');
    out = out.replaceAllMapped(
      RegExp(
        r'(\d{4})\s*[-–—]\s*(\d{4}|present|current)',
        caseSensitive: false,
      ),
      (m) => '${m.group(1)} - ${_titleCaseWord(m.group(2)!)}',
    );
    out = out.replaceAllMapped(
      RegExp(r'(\d{4})\s+to\s+(present|current|\d{4})', caseSensitive: false),
      (m) => '${m.group(1)} - ${_titleCaseWord(m.group(2)!)}',
    );
    out = out.replaceAllMapped(
      RegExp(
        r'((?:jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*\.?\s+\d{4})'
        r'\s*(?:-|–|—|to)\s*'
        r'((?:jan|feb|mar|apr|may|jun|jul|aug|sep|sept|oct|nov|dec)[a-z]*\.?\s+\d{4}|present|current)',
        caseSensitive: false,
      ),
      (m) =>
          '${_titleCaseMonth(m.group(1)!)} - ${_titleCaseMonth(m.group(2)!)}',
    );
    return out;
  }

  static String _titleCaseWord(String word) => word.isEmpty
      ? word
      : word[0].toUpperCase() + word.substring(1).toLowerCase();

  static String _titleCaseMonth(String value) {
    final parts = value.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return _titleCaseWord(parts.first);
    return '${_titleCaseWord(parts.first.replaceAll('.', ''))} ${parts.last}';
  }

  static String _cleanLink(String link) {
    var out = link.trim();
    out = out.replaceFirst(RegExp(r'^https?://', caseSensitive: false), '');
    out = out.replaceFirst(RegExp(r'^www\.', caseSensitive: false), '');
    out = out.replaceAll(RegExp(r'[\s|.,;]+$'), '');
    return out;
  }
}
