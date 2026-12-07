import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:owdio_console/main.dart';
import 'package:owdio_console/src/auth_views.dart';
import 'package:owdio_console/src/console_api.dart';
import 'package:owdio_console/src/org_views.dart';
import 'package:shared_preferences/shared_preferences.dart';

MockClient clientFor(Map<String, Object?> routes) {
  return MockClient((request) async {
    final hit = routes['${request.method} ${request.url.path}'];
    if (hit is int) {
      return http.Response('', hit);
    }
    if (hit == null) {
      return http.Response('', 404);
    }
    return http.Response(jsonEncode(hit), 200);
  });
}

ConsoleApi apiFor(Map<String, Object?> routes) =>
    ConsoleApi(baseUrl: 'http://x', client: clientFor(routes));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SetupView', () {
    testWidgets('token then code enrols an admin', (tester) async {
      String? session;
      await tester.pumpWidget(
        CupertinoApp(
          home: SetupView(
            api: apiFor({
              'POST /v1/console/setup/start': {
                'otpauthUrl': 'otpauth://totp/x?secret=S',
                'enrollToken': 'e1',
              },
              'POST /v1/console/setup/verify': {'session': 's1'},
            }),
            onAuthed: (s) => session = s,
          ),
        ),
      );

      await tester.enterText(
        find.byType(CupertinoTextField).first,
        'setup-token',
      );
      await tester.pump();
      await tester.tap(find.text('Begin enrolment'));
      await tester.pumpAndSettle();
      expect(find.text('Verify and finish'), findsOneWidget);

      await tester.enterText(
        find.byType(CupertinoTextField).last,
        '123456',
      );
      await tester.pump();
      await tester.tap(find.text('Verify and finish'));
      await tester.pumpAndSettle();
      expect(session, 's1');
    });

    testWidgets('bad token shows the server error', (tester) async {
      await tester.pumpWidget(
        CupertinoApp(
          home: SetupView(api: apiFor({}), onAuthed: (_) {}),
        ),
      );
      // Empty routes map: every call 404s → 'Setup required'.
      await tester.enterText(
        find.byType(CupertinoTextField).first,
        'nope',
      );
      await tester.pump();
      await tester.tap(find.text('Begin enrolment'));
      await tester.pumpAndSettle();
      expect(find.text('Setup required'), findsOneWidget);
    });
  });

  group('LoginView', () {
    testWidgets('code logs in', (tester) async {
      String? session;
      await tester.pumpWidget(
        CupertinoApp(
          home: LoginView(
            api: apiFor({
              'POST /v1/console/login': {'session': 's9'},
            }),
            onAuthed: (s) => session = s,
            onSetupRequired: () {},
          ),
        ),
      );
      await tester.enterText(find.byType(CupertinoTextField), '123456');
      await tester.pump();
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(session, 's9');
    });

    testWidgets('unknown admin moves to setup', (tester) async {
      var setup = false;
      await tester.pumpWidget(
        CupertinoApp(
          home: LoginView(
            api: apiFor({}),
            onAuthed: (_) {},
            onSetupRequired: () => setup = true,
          ),
        ),
      );
      await tester.pump();
      await tester.enterText(find.byType(CupertinoTextField), '123456');
      await tester.pump();
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(setup, isTrue);
    });
  });

  group('OrgsView', () {
    testWidgets('row opens the dashboard', (tester) async {
      await tester.pumpWidget(
        CupertinoApp(
          home: OrgsView(
            api: apiFor({
              'GET /v1/console/orgs': {
                'orgs': [
                  {'id': 'o1', 'name': 'Acme'},
                ],
              },
              'GET /v1/console/orgs/o1/overview': {
                'members': <Object?>[
                  {
                    'memberKey': 'member-key-1',
                    'dosePercent': 120,
                    'sessionId': 3,
                    'active': true,
                  },
                ],
                'events': <Object?>[],
                'subscription': {'status': 'active'},
              },
              'GET /v1/console/orgs/o1/sessions': {'sessions': <Object?>[]},
              'GET /v1/console/orgs/o1/invites': {'invites': <Object?>[]},
            }),
            session: 's',
            onLogout: () {},
          ),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Acme'), findsOneWidget);

      await tester.tap(find.text('Acme'));
      await tester.pumpAndSettle();
      expect(find.text('Subscription'), findsOneWidget);
      expect(find.text('active'), findsOneWidget);
      expect(find.textContaining('120%'), findsOneWidget);
      expect(
        find.byIcon(CupertinoIcons.exclamationmark_octagon),
        findsOneWidget,
      );
    });

    testWidgets('new team refreshes the list', (tester) async {
      var created = false;
      final client = MockClient((request) async {
        if (request.method == 'POST' && request.url.path == '/v1/orgs') {
          created = true;
          return http.Response(
            jsonEncode({'id': 'o2', 'name': 'NewCo'}),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'orgs': <Object?>[
              if (created) {'id': 'o2', 'name': 'NewCo'},
            ],
          }),
          200,
        );
      });
      await tester.pumpWidget(
        CupertinoApp(
          home: OrgsView(
            api: ConsoleApi(baseUrl: 'http://x', client: client),
            session: 's',
            onLogout: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('No teams yet'), findsOneWidget);

      await tester.tap(find.text('New'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(CupertinoTextField), 'NewCo');
      await tester.pump();
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(find.text('NewCo'), findsOneWidget);
    });
  });

  group('ConsoleApp', () {
    testWidgets('stored session goes straight to teams', (tester) async {
      SharedPreferences.setMockInitialValues({sessionKey: 'live'});
      await tester.pumpWidget(
        ConsoleApp(
          api: apiFor({
            'GET /v1/console/orgs': {'orgs': <Object?>[]},
          }),
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Teams'), findsOneWidget);
    });

    testWidgets('expired session falls back to setup', (tester) async {
      SharedPreferences.setMockInitialValues({sessionKey: 'dead'});
      await tester.pumpWidget(
        ConsoleApp(
          api: apiFor({
            'GET /v1/console/orgs': 401,
            'GET /v1/console/setup/status': {'needsSetup': true},
          }),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Console setup'), findsOneWidget);
    });

    testWidgets('no session and admin exists goes to login', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ConsoleApp(
          api: apiFor({
            'GET /v1/console/setup/status': {'needsSetup': false},
          }),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('owdio console'), findsOneWidget);
    });

    testWidgets('unreachable server shows an error with retry', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      var calls = 0;
      final client = MockClient((request) async {
        calls++;
        if (calls == 1) {
          throw Exception('boom');
        }
        return http.Response(jsonEncode({'needsSetup': false}), 200);
      });
      await tester.pumpWidget(
        ConsoleApp(
          api: ConsoleApi(baseUrl: 'http://x', client: client),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Server unreachable'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('owdio console'), findsOneWidget);
    });
  });
}
