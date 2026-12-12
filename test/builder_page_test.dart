import 'package:cv_analyzer/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> openBuilderWithExample(WidgetTester tester) async {
    await tester.pumpWidget(const CvAnalyzerApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Build CV'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Fill an example'));
    await tester.tap(find.text('Fill an example'));
    await tester.pumpAndSettle();
  }

  testWidgets('Build tab example shows preview and live score at 1280px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await openBuilderWithExample(tester);

    expect(find.textContaining('Live ATS score:'), findsOneWidget);
    expect(find.text('Preview'), findsOneWidget);
    expect(find.text('Ayesha Khan'), findsWidgets);
    expect(find.text('PROFESSIONAL SUMMARY'), findsOneWidget);
    expect(find.text('Download PDF'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Build tab example shows preview and live score at 390px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await openBuilderWithExample(tester);

    // Score card is at the top on mobile; preview is stacked below.
    expect(find.textContaining('Live ATS score:'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('PROFESSIONAL SUMMARY'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('PROFESSIONAL SUMMARY'), findsOneWidget);
    expect(find.text('Ayesha Khan'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark mode toggle switches theme and persists choice', (
    tester,
  ) async {
    await tester.pumpWidget(const CvAnalyzerApp());
    await tester.pumpAndSettle();

    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().themeMode, ThemeMode.light);

    await tester.tap(find.byTooltip('Switch to dark mode'));
    await tester.pumpAndSettle();
    expect(app().themeMode, ThemeMode.dark);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('theme_dark_v1'), isTrue);
  });

  testWidgets('Saved tab shows drafts and analyses empty states', (
    tester,
  ) async {
    await tester.pumpWidget(const CvAnalyzerApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();

    expect(find.textContaining('No saved CV drafts yet'), findsOneWidget);
    expect(find.textContaining('No saved analyses yet'), findsOneWidget);
  });
}
