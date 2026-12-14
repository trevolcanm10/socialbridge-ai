import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:socialbridge_ai/core/network/api_client.dart';
import 'package:socialbridge_ai/main.dart';

const option = {
  'id': 'sample-option',
  'name': 'Flexible seating',
  'description': 'Adjust the desk.',
};
const barrier = {
  'id': 'sample-barrier',
  'name': 'Room layout',
  'description': 'Fixed desks limit access.',
  'alternatives': [option],
};
const catalog = [
  {
    'id': 'sample-category',
    'name': 'Physical and Architectural',
    'barriers': [barrier],
  },
];

void main() {
  for (final expired in [false, true]) {
    testWidgets(
      expired
          ? 'Expired inclusion session'
          : 'Selection, recommendations and private CRUD',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 760);
        addTearDown(tester.view.reset);
        var attempts = 0;
        var saved = <String>[];
        final drafts = <Map<String, dynamic>>[];
        http.Response response(Object data, [int code = 200]) =>
            http.Response(jsonEncode(data), code);
        final client = APIClient(
          client: MockClient((req) async {
            final path = req.url.path;
            if (path.endsWith('/demo')) {
              return response({
                'access_token': 'test',
                'token_type': 'bearer',
                'expires_in': 1800,
              });
            }
            if (path.endsWith('/health')) return response({'status': 'ok'});
            expect(req.headers['Authorization'], 'Bearer test');
            if (path.endsWith('/me')) {
              return response({'id': 'abc', 'email': null, 'is_demo': true});
            }
            if (path.endsWith('/weekly-load')) return response({}, 503);
            expect(path, startsWith('/api/v1/inclusion/'));
            final body = req.body.isEmpty ? null : jsonDecode(req.body);
            switch ('${req.method} ${path.substring('/api/v1/inclusion/'.length)}') {
              case 'GET barriers':
                if (expired) return response({}, 401);
                if (attempts++ == 0) {
                  return response({'detail': 'sensitive'}, 503);
                }
                return response(catalog);
              case 'GET selection':
                return response({'barrier_ids': saved});
              case 'PUT selection':
                saved = List<String>.from(body['barrier_ids']);
                return response(body);
              case 'GET recommendations':
                return response(saved.isEmpty ? [] : [barrier]);
              case 'GET requests':
                return response(drafts);
              case 'POST requests':
                expect(body, {
                  'barrier_id': 'sample-barrier',
                  'alternative_id': 'sample-option',
                  'message': 'Sample note',
                });
                drafts.add({
                  'id': 'sample-id',
                  ...body as Map<String, dynamic>,
                });
                return response(drafts.single, 201);
              case 'GET requests/sample-id':
                return response(drafts.single);
              case 'PATCH requests/sample-id':
                drafts.single.addAll(body);
                return response(drafts.single);
              case 'DELETE requests/sample-id':
                drafts.clear();
                return http.Response('', 204);
              default:
                fail('Unexpected request');
            }
          }),
        );
        addTearDown(client.close);
        Future<void> tap(String text) async {
          final f = find.text(text).first;
          await tester.ensureVisible(f);
          await tester.pumpAndSettle();
          await tester.tap(f);
          await tester.pumpAndSettle();
        }

        await tester.pumpWidget(SocialBridgeApp(client: client));
        await tester.pumpAndSettle();
        await tap('Explore demo space');
        await tap('Inclusion');
        if (expired) {
          expect(
            find.text('Session expired. Please sign in again.'),
            findsOneWidget,
          );
          return;
        }
        expect(find.text('sensitive'), findsNothing);
        Future<void> checkAccessibility() async {
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }

        await tap('Retry');
        await checkAccessibility();
        await tap('Select your barriers');
        await tap('Room layout');
        await checkAccessibility();
        await tap('View recommendations (1)');
        expect(saved, ['sample-barrier']);
        await checkAccessibility();
        await tap('Edit barriers');
        await tap('View recommendations (1)');
        await tap('Draft request note');
        await checkAccessibility();
        expect(find.text('No saved drafts yet.'), findsOneWidget);
        final input = find.byType(TextField).last;
        await tester.enterText(input, 'Sample note');
        await tap('Save draft');
        expect(drafts.single['message'], 'Sample note');
        await tap('Edit');
        await tester.enterText(input, 'Updated note');
        await tap('Save changes');
        expect(drafts.single['message'], 'Updated note');
        // Keep confirmation actions reachable on short landscape screens.
        tester.view.physicalSize = const Size(491, 210);
        await tester.pumpAndSettle();
        final delete = find.byTooltip('Delete draft');
        await tester.ensureVisible(delete);
        await tester.tap(delete);
        await tester.pumpAndSettle();
        await tap('Delete');
        expect(drafts, isEmpty);
        expect(find.text('No saved drafts yet.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
