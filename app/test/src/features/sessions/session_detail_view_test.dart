import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/identity/identity_service.dart';
import 'package:owdio/src/core/storage/database.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:owdio/src/features/sessions/session_detail_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/identity/identity_client_test.dart' show FakeIdentityClient;
import '../../core/identity/identity_service_test.dart' show FakeSignIn;
import '../../core/sync/sync_client_test.dart' show FakeSyncClient;
import 'fakes.dart';

Future<OrgStore> memoryOrgs() async {
  SharedPreferences.setMockInitialValues({});
  return OrgStore(await SharedPreferences.getInstance());
}

Future<IdentityService> memoryIdentity(OrgStore orgs) async {
  return IdentityService(
    prefs: await SharedPreferences.getInstance(),
    orgs: orgs,
    client: FakeIdentityClient(),
    providers: {
      googleProviderId: FakeSignIn(),
      appleProviderId: FakeSignIn(),
    },
  );
}

Future<void> pumpDetail(
  WidgetTester tester, {
  required FakeSessionRepository repo,
  required int sessionId,
  OrgStore? orgs,
  FakeSyncClient? syncClient,
  Future<void> Function(String csv, String filename)? shareCsv,
}) async {
  final resolvedOrgs = orgs ?? await memoryOrgs();
  await tester.pumpWidget(
    CupertinoApp(
      home: SessionDetailView(
        repo: repo,
        calendar: FakeCalendarService(),
        sessionId: sessionId,
        orgs: resolvedOrgs,
        identity: await memoryIdentity(resolvedOrgs),
        syncClient: (syncClient ?? FakeSyncClient()).upload,
        shareCsv: shareCsv ?? (csv, name) async {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('detail renders chart, stats, markers, and gig', (
    tester,
  ) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded(gigTitle: 'Friday set');
    await pumpDetail(tester, repo: repo, sessionId: id);

    expect(find.text('Session $id'), findsOneWidget);
    expect(find.text('Overall LAeq'), findsOneWidget);
    expect(find.text('Session peak'), findsOneWidget);
    expect(find.text('Friday set'), findsOneWidget);
    expect(find.text('+1s route: a → b'), findsOneWidget);
    expect(
      find.text(
        'Indicative sound levels. Not IEC 61672 compliant.',
        skipOffstage: false,
      ),
      findsOneWidget,
    );
  });

  testWidgets('v1 session warns about the old scale', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded(scaleVersion: 1);
    await pumpDetail(tester, repo: repo, sessionId: id);

    expect(
      find.text(
        'Recorded before the SPL scale fix; levels read low and are not '
        'comparable.',
        skipOffstage: false,
      ),
      findsOneWidget,
    );
  });

  testWidgets('current-scale session shows no scale warning', (
    tester,
  ) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded();
    await pumpDetail(tester, repo: repo, sessionId: id);

    expect(
      find.text(
        'Recorded before the SPL scale fix; levels read low and are not '
        'comparable.',
        skipOffstage: false,
      ),
      findsNothing,
    );
  });

  testWidgets('missing session explains itself', (tester) async {
    await pumpDetail(
      tester,
      repo: FakeSessionRepository(),
      sessionId: 999,
    );
    expect(find.text('Session not found.'), findsOneWidget);
  });

  testWidgets('export shares the session CSV', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded(gigTitle: 'Friday set');
    String? csv;
    String? name;
    await pumpDetail(
      tester,
      repo: repo,
      sessionId: id,
      shareCsv: (c, n) async {
        csv = c;
        name = n;
      },
    );

    await tester.ensureVisible(find.text('Export CSV'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export CSV'));
    await tester.pumpAndSettle();

    expect(name, 'owdio-session-$id-2026-11-30.csv');
    expect(csv, contains('# Indicative sound levels'));
    expect(csv, contains('# gig: Friday set'));
  });

  testWidgets('delete asks, then removes and pops', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded();
    final orgs = await memoryOrgs();
    final identity = await memoryIdentity(orgs);
    await tester.pumpWidget(
      CupertinoApp(
        home: CupertinoPageScaffold(
          child: Builder(
            builder: (context) => CupertinoButton(
              onPressed: () => Navigator.of(context).push(
                CupertinoPageRoute<bool>(
                  builder: (_) => SessionDetailView(
                    repo: repo,
                    calendar: FakeCalendarService(),
                    sessionId: id,
                    orgs: orgs,
                    identity: identity,
                    syncClient: FakeSyncClient().upload,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    // Cancel first: the session survives.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await repo.sessionBundle(id), isNotNull);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(await repo.sessionBundle(id), isNull);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('link gig opens the linker', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded();
    await pumpDetail(tester, repo: repo, sessionId: id);

    await tester.ensureVisible(find.text('Link gig'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Link gig'));
    await tester.pumpAndSettle();

    expect(find.text('Calendar events'), findsOneWidget);
  });

  testWidgets('detail shows dose and HSE band', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded();
    await pumpDetail(tester, repo: repo, sessionId: id);

    expect(find.text('Noise dose'), findsOneWidget);
    expect(find.text('HSE band'), findsOneWidget);
    expect(find.textContaining('% of daily'), findsOneWidget);
  });

  testWidgets('over-exposed session shows the banner', (tester) async {
    final repo = FakeSessionRepository();
    final id = await repo.startSession(startedAt: DateTime.utc(2026));
    // 950 s at 100 dBA clears 100% dose.
    await repo.appendSamples(
      id,
      [
        for (var i = 0; i < 950; i++)
          LevelSamplesCompanion.insert(
            sessionId: id,
            offsetSeconds: i,
            instantA: 100,
            leq: 100,
            peakC: 110,
            device: 'BluetoothHFP',
            ancMode: 'off',
            calibrated: false,
            offsetDb: 0,
          ),
      ],
    );
    await repo.endSession(id, DateTime.utc(2026, 0, 1, 0, 15, 50));
    await pumpDetail(tester, repo: repo, sessionId: id);

    expect(
      find.text('UNCALIBRATED — daily noise dose reached in this session'),
      findsOneWidget,
    );
  });

  testWidgets('choose org then sync uploads via preview', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded();
    final orgs = await memoryOrgs();
    await orgs.addOrg(const Org(id: 'acme', name: 'Acme'));
    final syncClient = FakeSyncClient();
    await pumpDetail(
      tester,
      repo: repo,
      sessionId: id,
      orgs: orgs,
      syncClient: syncClient,
    );

    expect(find.text('Local only'), findsOneWidget);
    await tester.ensureVisible(find.text('Choose'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Acme'));
    await tester.pumpAndSettle();
    expect(find.text('Acme'), findsOneWidget);

    await tester.tap(find.text('Sync now'));
    await tester.pumpAndSettle();
    expect(find.text('What syncs'), findsOneWidget);
    await tester.ensureVisible(find.text('Upload now', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upload now'));
    await tester.pumpAndSettle();
    expect(syncClient.uploaded.single['orgId'], 'acme');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Last synced'), findsOneWidget);
  });

  testWidgets('sync without association prompts the picker', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded();
    await pumpDetail(
      tester,
      repo: repo,
      sessionId: id,
      orgs: await memoryOrgs(),
    );

    await tester.ensureVisible(find.text('Sync now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sync now'));
    await tester.pumpAndSettle();
    expect(find.text('Manage teams…'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('What syncs'), findsNothing);
  });

  testWidgets('picker routes to team management', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded();
    await pumpDetail(
      tester,
      repo: repo,
      sessionId: id,
      orgs: await memoryOrgs(),
    );

    await tester.ensureVisible(find.text('Choose'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage teams…'));
    await tester.pumpAndSettle();
    expect(find.text('Teams'), findsOneWidget);
  });

  testWidgets('lapsed org shows the paused note', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded();
    final orgs = await memoryOrgs();
    await orgs.addOrg(const Org(id: 'acme', name: 'Acme'));
    await orgs.setAssociation(id, 'acme');
    await orgs.setOrgStatus('acme', 'past_due');
    await pumpDetail(tester, repo: repo, sessionId: id, orgs: orgs);

    expect(
      find.text('Sync paused — subscription lapsed. Local data is unaffected.'),
      findsOneWidget,
    );
  });
}
