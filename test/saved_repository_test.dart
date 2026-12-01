import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cv_analyzer/features/saved/data/saved_analyses_repository.dart';

void main() {
  group('SavedAnalysesRepository', () {
    late SavedAnalysesRepository repository;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      repository = SavedAnalysesRepository();
    });

    SavedAnalysis analysis(String id, {int score = 82}) => SavedAnalysis(
          id: id,
          title: 'Malik Ali Raza',
          text: 'Malik Ali Raza\nFlutter Developer',
          score: score,
          bestRole: 'Flutter Intern',
          analyzedAt: DateTime(2026, 12, 1, 10, 50),
        );

    test('starts empty', () async {
      expect(await repository.loadAll(), isEmpty);
    });

    test('save then load returns the analysis', () async {
      await repository.save(analysis('1'));
      final loaded = await repository.loadAll();
      expect(loaded, hasLength(1));
      expect(loaded.first.title, 'Malik Ali Raza');
      expect(loaded.first.score, 82);
      expect(loaded.first.bestRole, 'Flutter Intern');
      expect(loaded.first.analyzedAt, DateTime(2026, 12, 1, 10, 50));
    });

    test('newest save comes first', () async {
      await repository.save(analysis('1'));
      await repository.save(analysis('2'));
      final loaded = await repository.loadAll();
      expect(loaded.map((a) => a.id), ['2', '1']);
    });

    test('saving the same id replaces it instead of duplicating', () async {
      await repository.save(analysis('1', score: 70));
      await repository.save(analysis('1', score: 82));
      final loaded = await repository.loadAll();
      expect(loaded, hasLength(1));
      expect(loaded.first.score, 82);
    });

    test('delete removes only that analysis', () async {
      await repository.save(analysis('1'));
      await repository.save(analysis('2'));
      await repository.delete('1');
      final loaded = await repository.loadAll();
      expect(loaded.map((a) => a.id), ['2']);
    });
  });
}
