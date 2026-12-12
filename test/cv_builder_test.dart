import 'dart:convert';

import 'package:cv_analyzer/features/analyzer/data/pdf_text_extractor.dart';
import 'package:cv_analyzer/features/analyzer/data/sample_cvs.dart';
import 'package:cv_analyzer/features/analyzer/domain/services/cv_analyzer.dart';
import 'package:cv_analyzer/features/analyzer/domain/services/job_match.dart';
import 'package:cv_analyzer/features/builder/data/cv_drafts_repository.dart';
import 'package:cv_analyzer/features/builder/data/cv_pdf_writer.dart';
import 'package:cv_analyzer/features/builder/domain/models/cv_draft.dart';
import 'package:cv_analyzer/features/builder/domain/services/cv_importer.dart';
import 'package:cv_analyzer/features/builder/domain/services/cv_text_builder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('CvTextBuilder plain text', () {
    test('uses standard headings in ATS order with hyphen bullets', () {
      final text = CvTextBuilder.plainText(CvDraft.example());
      final headings = [
        'Professional Summary',
        'Skills',
        'Experience',
        'Projects',
        'Education',
        'Certifications',
        'Languages',
      ];
      var lastIndex = -1;
      for (final heading in headings) {
        final index = text.indexOf(heading);
        expect(index, greaterThan(lastIndex), reason: heading);
        lastIndex = index;
      }
      expect(text, startsWith('Ayesha Khan'));
      expect(text, contains('ayesha.khan@example.com'));
      expect(text, contains('- Built an event check-in feature'));
      // No decorative bullet characters in the ATS text.
      expect(text, isNot(contains('•')));
    });

    test('example CV scores Strong with the live analyser', () {
      final analysis = CvAnalyzer.analyze(
        CvTextBuilder.plainText(CvDraft.example()),
      );
      expect(analysis.score, greaterThanOrEqualTo(80));
      expect(analysis.verdict, contains('Strong'));
    });

    test('file name is clear and ATS-friendly', () {
      expect(
        CvTextBuilder.fileName(CvDraft.example(), 'pdf'),
        'Ayesha-Khan-CV.pdf',
      );
      expect(CvTextBuilder.fileName(CvDraft.blank(), 'txt'), 'My-CV.txt');
    });

    test('checklist is complete for the example, empty for blank', () {
      final example = CvTextBuilder.checklist(CvDraft.example());
      expect(example.every((c) => c.done), isTrue);
      final blank = CvTextBuilder.checklist(CvDraft.blank());
      expect(blank.every((c) => !c.done), isTrue);
    });
  });

  group('CvPdfWriter', () {
    test('produces a real text PDF the app extractor can read back', () {
      final bytes = CvPdfWriter.build(CvDraft.example());
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
      final extracted = PdfTextExtractor.extract(bytes);
      expect(extracted, contains('Ayesha Khan'));
      expect(extracted, contains('Flutter'));
      expect(extracted, contains('PROFESSIONAL SUMMARY'));
    });

    test('every template and accent produces a valid PDF', () {
      for (final template in ['classic', 'modern', 'compact']) {
        for (final accent in ['navy', 'teal', 'maroon', 'ink']) {
          final draft = CvDraft.example().copyWith(
            templateId: template,
            accentId: accent,
          );
          final bytes = CvPdfWriter.build(draft);
          expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
          expect(
            PdfTextExtractor.extract(bytes),
            contains('Ayesha Khan'),
            reason: '$template/$accent',
          );
        }
      }
    });

    test('long CV paginates and stays extractable', () {
      final long = CvDraft.example().copyWith(
        experiences: [
          for (var i = 0; i < 8; i++)
            ExperienceEntry(
              title: 'Role $i',
              organisation: 'Company $i',
              dates: '2025',
              bullets: List.generate(
                6,
                (j) => 'Built feature $j for 100 users with Flutter',
              ).join('\n'),
            ),
        ],
      );
      final bytes = CvPdfWriter.build(long);
      final text = ascii.decode(bytes);
      expect(text, isNot(contains('/Count 1')));
      expect('/Type /Page '.allMatches(text).length, greaterThan(1));
      expect(PdfTextExtractor.extract(bytes), contains('Role 7'));
    });

    test('blank draft still produces a valid one-page PDF', () {
      final bytes = CvPdfWriter.build(CvDraft.blank());
      expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    });
  });

  group('JobMatch', () {
    const job =
        'We need a Flutter intern with Dart, Firebase, REST APIs, '
        'Postman and Git experience.';

    test('matched, missing and percent from builder skills', () {
      final result = JobMatch.matchSkills(['Flutter', 'Dart', 'Git'], job);
      expect(result.matchedSkills, containsAll(['Flutter', 'Dart', 'Git']));
      expect(
        result.missingSkills,
        containsAll(['Firebase', 'REST APIs', 'Postman']),
      );
      // 3 of the 6 skills named in the job ad.
      expect(result.percent, 50);
    });

    test('matched and missing from raw CV text', () {
      final result = JobMatch.matchText(SampleCvs.strong, job);
      expect(result.matchedSkills, contains('Flutter'));
      expect(result.missingSkills, contains('Postman'));
      expect(result.percent, greaterThan(50));
    });

    test('job description with no known skills matches nothing', () {
      final result = JobMatch.matchSkills(['Flutter'], 'We are hiring!');
      expect(result.totalSkills, 0);
      expect(result.percent, 0);
    });
  });

  group('Summary and cover letter generators', () {
    test('summary uses entered role and skills, invents no digits', () {
      final draft = CvDraft(
        id: '1',
        targetRole: 'Flutter Developer Intern',
        skills: const ['Flutter', 'Dart', 'Firebase'],
        projects: const [ProjectEntry(title: 'Study Planner')],
        education: const [EducationEntry(degree: 'BS Software Engineering')],
      );
      final summary = CvTextBuilder.generateSummary(draft);
      expect(summary, contains('Flutter Developer Intern'));
      expect(summary, contains('Flutter'));
      expect(summary, contains('Study Planner'));
      expect(RegExp(r'\d').hasMatch(summary), isFalse);
    });

    test('cover letter uses entered facts only', () {
      final letter = CvTextBuilder.generateCoverLetter(
        CvDraft.example(),
        company: 'TechHouse',
        role: 'Flutter Intern',
      );
      expect(letter, contains('TechHouse'));
      expect(letter, contains('Flutter Intern'));
      expect(letter, contains('Ayesha Khan'));
      expect(letter, contains('Study Planner'));
    });
  });

  group('CvDraft JSON and repository', () {
    test('draft JSON round-trips every field', () {
      final original = CvDraft.example();
      final restored = CvDraft.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
      );
      expect(restored.fullName, original.fullName);
      expect(restored.skills, original.skills);
      expect(restored.experiences.length, original.experiences.length);
      expect(
        restored.experiences.first.bullets,
        original.experiences.first.bullets,
      );
      expect(restored.projects.first.tech, original.projects.first.tech);
      expect(restored.education.first.degree, original.education.first.degree);
      expect(restored.templateId, original.templateId);
      expect(restored.accentId, original.accentId);
      expect(
        CvTextBuilder.plainText(restored),
        CvTextBuilder.plainText(original),
      );
    });

    test('repository save, load, duplicate-by-new-id and delete', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = CvDraftsRepository();
      expect(await repository.loadAll(), isEmpty);

      final draft = CvDraft.example();
      await repository.save(draft);
      var loaded = await repository.loadAll();
      expect(loaded, hasLength(1));
      expect(loaded.first.fullName, 'Ayesha Khan');

      final copy = draft.copyWith(id: 'copy-id', title: 'Copy');
      await repository.save(copy);
      loaded = await repository.loadAll();
      expect(loaded, hasLength(2));

      await repository.delete(draft.id);
      loaded = await repository.loadAll();
      expect(loaded.map((d) => d.id), ['copy-id']);
    });

    test('autosave round-trips and clears', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = CvDraftsRepository();
      expect(await repository.loadAutosave(), isNull);
      await repository.saveAutosave(CvDraft.example());
      final restored = await repository.loadAutosave();
      expect(restored?.fullName, 'Ayesha Khan');
      await repository.clearAutosave();
      expect(await repository.loadAutosave(), isNull);
    });
  });

  group('CvImporter (Analyse -> Build bridge)', () {
    test('recovers name, contact, links, skills, summary and entries', () {
      final draft = CvImporter.fromText(SampleCvs.strong);
      expect(draft.fullName, 'Malik Ali Raza');
      expect(draft.email, 'malik.ali.raza@example.com');
      expect(draft.phone, contains('300'));
      expect(draft.linkedin, contains('linkedin.com'));
      expect(draft.github, contains('github.com'));
      expect(draft.skills, contains('Flutter'));
      expect(draft.summary, contains('Software Engineering undergraduate'));
      // v0.3.0: the full parser recovers the real entries from the CV.
      expect(draft.experiences, isNotEmpty);
      expect(draft.projects, isNotEmpty);
      expect(draft.education, isNotEmpty);
    });
  });
}
