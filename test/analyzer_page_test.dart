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
