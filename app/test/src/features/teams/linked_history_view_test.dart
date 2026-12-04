import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/identity/identity_client.dart';
import 'package:owdio/src/core/identity/identity_service.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:owdio/src/features/teams/linked_history_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/identity/identity_client_test.dart' show FakeIdentityClient;
import '../../core/identity/identity_service_test.dart' show FakeSignIn;
import '../sessions/fakes.dart';

Future<(OrgStore, IdentityService)> memoryServices({
  FakeIdentityClient? client,
}) async {
  SharedPreferences.setMockInitialValues({'sync.member.v1': 'm1'});
  final prefs = await SharedPreferences.getInstance();
  final orgs = OrgStore(prefs);
  return (
    orgs,
    IdentityService(
      prefs: prefs,
      orgs: orgs,
      client: client ?? FakeIdentityClient(),
      providers: {
        googleProviderId: FakeSignIn(),
        appleProviderId: FakeSignIn(),
      },
    ),
  );
}

Future<void> pumpHistory(
  WidgetTester tester, {
  required OrgStore orgs,
  required IdentityService identity,
  required FakeSessionRepository repo,
}) async {
  await tester.pumpWidget(
    CupertinoApp(
      home: LinkedHistoryView(identity: identity, repo: repo, orgs: orgs),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('merges local and linked newest first', (tester) async {
    final repo = FakeSessionRepository()..seedEnded(gigTitle: 'Local set');
    final (orgs, identity) = await memoryServices(
      client: FakeIdentityClient()
        ..historyToReturn = [
          const LinkedSession(
            memberKey: 'm2',
            sessionId: 9,
            startedAt: '2026-12-03T12:00:00Z',
            endedAt: null,
            gigTitle: 'Away set',
            dosePercent: 64,
          ),
        ],
    );
    await identity.link('google');
    await pumpHistory(tester, orgs: orgs, identity: identity, repo: repo);

    // Away (Dec 3) sorts above local (Nov 30).
    final awayY = tester.getTopLeft(find.text('Away set')).dy;
    final localY = tester.getTopLeft(find.text('Local set')).dy;
    expect(awayY, lessThan(localY));
  });

  testWidgets('synced local sessions show once', (tester) async {
    final repo = FakeSessionRepository()..seedEnded(gigTitle: 'Gig');
    final (orgs, identity) = await memoryServices(
      client: FakeIdentityClient()
        ..historyToReturn = [
          const LinkedSession(
            memberKey: 'm1',
            sessionId: 1,
            startedAt: '2026-11-30T20:00:00.000Z',
            endedAt: null,
            gigTitle: 'Gig',
            dosePercent: 50,
          ),
        ],
    );
    await identity.link('google');
    await pumpHistory(tester, orgs: orgs, identity: identity, repo: repo);

    expect(find.text('Gig'), findsOneWidget);
    expect(find.textContaining('This device'), findsOneWidget);
  });

  testWidgets('empty history explains itself', (tester) async {
    final (orgs, identity) = await memoryServices();
    await pumpHistory(
      tester,
      orgs: orgs,
      identity: identity,
      repo: FakeSessionRepository(),
    );
    expect(find.text('No sessions yet.'), findsOneWidget);
  });
}
