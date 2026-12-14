import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:socialbridge_ai/core/network/api_client.dart';
import 'package:socialbridge_ai/main.dart';

void main() {
  test('Health requires HTTP 200 and an explicit ok status', () async {
    for (final item in [
      (200, '{}'),
      (503, '{"status":"ok"}'),
      (200, 'invalid'),
    ]) {
      final client = APIClient(
        client: MockClient((_) async => http.Response(item.$2, item.$1)),
      );
      addTearDown(client.close);
      expect(await client.getHealth(), isFalse);
    }
  });

  for (final width in [360.0, 601.0, 1200.0]) {
    testWidgets('Navigation and server retry at $width', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 950);
      addTearDown(tester.view.reset);
      var calls = 0;
      final client = APIClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/demo')) {
            expect(request.body, isEmpty);
            return http.Response(
              '{"access_token":"demo","token_type":"bearer","expires_in":1800}',
              200,
            );
          }
          if (request.url.path.endsWith('/me')) {
            expect(request.headers['Authorization'], 'Bearer demo');
            return http.Response(
              '{"id":"demo-id","email":null,"is_demo":true}',
              200,
            );
          }
          if (request.url.path.startsWith('/api/v1/planner/')) {
            expect(request.headers['Authorization'], 'Bearer demo');
            return http.Response(
              '[]',
              request.url.path.endsWith('/activities') ? 200 : 503,
            );
          }
          if (request.url.path.startsWith('/api/v1/inclusion/')) {
            expect(request.headers['Authorization'], 'Bearer demo');
            return http.Response('[]', 200);
          }
          expect(request.url.path, '/api/v1/health');
          if (calls++ == 0) throw http.ClientException('Offline');
          return http.Response('{"status":"ok"}', 200);
        }),
      );
      addTearDown(client.close);
      await tester.pumpWidget(SocialBridgeApp(client: client));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Explore demo space'));
      await tester.tap(find.text('Explore demo space'));
      await tester.pumpAndSettle();
      expect(find.text('Demo'), findsOneWidget);
      expect(
        find.byType(width > 600 ? NavigationRail : NavigationBar),
        findsOneWidget,
      );
      expect(find.text('Server unavailable'), findsOneWidget);
      await tester.ensureVisible(find.text('Retry'));
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Connected to server'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus, isNotNull);
      for (final label in ['Wellbeing', 'Planner', 'Inclusion', 'Today']) {
        await tester.tap(
          find
              .descendant(
                of: find.byType(width > 600 ? NavigationRail : NavigationBar),
                matching: find.text(label),
              )
              .first,
        );
        await tester.pumpAndSettle();
        if (label == 'Wellbeing') {
          expect(find.text('Your wellbeing space'), findsOneWidget);
        } else if (label == 'Planner') {
          expect(find.text('Academic planner'), findsOneWidget);
          expect(
            find.text('Could not load weekly workload. Retry'),
            findsOneWidget,
          );
        } else if (label == 'Inclusion') {
          expect(find.text('Inclusion support'), findsOneWidget);
        } else {
          expect(find.text(label), findsNWidgets(2));
        }
        expect(tester.takeException(), isNull);
      }
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      expect(find.text('Explore demo space'), findsOneWidget);
    });
  }
}
