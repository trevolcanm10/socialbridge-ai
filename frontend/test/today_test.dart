import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:socialbridge_ai/core/network/api_client.dart';
import 'package:socialbridge_ai/core/theme/theme.dart';
import 'package:socialbridge_ai/features/identity/session.dart';
import 'package:socialbridge_ai/features/planner/data.dart';
import 'package:socialbridge_ai/features/today/screen.dart';

void main() {
  test('Greeting changes at noon and at 18:00', () {
    expect(greeting(11), 'Good morning');
    expect(greeting(12), 'Good afternoon');
    expect(greeting(17), 'Good afternoon');
    expect(greeting(18), 'Good evening');
  });

  testWidgets(
    'Today requests only health and authenticated weekly aggregates',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);
      final first = Completer<http.Response>();
      int loads = 0;
      final day = limaToday();
      final week = monday(day);
      final api = APIClient(
        client: MockClient((req) async {
          http.Response ok(Object body) => http.Response(jsonEncode(body), 200);
          switch (req.url.path) {
            case '/api/v1/identity/demo':
              return ok({
                'access_token': 'test',
                'token_type': 'bearer',
                'expires_in': 600,
              });
            case '/api/v1/identity/me':
              return ok({'id': 'demo', 'email': null, 'is_demo': true});
            case '/api/v1/health':
              return ok({'status': 'ok'});
            case '/api/v1/planner/weekly-load':
              expect(req.headers['Authorization'], 'Bearer test');
              expect(req.url.queryParameters, {'week_of': dayKey(day)});
              if (++loads == 1) return first.future;
              return ok({
                'week_start': dayKey(week),
                'week_end': dayKey(week.add(const Duration(days: 6))),
                'features': {
                  'num_actividades': loads == 2 ? 3 : 0,
                  'horas_totales': loads == 2 ? 14.5 : 0,
                  'num_sin_duracion': loads == 2 ? 1 : 0,
                },
                'source': 'hours_fallback',
                'probabilities': null,
                'level': 'moderate',
                'completed_count': loads == 4 ? 2 : 0,
                'suggestion': 'Do not render private details',
              });
            default:
              fail('Unexpected request');
          }
        }),
      );
      final session = Session(api);
      addTearDown(api.close);
      addTearDown(session.dispose);
      await session.signIn(active: () => true);
      await tester.pumpWidget(
        MaterialApp(
          theme: lightTheme,
          home: Scaffold(body: TodayScreen(session: session)),
        ),
      );
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      first.complete(http.Response('private details', 503));
      await tester.pumpAndSettle();
      expect(find.text('Weekly plan unavailable.'), findsOneWidget);
      expect(find.text('Connected to server'), findsOneWidget);
      expect(find.textContaining('private details'), findsNothing);
      await tester.ensureVisible(find.text('Retry weekly plan'));
      await tester.tap(find.text('Retry weekly plan'));
      await tester.pumpAndSettle();
      expect(find.text('Moderate'), findsOneWidget);
      expect(find.text('14.5 hrs'), findsOneWidget);
      expect(find.text('3 active'), findsOneWidget);
      expect(find.textContaining('known hours'), findsOneWidget);
      expect(find.textContaining('no estimated duration'), findsOneWidget);
      expect(find.textContaining('private details'), findsNothing);
      for (final message in [
        'No activities planned this week.',
        'All activities completed this week.',
      ]) {
        final check = find.byTooltip('Check again');
        await tester.ensureVisible(check);
        await tester.tap(check);
        await tester.pumpAndSettle();
        expect(find.text(message), findsOneWidget);
        expect(find.text('Moderate'), findsNothing);
      }
      await tester.pumpWidget(const SizedBox());
      session.logout();
    },
  );
}
