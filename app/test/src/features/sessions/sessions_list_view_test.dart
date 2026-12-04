import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/identity/identity_service.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:owdio/src/features/sessions/sessions_list_view.dart';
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

Future<void> pumpList(
  WidgetTester tester, {
  required FakeSessionRepository repo,
  required FakeCalendarService calendar,
  OrgStore? orgs,
  FakeSyncClient? syncClient,
  Future<void> Function(String csv, String filename)? shareCsv,
}) async {
  final resolvedOrgs = orgs ?? await memoryOrgs();
  await tester.pumpWidget(
    CupertinoApp(
      home: SessionsListView(
        repo: repo,
        calendar: calendar,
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
  testWidgets('empty history invites recording', (tester) async {
    await pumpList(
      tester,
      repo: FakeSessionRepository(),
      calendar: FakeCalendarService(),
    );
    expect(
      find.text('No sessions yet — start one from the meter.'),
      findsOneWidget,
    );
  });

  testWidgets('rows show gig, duration, and recording state', (tester) async {
    final repo = FakeSessionRepository();
    final gigged = repo.seedEnded(gigTitle: 'Friday set');
    final open = await repo.startSession(startedAt: DateTime.utc(2026, 12));
    await pumpList(tester, repo: repo, calendar: FakeCalendarService());

    expect(find.text('Friday set'), findsOneWidget);
    expect(find.text('2s · 2026-11-30'), findsOneWidget);
    expect(find.text('Session $open'), findsOneWidget);
    expect(find.textContaining('Recording…'), findsOneWidget);
    expect(gigged, isNot(open));
  });

  testWidgets('storage banner warns with per-session sizes', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded();
    repo.stats = StorageStats(
      totalBytes: 1500000000,
      sampleCounts: {id: 3600},
    );
    await pumpList(tester, repo: repo, calendar: FakeCalendarService());

    expect(find.text('Storage is filling up'), findsOneWidget);
    expect(find.textContaining('1500 MB'), findsOneWidget);
    expect(find.text('Session $id: 3600 seconds'), findsOneWidget);
  });

  testWidgets('no banner under the warn threshold', (tester) async {
    final repo = FakeSessionRepository()
      ..seedEnded()
      ..stats = const StorageStats(totalBytes: 10, sampleCounts: {});
    await pumpList(tester, repo: repo, calendar: FakeCalendarService());

    expect(find.text('Storage is filling up'), findsNothing);
  });

  testWidgets('row export shares CSV with disclaimer', (tester) async {
    final repo = FakeSessionRepository()..seedEnded(gigTitle: 'Friday set');
    String? csv;
    String? name;
    await pumpList(
      tester,
      repo: repo,
      calendar: FakeCalendarService(),
      shareCsv: (c, n) async {
        csv = c;
        name = n;
      },
    );

    await tester.tap(find.byIcon(CupertinoIcons.share));
    await tester.pumpAndSettle();

    expect(name, startsWith('owdio-session-'));
    expect(name, endsWith('.csv'));
    expect(csv, contains('# Indicative sound levels'));
    expect(csv, contains('# gig: Friday set'));
    expect(csv, contains('offset_s,timestamp'));
  });

  testWidgets('tapping a row opens its detail', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded(gigTitle: 'Friday set');
    await pumpList(tester, repo: repo, calendar: FakeCalendarService());

    await tester.tap(find.text('Friday set'));
    await tester.pumpAndSettle();

    expect(find.text('Session $id'), findsOneWidget);
    expect(find.text('Overall LAeq'), findsOneWidget);
  });

  testWidgets('Teams button opens team management', (tester) async {
    await pumpList(
      tester,
      repo: FakeSessionRepository(),
      calendar: FakeCalendarService(),
    );

    await tester.tap(find.text('Teams'));
    await tester.pumpAndSettle();

    expect(find.text('Teams'), findsWidgets);
    expect(find.textContaining('No teams yet'), findsOneWidget);
  });
}
