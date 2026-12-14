import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:socialbridge_ai/core/network/api_client.dart';
import 'package:socialbridge_ai/main.dart';

void main() {
  for (final register in [true, false]) {
    testWidgets(
      register
          ? 'Registration, login, profile and expiry'
          : 'Sign in rejects an invalid session',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 740);
        addTearDown(tester.view.reset);
        final calls = <String>[];
        final client = APIClient(
          client: MockClient((request) async {
            if (request.url.path == '/api/v1/health') {
              return http.Response('{"status":"ok"}', 200);
            }
            if (request.url.path == '/api/v1/planner/weekly-load') {
              expect(request.headers['Authorization'], 'Bearer test-token');
              return http.Response('{}', 503);
            }
            final action = request.url.pathSegments.last;
            expect(request.url.path, '/api/v1/identity/$action');
            calls.add(action);
            const profile =
                '{"id":"123","email":"student@example.com","is_demo":false}';
            if (action == 'me') {
              expect(request.method, 'GET');
              expect(request.headers['Authorization'], 'Bearer test-token');
              return http.Response(profile, register ? 200 : 401);
            }
            expect(request.method, 'POST');
            expect(jsonDecode(request.body), {
              'email': 'student@example.com',
              'password': 'fictional-pass',
            });
            if (action == 'register') return http.Response(profile, 201);
            return http.Response(
              '{"access_token":"test-token","token_type":"bearer","expires_in":5}',
              200,
            );
          }),
        );
        addTearDown(client.close);
        Future<void> tap(String label) async {
          final target = find.text(label);
          await tester.ensureVisible(target);
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        await tester.pumpWidget(SocialBridgeApp(client: client));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        final action = register ? 'Create account' : 'Sign in';
        await tap(action);
        await tester.enterText(
          find.byType(TextFormField).first,
          'student@example.com',
        );
        if (register) {
          await tester.enterText(find.byType(TextFormField).last, 'short');
          await tap(action);
          expect(calls, isEmpty);
          expect(find.text('Use 12 to 128 characters.'), findsOneWidget);
        }
        await tester.enterText(
          find.byType(TextFormField).last,
          'fictional-pass',
        );
        await tap(action);
        expect(calls, [if (register) 'register', 'login', 'me']);
        if (register) {
          expect(find.text('student@example.com'), findsNothing);
          expect(find.text('Log out'), findsOneWidget);
          await tester.pump(const Duration(seconds: 6));
          await tester.pumpAndSettle();
        }
        expect(
          find.text('Session expired. Please sign in again.'),
          findsOneWidget,
        );
        expect(find.text('Log out'), findsNothing);
      },
    );
  }
}
