import 'package:cv_analyzer/features/analyzer/data/sample_cvs.dart';
import 'package:cv_analyzer/features/analyzer/domain/services/cv_analyzer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CvAnalyzer', () {
    test('strong sample CV scores 80+ with a Strong verdict', () {
      final analysis = CvAnalyzer.analyze(SampleCvs.strong);

      expect(analysis.score, greaterThanOrEqualTo(80));
      expect(analysis.verdict, contains('Strong'));
      expect(analysis.hasEmail, isTrue);
      expect(analysis.hasPhone, isTrue);
      expect(analysis.hasLink, isTrue);
      expect(analysis.sections['Summary'], isTrue);
      expect(analysis.sections['Experience / Projects'], isTrue);
      expect(analysis.sections['Education'], isTrue);
      expect(analysis.sections['Skills'], isTrue);
      expect(analysis.foundSkills, contains('Flutter'));
      expect(analysis.foundSkills, contains('Dart'));
      expect(analysis.foundSkills, contains('GitHub'));
      expect(analysis.quantifiedCount, greaterThanOrEqualTo(3));
      expect(analysis.actionVerbCount, greaterThanOrEqualTo(4));
      expect(analysis.bulletCount, greaterThanOrEqualTo(3));
      expect(analysis.bestRoleFit?.role.title, 'Flutter Intern');
      expect(analysis.bestRoleFit?.percent, greaterThanOrEqualTo(80));
      expect(
        analysis.scoreSections.fold<int>(0, (sum, s) => sum + s.earned),
        analysis.score,
      );
    });

    test('weak sample CV scores under 40 with a rewrite verdict', () {
      final analysis = CvAnalyzer.analyze(SampleCvs.weak);

      expect(analysis.score, lessThan(40));
      expect(analysis.verdict, contains('rewrite'));
      expect(analysis.hasEmail, isFalse);
      expect(analysis.hasPhone, isFalse);
      expect(analysis.hasLink, isFalse);
      expect(analysis.foundSkills, isEmpty);
      expect(analysis.quantifiedCount, 0);
      expect(analysis.suggestions, isNotEmpty);
      expect(
        analysis.suggestions.map((s) => s.title),
        contains('Add your email address'),
      );
      expect(
        analysis.suggestions.map((s) => s.title),
        contains('Add a 2–3 line summary'),
      );
    });

    test('a session range like 2024-2028 is not a phone number', () {
      final analysis = CvAnalyzer.analyze(
        'BS Software Engineering, Riphah International University, 2024-2028',
      );
      expect(analysis.hasPhone, isFalse);
    });

    test('a Pakistani mobile number is detected as a phone number', () {
      final analysis = CvAnalyzer.analyze(
        'Ali Raza\n+92 300 1234567\nali@example.com',
      );
      expect(analysis.hasPhone, isTrue);
      expect(analysis.hasEmail, isTrue);
    });

    test('Java does not match inside JavaScript', () {
      final analysis = CvAnalyzer.analyze('Skills: JavaScript, HTML, CSS');
      expect(analysis.foundSkills, contains('JavaScript'));
      expect(analysis.foundSkills, isNot(contains('Java')));
    });

    test('C does not match inside CSS', () {
      final analysis = CvAnalyzer.analyze('Skills: CSS, HTML');
      expect(analysis.foundSkills, contains('CSS'));
      expect(analysis.foundSkills, isNot(contains('C')));
    });

    test('role fits are sorted best first and carry missing skills', () {
      final analysis = CvAnalyzer.analyze(SampleCvs.strong);
      final fits = analysis.roleFits;
      expect(fits.length, 9);
      for (var i = 0; i < fits.length - 1; i++) {
        expect(fits[i].percent, greaterThanOrEqualTo(fits[i + 1].percent));
      }
      final analystFit = fits.firstWhere(
        (f) => f.role.title == 'Data Analyst Intern',
      );
      expect(analystFit.matchedSkills, contains('SQL'));
      expect(analystFit.missingSkills, contains('Excel'));
    });

    test('empty text scores 0 and suggests everything', () {
      final analysis = CvAnalyzer.analyze('');
      expect(analysis.score, 0);
      expect(analysis.wordCount, 0);
      expect(analysis.suggestions, isNotEmpty);
    });

    test('score section maxima sum to exactly 100', () {
      for (final text in [SampleCvs.strong, SampleCvs.weak, '']) {
        final analysis = CvAnalyzer.analyze(text);
        expect(
          analysis.scoreSections.fold<int>(0, (sum, s) => sum + s.max),
          100,
        );
        expect(
          analysis.scoreSections.fold<int>(0, (sum, s) => sum + s.earned),
          analysis.score,
        );
      }
    });

    test('new skills are detected without false positives', () {
      final analysis = CvAnalyzer.analyze(
        'Skills: Next.js, Tailwind CSS, Supabase, Express.js, Spring Boot, '
        'Postman, Software Testing, Selenium, Jira, Power BI, Tableau, '
        'Statistics, NumPy, Pandas',
      );
      for (final skill in [
        'Next.js',
        'Tailwind CSS',
        'Supabase',
        'Express',
        'Spring Boot',
        'Postman',
        'Software Testing',
        'Selenium',
        'Jira',
        'Power BI',
        'Tableau',
        'Statistics',
        'NumPy',
        'Pandas',
      ]) {
        expect(analysis.foundSkills, contains(skill), reason: skill);
      }
      // "express" as an ordinary verb must not count as Express.js.
      final verb = CvAnalyzer.analyze('I can express my ideas clearly.');
      expect(verb.foundSkills, isNot(contains('Express')));
    });

    test('new roles exist and match their skills', () {
      final analysis = CvAnalyzer.analyze(
        'Skills: Software Testing, Postman, Jira, SQL, Communication',
      );
      final qa = analysis.roleFits.firstWhere(
        (f) => f.role.title == 'QA / Software Testing Intern',
      );
      expect(qa.percent, 100);
      final titles = analysis.roleFits.map((f) => f.role.title).toList();
      expect(titles, contains('Backend Developer Intern'));
      expect(titles, contains('Data Science Intern'));
    });

    test('suggestions are ordered high priority first', () {
      final analysis = CvAnalyzer.analyze(SampleCvs.weak);
      final order = {'high': 0, 'medium': 1, 'low': 2};
      final priorities = analysis.suggestions
          .map((s) => order[s.priority]!)
          .toList();
      expect(priorities, orderedEquals([...priorities]..sort()));
    });
  });
}
