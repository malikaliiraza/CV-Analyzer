import 'package:cv_analyzer/features/analyzer/data/sample_cvs.dart';
import 'package:cv_analyzer/features/analyzer/domain/services/cv_analyzer.dart';
import 'package:cv_analyzer/features/builder/domain/services/cv_improver.dart';
import 'package:cv_analyzer/features/builder/domain/services/cv_importer.dart';
import 'package:cv_analyzer/features/builder/domain/services/cv_text_builder.dart';
import 'package:flutter_test/flutter_test.dart';

ImprovementReport improveText(String text, {String? jobDescription}) {
  return CvImprover.improve(
    CvImporter.fromText(text),
    CvAnalyzer.analyze(text),
    jobDescription: jobDescription,
    originalText: text,
  );
}

void main() {
  group('CvImporter full section parser', () {
    test('strong sample recovers experience, projects, education, skills', () {
      final draft = CvImporter.fromText(SampleCvs.strong);
      expect(draft.fullName, 'Malik Ali Raza');
      expect(draft.targetRole, contains('Flutter Developer'));
      expect(draft.email, 'malik.ali.raza@example.com');
      expect(draft.experiences, hasLength(1));
      final exp = draft.experiences.first;
      expect(exp.title, 'Flutter Developer');
      expect(exp.organisation, 'Personal Projects');
      expect(exp.dates, contains('2025'));
      expect(exp.bullets, contains('Built Hisaab Kitaab'));
      expect(exp.bullets, contains('40 students'));
      // Wrapped continuation line joined the bullet.
      expect(exp.bullets, contains('cash-flow predictor'));
      expect(draft.projects.length, greaterThanOrEqualTo(2));
      expect(
        draft.projects.map((p) => p.title),
        containsAll(['NASA Explorer', 'Portfolio Website']),
      );
      expect(draft.education, hasLength(1));
      expect(draft.education.first.degree, contains('BS Software'));
      expect(draft.education.first.institution, contains('Riphah'));
      expect(draft.education.first.years, contains('2024'));
      expect(draft.education.first.details, contains('3.17'));
      expect(draft.skills, containsAll(['Flutter', 'Dart', 'Firebase']));
      expect(draft.summary, contains('Software Engineering undergraduate'));
    });

    test('ALL-CAPS and colon headings, custom skills, city, languages', () {
      const text = '''
Ayesha Khan
Lahore, Pakistan
ayesha@example.com | +92 300 1234567

WORK EXPERIENCE:
Mobile Intern at Campus Tech Society, Jun 2026 - Aug 2026
- Responsible for developing the event check-in feature
- I tested releases with 15 students

TECHNICAL SKILLS:
Languages: Dart, Python
Flutter, Firebase, Notion, React.js

EDUCATION:
BS Software Engineering, Riphah International University — 2024-2028
CGPA 3.40

CERTIFICATIONS:
Google UX Design Certificate (2026)

LANGUAGES:
Urdu (native), English (professional)
''';
      final draft = CvImporter.fromText(text);
      expect(draft.city, 'Lahore, Pakistan');
      expect(draft.experiences, hasLength(1));
      expect(draft.experiences.first.title, 'Mobile Intern');
      expect(
        draft.experiences.first.organisation,
        contains('Campus Tech Society'),
      );
      expect(draft.experiences.first.dates, contains('2026'));
      expect(draft.skills, containsAll(['Dart', 'Python', 'Flutter']));
      // Custom skill preserved, known spelling canonicalised.
      expect(draft.skills, contains('Notion'));
      expect(draft.skills, contains('React'));
      expect(draft.education.first.years, contains('2024'));
      expect(draft.certifications, contains('Google UX Design'));
      expect(draft.languages, contains('Urdu'));
    });

    test('weak sample parses education, invents no skills or contact', () {
      final draft = CvImporter.fromText(SampleCvs.weak);
      expect(draft.fullName, 'Ali Raza');
      expect(draft.city, 'Sahiwal');
      expect(draft.email, isEmpty);
      expect(draft.phone, isEmpty);
      expect(draft.skills, isEmpty);
      expect(draft.experiences, isEmpty);
      expect(draft.education, hasLength(1));
      expect(draft.education.first.degree, contains('BS Software'));
      expect(draft.education.first.years, contains('2024'));
    });

    test('heading-less CV does not crash and keeps substantive lines', () {
      const text = '''
Ali Raza
ali@example.com
I built a finance app in Flutter used by 40 students.
I developed a quiz app with Firebase.
''';
      final parsed = CvImporter.parse(text);
      final plain = CvTextBuilder.plainText(parsed.draft);
      expect(plain, contains('finance app'));
      expect(parsed.draft.email, 'ali@example.com');
    });
  });

  group('CvImprover (Make my CV best)', () {
    test('strong sample: after >= before and >= 85', () {
      final report = improveText(SampleCvs.strong);
      // ignore: avoid_print
      print('strong before=${report.beforeScore} after=${report.afterScore}');
      expect(report.afterScore, greaterThanOrEqualTo(report.beforeScore));
      expect(report.afterScore, greaterThanOrEqualTo(85));
      expect(report.draft.title, contains('Improved CV'));
      expect(report.changesMade.join(' '), contains('Recovered'));
      expect(report.changesMade.join(' '), contains('standard section'));
    });

    test('weak sample: after > before, honest still-to-fix list', () {
      final report = improveText(SampleCvs.weak);
      // ignore: avoid_print
      print('weak before=${report.beforeScore} after=${report.afterScore}');
      expect(report.afterScore, greaterThan(report.beforeScore));
      final fixes = report.stillToFix.join(' ').toLowerCase();
      expect(fixes, contains('email'));
      expect(fixes, contains('phone'));
      expect(fixes, contains('add a number'));
      // Nothing invented: still no contact, no skills.
      expect(report.draft.email, isEmpty);
      expect(report.draft.phone, isEmpty);
      expect(report.draft.skills, isEmpty);
    });

    test('generated summary and changes invent no digits', () {
      const text = '''
Ali Raza
Sahiwal

I am hardworking and honest. I want a job in a good company.

Education: BS Software Engineering, Riphah International University
''';
      final report = improveText(text);
      expect(RegExp(r'\d').hasMatch(report.draft.summary), isFalse);
      // Changes may count entries/skills, but must not claim achievements.
      expect(
        report.changesMade.join(' ').toLowerCase(),
        isNot(contains('users')),
      );
      expect(report.stillToFix.join(' '), contains('summary'));
    });

    test('weak-verb bullets are rewritten safely', () {
      const text = '''
Ayesha Khan
Flutter Developer | ayesha@example.com | +92 300 1234567

Experience
Mobile Intern, Campus Tech Society — 2026
- Responsible for developing the check-in feature
- I designed the home screen in Figma
- Worked on testing releases with students
- Responsible for developing the check-in feature
''';
      final report = improveText(text);
      final bullets = report.draft.experiences.first.bullets;
      expect(bullets, contains('Developed the check-in feature'));
      expect(bullets, contains('Designed the home screen'));
      expect(bullets, contains('Tested releases'));
      // Duplicate removed.
      expect('Developed the check-in feature'.allMatches(bullets).length, 1);
      expect(report.changesMade.join(' '), contains('action verb'));
    });

    test('JD missing skills go to still-to-fix, never added', () {
      const job = 'Flutter intern with Dart, Firebase, Postman and Selenium.';
      final report = improveText(SampleCvs.strong, jobDescription: job);
      expect(report.draft.skills, isNot(contains('Postman')));
      expect(report.draft.skills, isNot(contains('Selenium')));
      final fixes = report.stillToFix.join(' ');
      expect(fixes, contains('Postman'));
      expect(fixes, contains('genuinely have'));
    });

    test('dates are normalised', () {
      final report = improveText(SampleCvs.strong);
      expect(report.draft.education.first.years, '2024 - 2028');
      expect(report.draft.experiences.first.dates, '2025 - Present');
    });
  });
}
