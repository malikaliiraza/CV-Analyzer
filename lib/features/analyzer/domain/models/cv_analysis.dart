import '../../data/role_definitions.dart';

/// One concrete, fixable suggestion produced by the analysis.
class Suggestion {
  const Suggestion({
    required this.title,
    required this.detail,
    required this.priority,
  });

  final String title;
  final String detail;

  /// 'high', 'medium' or 'low' — shown as a coloured tag on the result page.
  final String priority;
}

/// How well the CV fits one target role.
class RoleFit {
  const RoleFit({
    required this.role,
    required this.matchedSkills,
    required this.missingSkills,
    required this.percent,
  });

  final RoleDefinition role;
  final List<String> matchedSkills;
  final List<String> missingSkills;

  /// 0-100: matched required skills / all required skills.
  final int percent;
}

/// One scored section of the ATS score, shown as a bar on the result page.
class ScoreSection {
  const ScoreSection({
    required this.label,
    required this.earned,
    required this.max,
    required this.detail,
  });

  final String label;
  final int earned;
  final int max;
  final String detail;
}

/// The full result of analysing one CV text.
class CvAnalysis {
  const CvAnalysis({
    required this.score,
    required this.verdict,
    required this.wordCount,
    required this.hasEmail,
    required this.hasPhone,
    required this.hasLink,
    required this.sections,
    required this.foundSkills,
    required this.skillsByCategory,
    required this.quantifiedCount,
    required this.actionVerbCount,
    required this.bulletCount,
    required this.scoreSections,
    required this.roleFits,
    required this.suggestions,
  });

  final int score;
  final String verdict;
  final int wordCount;
  final bool hasEmail;
  final bool hasPhone;
  final bool hasLink;

  /// Section name -> present or not: summary, experience, education, skills.
  final Map<String, bool> sections;
  final List<String> foundSkills;
  final Map<String, int> skillsByCategory;
  final int quantifiedCount;
  final int actionVerbCount;
  final int bulletCount;
  final List<ScoreSection> scoreSections;

  /// Best fit first.
  final List<RoleFit> roleFits;

  /// Highest priority first.
  final List<Suggestion> suggestions;

  /// The single best-matching role, or null when no role matched at all.
  RoleFit? get bestRoleFit =>
      roleFits.isEmpty ? null : roleFits.first;
}
