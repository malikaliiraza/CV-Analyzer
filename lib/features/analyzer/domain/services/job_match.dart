import '../../data/skill_database.dart';

/// Result of matching a CV against a pasted job description.
class JobMatchResult {
  const JobMatchResult({
    required this.matchedSkills,
    required this.missingSkills,
    required this.percent,
  });

  /// Skills the job asks for that the CV already shows.
  final List<String> matchedSkills;

  /// Skills the job asks for that the CV does not show yet.
  final List<String> missingSkills;

  /// 0-100: matched / all skills named in the job description.
  final int percent;

  int get totalSkills => matchedSkills.length + missingSkills.length;
}

/// Job-description keyword match, using the same honest skill detection as
/// the analyser. Missing skills are reported, never auto-added: adding a
/// skill you do not have is keyword stuffing and fails in the interview.
class JobMatch {
  /// Match from a set of skills the user has (builder).
  static JobMatchResult matchSkills(
    Iterable<String> cvSkills,
    String jobDescription,
  ) {
    final wanted = SkillDatabase.detectSkills(jobDescription);
    final have = cvSkills.toSet();
    final matched = wanted.where(have.contains).toList();
    final missing = wanted.where((s) => !have.contains(s)).toList();
    return JobMatchResult(
      matchedSkills: matched,
      missingSkills: missing,
      percent: wanted.isEmpty
          ? 0
          : ((matched.length / wanted.length) * 100).round(),
    );
  }

  /// Match from raw CV text (Analyse tab).
  static JobMatchResult matchText(String cvText, String jobDescription) {
    return matchSkills(SkillDatabase.detectSkills(cvText), jobDescription);
  }
}
