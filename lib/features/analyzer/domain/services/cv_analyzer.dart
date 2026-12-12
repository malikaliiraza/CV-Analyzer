import '../../data/role_definitions.dart';
import '../../data/skill_database.dart';
import '../models/cv_analysis.dart';

/// Rule-based CV analyser — no AI model, no API key, no network.
///
/// The ATS-style score (0-100) is the sum of six honest, checkable parts
/// whose maxima total exactly 100: contact info (15), sections (25),
/// skills found (25), quantified achievements (15), action verbs (10) and
/// format (10). Every part is shown on the result page, so the score is
/// never a mystery number.
class CvAnalyzer {
  static const int maxScore = 100;

  static CvAnalysis analyze(String text) {
    final normalized = text.toLowerCase();
    final words = text
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    // --- Contact -----------------------------------------------------------
    final hasEmail = RegExp(r'[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}')
        .hasMatch(normalized);
    // A phone number is 10-13 digits once spaces, dashes and brackets are
    // stripped — so a session range like 2024-2028 (8 digits) never counts.
    final hasPhone = RegExp(r'\+?[\d][\d\s\-()]{8,}\d')
        .allMatches(text)
        .any((m) {
          final digits = m.group(0)!.replaceAll(RegExp(r'\D'), '');
          return digits.length >= 10 && digits.length <= 13;
        });
    final hasLink =
        normalized.contains('linkedin.com') ||
        normalized.contains('github.com') ||
        normalized.contains('http');
    final contactScore =
        (hasEmail ? 5 : 0) + (hasPhone ? 5 : 0) + (hasLink ? 5 : 0);

    // --- Sections ----------------------------------------------------------
    final sections = <String, bool>{
      'Summary': RegExp(r'\b(summary|objective|profile|about me)\b')
          .hasMatch(normalized),
      'Experience / Projects': RegExp(
        r'\b(experience|work history|employment|projects|internship)\b',
      ).hasMatch(normalized),
      'Education': RegExp(
        r'\b(education|academic|degree|university|college|bs |b\.?s\.?c|bachelor)\b',
      ).hasMatch(normalized),
      'Skills': RegExp(r'\b(skills|technical skills|technologies|tech stack)\b')
          .hasMatch(normalized),
    };
    final sectionScore =
        (sections['Summary']! ? 5 : 0) +
        (sections['Experience / Projects']! ? 8 : 0) +
        (sections['Education']! ? 5 : 0) +
        (sections['Skills']! ? 7 : 0);

    // --- Skills ------------------------------------------------------------
    final foundSkills = SkillDatabase.detectSkills(text);
    // 25 points: full marks at 10 detected skills, scaled evenly.
    final skillScore = ((foundSkills.length.clamp(0, 10)) * 25 / 10).round();
    final skillsByCategory = <String, int>{};
    for (final skill in foundSkills) {
      final category = SkillDatabase.categories[skill] ?? 'Other';
      skillsByCategory[category] = (skillsByCategory[category] ?? 0) + 1;
    }

    // --- Quantified achievements -------------------------------------------
    // Numbers with a % sign, currency, "x" multipliers, or a plain number
    // next to a scale word ("users", "students", "sales", "time").
    final quantifiedMatches = RegExp(
      r'(\d+\s*%|\d+\s*(rs\.?|pkr|usd|\$)|'
      r'\b\d+\+?\s*(users|students|customers|sales|projects|team members|people)\b|'
      r'\b(increased|reduced|improved|grew|cut|saved|raised)\b[^.]{0,40}?\d+)',
    ).allMatches(normalized);
    final quantifiedCount = quantifiedMatches.length;
    // 15 points: 3 per number-backed achievement, up to five.
    final quantifiedScore = (quantifiedCount.clamp(0, 5)) * 3;

    // --- Action verbs --------------------------------------------------------
    const actionVerbs = [
      'built',
      'developed',
      'designed',
      'led',
      'created',
      'implemented',
      'improved',
      'launched',
      'managed',
      'delivered',
      'automated',
      'optimized',
      'organized',
      'achieved',
      'increased',
      'reduced',
      'collaborated',
      'presented',
      'mentored',
      'shipped',
      'fixed',
      'tested',
      'deployed',
      'maintained',
      'solved',
    ];
    var actionVerbCount = 0;
    for (final verb in actionVerbs) {
      if (RegExp(r'\b' + verb + r'\b').hasMatch(normalized)) {
        actionVerbCount++;
      }
    }
    final actionVerbScore = (actionVerbCount.clamp(0, 5)) * 2;

    // --- Format --------------------------------------------------------------
    final bulletCount = RegExp(r'(^|\n)\s*[•\-\*]\s').allMatches(text).length;
    final bulletScore = bulletCount >= 3 ? 5 : (bulletCount > 0 ? 2 : 0);
    final wordCount = words.length;
    final lengthScore = (wordCount >= 250 && wordCount <= 900)
        ? 5
        : ((wordCount >= 150 && wordCount < 250) ||
              (wordCount > 900 && wordCount <= 1200))
        ? 3
        : 0;
    final formatScore = bulletScore + lengthScore;

    // --- Total + verdict -----------------------------------------------------
    final score =
        (contactScore +
                sectionScore +
                skillScore +
                quantifiedScore +
                actionVerbScore +
                formatScore)
            .clamp(0, maxScore);
    final verdict = score >= 80
        ? 'Strong — ready to send'
        : score >= 60
        ? 'Good — a few fixes away'
        : score >= 40
        ? 'Needs work'
        : 'Needs a rewrite';

    final scoreSections = [
      ScoreSection(
        label: 'Contact info',
        earned: contactScore,
        max: 15,
        detail: [
          if (hasEmail) 'email',
          if (hasPhone) 'phone',
          if (hasLink) 'profile link',
        ].join(', ').ifEmpty('no email, phone or link found'),
      ),
      ScoreSection(
        label: 'Sections',
        earned: sectionScore,
        max: 25,
        detail:
            '${sections.entries.where((e) => e.value).length} of 4 sections present',
      ),
      ScoreSection(
        label: 'Skills found',
        earned: skillScore,
        max: 25,
        detail: '${foundSkills.length} skills detected',
      ),
      ScoreSection(
        label: 'Quantified results',
        earned: quantifiedScore,
        max: 15,
        detail: '$quantifiedCount number-backed achievement(s)',
      ),
      ScoreSection(
        label: 'Action verbs',
        earned: actionVerbScore,
        max: 10,
        detail: '$actionVerbCount strong verbs used',
      ),
      ScoreSection(
        label: 'Format',
        earned: formatScore,
        max: 10,
        detail: '$bulletCount bullet(s), $wordCount words',
      ),
    ];

    // --- Role fits -----------------------------------------------------------
    final roleFits = RoleDefinitions.all.map((role) {
      final matched = role.requiredSkills
          .where((s) => foundSkills.contains(s))
          .toList();
      final missing = role.requiredSkills
          .where((s) => !foundSkills.contains(s))
          .toList();
      final percent = role.requiredSkills.isEmpty
          ? 0
          : ((matched.length / role.requiredSkills.length) * 100).round();
      return RoleFit(
        role: role,
        matchedSkills: matched,
        missingSkills: missing,
        percent: percent,
      );
    }).toList()..sort((a, b) => b.percent.compareTo(a.percent));

    // --- Suggestions -----------------------------------------------------------
    final suggestions = _buildSuggestions(
      hasEmail: hasEmail,
      hasPhone: hasPhone,
      hasLink: hasLink,
      sections: sections,
      wordCount: wordCount,
      bulletCount: bulletCount,
      quantifiedCount: quantifiedCount,
      actionVerbCount: actionVerbCount,
      foundSkills: foundSkills,
      roleFits: roleFits,
    );

    return CvAnalysis(
      score: score,
      verdict: verdict,
      wordCount: wordCount,
      hasEmail: hasEmail,
      hasPhone: hasPhone,
      hasLink: hasLink,
      sections: sections,
      foundSkills: foundSkills,
      skillsByCategory: skillsByCategory,
      quantifiedCount: quantifiedCount,
      actionVerbCount: actionVerbCount,
      bulletCount: bulletCount,
      scoreSections: scoreSections,
      roleFits: roleFits,
      suggestions: suggestions,
    );
  }

  static List<Suggestion> _buildSuggestions({
    required bool hasEmail,
    required bool hasPhone,
    required bool hasLink,
    required Map<String, bool> sections,
    required int wordCount,
    required int bulletCount,
    required int quantifiedCount,
    required int actionVerbCount,
    required List<String> foundSkills,
    required List<RoleFit> roleFits,
  }) {
    final out = <Suggestion>[];

    if (!hasEmail) {
      out.add(
        const Suggestion(
          title: 'Add your email address',
          detail: 'Put a professional email at the top of the CV so a recruiter can reach you without hunting for it.',
          priority: 'high',
        ),
      );
    }
    if (!hasPhone) {
      out.add(
        const Suggestion(
          title: 'Add your phone number',
          detail: 'Most Pakistani recruiters call or WhatsApp first — a missing number loses interviews.',
          priority: 'high',
        ),
      );
    }
    if (!hasLink) {
      out.add(
        const Suggestion(
          title: 'Add a LinkedIn or GitHub link',
          detail: 'One link proves the work exists. GitHub matters most for developer roles; LinkedIn for everything else.',
          priority: 'medium',
        ),
      );
    }
    if (sections['Summary'] != true) {
      out.add(
        const Suggestion(
          title: 'Add a 2–3 line summary',
          detail: 'One short paragraph at the top: who you are, what you build, and what role you want. Recruiters read this first.',
          priority: 'high',
        ),
      );
    }
    if (sections['Experience / Projects'] != true) {
      out.add(
        const Suggestion(
          title: 'Add Experience or Projects',
          detail: 'Students without jobs should list 2–3 real projects with what each one does and what you built in it.',
          priority: 'high',
        ),
      );
    }
    if (sections['Education'] != true) {
      out.add(
        const Suggestion(
          title: 'Add your Education section',
          detail: 'Degree, university and expected graduation year — recruiters filter on this for internships.',
          priority: 'medium',
        ),
      );
    }
    if (sections['Skills'] != true) {
      out.add(
        const Suggestion(
          title: 'Add a Skills section',
          detail: 'A short list of the tools you actually used, grouped (Languages, Frameworks, Tools) so an ATS can parse it.',
          priority: 'high',
        ),
      );
    }
    if (wordCount < 150) {
      out.add(
        Suggestion(
          title: 'Your CV is very short ($wordCount words)',
          detail: 'Aim for 250–600 words: a summary, 2–3 projects and a skills list. Under 150 words looks unfinished.',
          priority: 'high',
        ),
      );
    } else if (wordCount > 900) {
      out.add(
        Suggestion(
          title: 'Your CV is very long ($wordCount words)',
          detail: 'Aim for under 900 words — one page for a student CV. Cut older or irrelevant detail first.',
          priority: 'medium',
        ),
      );
    }
    if (bulletCount < 3) {
      out.add(
        const Suggestion(
          title: 'Use bullet points',
          detail: 'Bullets are scanned faster than paragraphs. One bullet per achievement, starting with an action verb.',
          priority: 'medium',
        ),
      );
    }
    if (quantifiedCount == 0) {
      out.add(
        const Suggestion(
          title: 'Add numbers to your achievements',
          detail: '“Built a finance app” is forgettable; “Built a finance app used by 40 students, with 12 expense categories” is proof. Add users, counts or percentages.',
          priority: 'high',
        ),
      );
    }
    if (actionVerbCount < 3) {
      out.add(
        const Suggestion(
          title: 'Start bullets with action verbs',
          detail: 'Built, developed, designed, launched, improved — strong verbs show ownership instead of “responsible for”.',
          priority: 'medium',
        ),
      );
    }

    final best = roleFits.isEmpty ? null : roleFits.first;
    if (best != null && best.percent < 100) {
      final missing = best.missingSkills.take(3).join(', ');
      out.add(
        Suggestion(
          title: 'For ${best.role.title}: learn $missing',
          detail:
              'Your best role fit is ${best.role.title} at ${best.percent}%. Closing the gap on ${best.missingSkills.join(', ')} is the fastest way to a higher match.',
          priority: 'medium',
        ),
      );
    }
    if (foundSkills.length < 5) {
      out.add(
        Suggestion(
          title: 'Name more of the tools you used',
          detail:
              'Only ${foundSkills.length} skill(s) were detected. Name the languages, frameworks and tools in each project — ATS software screens on these exact words.',
          priority: 'medium',
        ),
      );
    }

    const order = {'high': 0, 'medium': 1, 'low': 2};
    out.sort((a, b) => order[a.priority]!.compareTo(order[b.priority]!));
    return out;
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
