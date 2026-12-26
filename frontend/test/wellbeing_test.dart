import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:socialbridge_ai/core/theme/theme.dart';
import 'package:socialbridge_ai/features/wellbeing/answers.model.dart';
import 'package:socialbridge_ai/features/wellbeing/questionnaire.dart';
import 'package:socialbridge_ai/features/wellbeing/result.model.dart';

void main() {
  final catalog = jsonDecode(
    File('../backend/modules/wellbeing/catalog.json').readAsStringSync(),
  );
  final questions = (catalog['items'] as List).map((e) => Question(e)).toList();

  test('Manual receipt follows the published API example', () {
    final docs = File('../docs/wellbeing.md').readAsStringSync();
    final json = RegExp(r'~~~json([\s\S]+?)~~~')
        .allMatches(docs)
        .map((m) => jsonDecode(m[1]!))
        .firstWhere((m) => m.containsKey('report'));
    final receipt = WellbeingResultData.fromApiResponse(json);
    expect(receipt.prediction, isNull);
    expect(receipt.privateGuidance, isNull);
    expect(receipt.result.indicators.length, 15);
    expect(receipt.report.suggestions.length, 2);
  });

  testWidgets(
    'All catalog questions require an explicit answer, including decimal GPA',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 840);
      addTearDown(tester.view.reset);
      Map<String, num>? sent;
      await tester.pumpWidget(
        MaterialApp(
          theme: lightTheme,
          home: Scaffold(
            body: WellbeingQuestionnaireScreen(
              items: questions,
              submit: (a) => sent = a,
              close: () {},
              error: null,
            ),
          ),
        ),
      );
      Future<void> tap(String label) async {
        final target = find.text(label);
        await tester.scrollUntilVisible(
          target,
          140,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      for (final q in questions) {
        final action = q == questions.last ? 'Submit' : 'Continue';
        expect(
          tester
              .widget<FilledButton>(find.widgetWithText(FilledButton, action))
              .onPressed,
          isNull,
        );
        if (q.decimal) {
          await tester.enterText(find.byType(TextFormField), '6');
          await tester.pumpAndSettle();
          expect(
            tester
                .widget<FilledButton>(find.widgetWithText(FilledButton, action))
                .onPressed,
            isNull,
          );
          await tester.enterText(find.byType(TextFormField), '3,75');
          await tester.pumpAndSettle();
        } else if (q.group == 'Daily life') {
          await tap(q.min.toString());
        } else {
          await tap('Several days');
          if (q.guidance != null) {
            expect(find.text(q.guidance!), findsOneWidget);
          }
        }
        await tap(action);
      }
      expect(sent!.length, 29);
      expect(sent!['ind6'], 3.75);
      expect(sent!['phq9'], 1);
    },
  );
}
