import 'package:cv_analyzer/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('strong sample CV analyses to a Strong verdict', (tester) async {
    await tester.pumpWidget(const CvAnalyzerApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Try a strong CV'));
    await tester.tap(find.text('Try a strong CV'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Analyse my CV'));
    await tester.tap(find.text('Analyse my CV'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Strong'), findsOneWidget);
    expect(find.text('Score breakdown'), findsOneWidget);
    expect(find.text('Role fits'), findsOneWidget);
    expect(find.text('Flutter Intern'), findsOneWidget);
    expect(find.text('What to fix'), findsOneWidget);
  });

  testWidgets('weak sample CV analyses to a rewrite verdict', (tester) async {
    await tester.pumpWidget(const CvAnalyzerApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Try a weak CV'));
    await tester.tap(find.text('Try a weak CV'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Analyse my CV'));
    await tester.tap(find.text('Analyse my CV'));
    await tester.pumpAndSettle();

    expect(find.textContaining('rewrite'), findsOneWidget);
    expect(find.text('Add your email address'), findsOneWidget);
  });

  testWidgets('Make my CV best appears with text and opens improved CV', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const CvAnalyzerApp());
    await tester.pumpAndSettle();

    expect(find.text('Make my CV best'), findsNothing);
    await tester.ensureVisible(find.text('Try a strong CV'));
    await tester.tap(find.text('Try a strong CV'));
    await tester.pumpAndSettle();

    expect(find.text('Want the best version of this CV?'), findsOneWidget);
    await tester.ensureVisible(find.text('Make my CV best'));
    await tester.tap(find.text('Make my CV best'));
    await tester.pumpAndSettle();

    expect(find.text('Your improved CV is ready'), findsOneWidget);
    expect(find.textContaining('Before 93 -> Now'), findsOneWidget);
    expect(find.textContaining('What was fixed'), findsOneWidget);
    expect(find.textContaining('Still to fix'), findsOneWidget);
    expect(find.text('Download PDF'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Make my CV best from result page at 390px', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const CvAnalyzerApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Try a weak CV'));
    await tester.tap(find.text('Try a weak CV'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Analyse my CV'));
    await tester.tap(find.text('Analyse my CV'));
    await tester.pumpAndSettle();

    expect(find.text('Make my CV best'), findsOneWidget);
    await tester.ensureVisible(find.text('Make my CV best'));
    await tester.tap(find.text('Make my CV best'));
    await tester.pumpAndSettle();

    expect(find.text('Your improved CV is ready'), findsOneWidget);
    expect(find.textContaining('Before 13 -> Now'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Analyse button is disabled with no CV text', (tester) async {
    await tester.pumpWidget(const CvAnalyzerApp());
    await tester.pumpAndSettle();

    final button = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Analyse my CV'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('Saved tab shows the empty state', (tester) async {
    await tester.pumpWidget(const CvAnalyzerApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();

    expect(find.textContaining('No saved analyses yet'), findsOneWidget);
  });
}
