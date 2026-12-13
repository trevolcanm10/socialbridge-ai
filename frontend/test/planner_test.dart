import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:socialbridge_ai/core/network/api_client.dart';
import 'package:socialbridge_ai/core/theme/theme.dart';
import 'package:socialbridge_ai/features/identity/session.dart';
import 'package:socialbridge_ai/features/planner/data.dart';
import 'package:socialbridge_ai/features/planner/screen.dart';
import 'package:socialbridge_ai/features/planner/shared.dart';

Map<String, dynamic> weekly(bool ml) => {
  'week_start': '2026-12-07',
  'week_end': '2026-12-13',
  'completed_count': 0,
  'features': {
    'horas_totales': 0,
    'num_actividades': 0,
    'num_examenes': 0,
    'num_entregas': 0,
    'num_urgentes_48h': 0,
    'num_prioridad_alta': 0,
    'dias_con_actividades': 0,
    'max_horas_dia': 0,
    'concentracion_3dias': 0,
    'num_sin_duracion': 0,
  },
  'source': ml ? 'logistic_regression' : 'hours_fallback',
  'level': 'light',
  'suggestion': 'No pending activities this week.',
  'probabilities': ml
      ? {'intense': 0.01, 'light': 0.95, 'moderate': 0.04}
      : null,
};

void main() {
  test('Date-only calendar preserves boundaries, unknown hours and zero', () {
    expect(dayKey(monday(DateTime.utc(2027, 1, 3))), '2026-12-28');
    final a = Activity.parse({
      'id': 'a',
      'kind': 'exam',
      'title': 'Math',
      'priority': 'high',
      'completed': false,
      'due_date': '2028-02-29',
      'duration_hours': null,
    });
    expect(dayKey(a.due), '2028-02-29');
    expect(a.duration, isNull);
    expect(hours(0), '0 hrs');
  });
  for (final ml in [true, false]) {
    testWidgets('Weekly breakdown with ML $ml', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(child: breakdown(Workload(weekly(ml)))),
          ),
        ),
      );
      expect(
        find.text('Model probabilities'),
        ml ? findsOneWidget : findsNothing,
      );
      expect(find.text('Light · 95.0%'), ml ? findsOneWidget : findsNothing);
      expect(
        find.textContaining('Hours-based'),
        ml ? findsNothing : findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Private calendar creates, edits, completes and deletes a task', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 850);
    addTearDown(tester.view.reset);
    final rows = <Map<String, dynamic>>[];
    final api = APIClient(
      client: MockClient((request) async {
        final path = request.url.path;
        http.Response ok(Object data, [int status = 200]) =>
            http.Response(jsonEncode(data), status);
        if (path.endsWith('/demo')) {
          return ok({
            'access_token': 'test',
            'token_type': 'bearer',
            'expires_in': 600,
          });
        }
        expect(request.headers['Authorization'], 'Bearer test');
        if (path.endsWith('/me')) {
          return ok({'id': 'demo', 'email': null, 'is_demo': true});
        }
        if (path.endsWith('/weekly-load')) return ok(weekly(true));
        if (request.method == 'GET') return ok(rows);
        if (request.method == 'DELETE') {
          expect(path, endsWith('/activities/a'));
          rows.clear();
          return http.Response('', 204);
        }
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(
          body.keys,
          unorderedEquals([
            'title',
            'kind',
            'due_date',
            'priority',
            'duration_hours',
            'completed',
          ]),
        );
        expect(body['due_date'], dayKey(limaToday()));
        expect(body['duration_hours'], 1.5);
        if (request.method == 'PUT') {
          expect(path, endsWith('/activities/a'));
          rows.clear();
        }
        rows.add({...body, 'id': 'a'});
        return ok(rows.single, request.method == 'POST' ? 201 : 200);
      }),
    );
    final session = Session(api);
    addTearDown(session.dispose);
    addTearDown(api.close);
    await session.signIn(active: () => true);
    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: Scaffold(body: PlannerScreen(session: session)),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap(find.text('Weekly workload'));
    expect(find.text('Week breakdown'), findsOneWidget);
    await tap(find.byType(BackButton));
    await tap(find.text('Calendar'));
    await tap(find.text('Add activity'));
    await tester.enterText(find.byType(TextFormField).first, 'Practice');
    await tester.enterText(find.byType(TextFormField).last, '169');
    await tap(find.text('Save'));
    expect(find.text('Enter 0 to 168 hours.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).last, '1,5');
    await tap(find.text('Save'));
    expect(rows.single['title'], 'Practice');
    await tap(find.byTooltip('Edit Practice'));
    await tester.enterText(find.byType(TextFormField).first, 'Reading');
    await tap(find.text('Save'));
    await tap(find.byType(BackButton));
    await tap(find.text('Tasks'));
    await tap(find.byTooltip('Complete Reading'));
    expect(rows.single['completed'], true);
    await tap(find.text('Completed (1)'));
    await tap(find.byTooltip('Delete Reading'));
    await tap(find.text('Delete'));
    expect(rows, isEmpty);
    session.logout();
    expect(tester.takeException(), isNull);
  });
}
