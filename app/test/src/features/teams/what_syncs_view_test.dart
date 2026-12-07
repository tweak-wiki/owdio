import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/storage/database.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:owdio/src/core/sync/sync_client.dart';
import 'package:owdio/src/features/teams/what_syncs_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/sync/sync_client_test.dart' show FakeSyncClient;

SessionBundle bundle() => SessionBundle(
  session: Session(
    id: 7,
    startedAt: DateTime.utc(2026, 11, 30, 20),
    endedAt: DateTime.utc(2026, 11, 30, 20, 1),
    gigTitle: null,
    calendarEventId: null,
    scaleVersion: sessionScaleVersion,
  ),
  samples: [
    LevelSample(
      id: 1,
      sessionId: 7,
      offsetSeconds: 0,
      instantA: 84,
      leq: 84,
      peakC: 90,
      device: 'BluetoothHFP',
      ancMode: 'off',
      calibrated: true,
      offsetDb: 0,
    ),
  ],
  markers: const [],
);

Future<void> pumpWhatSyncs(
  WidgetTester tester, {
  required FakeSyncClient client,
  required OrgStore orgs,
}) async {
  await tester.pumpWidget(
    CupertinoApp(
      home: WhatSyncsView(
        client: client.upload,
        orgs: orgs,
        sessionId: 7,
        bundle: bundle(),
        orgId: 'acme',
        memberKey: 'm1',
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<OrgStore> memoryOrgs() async {
    SharedPreferences.setMockInitialValues({});
    return OrgStore(await SharedPreferences.getInstance());
  }

  testWidgets('preview explains and shows the payload', (tester) async {
    await pumpWhatSyncs(
      tester,
      client: FakeSyncClient(),
      orgs: await memoryOrgs(),
    );

    expect(find.textContaining('only derived numbers'), findsOneWidget);
    expect(find.textContaining('never leaves this phone'), findsOneWidget);
    expect(find.textContaining('owdio.sync/v1'), findsOneWidget);
    expect(find.textContaining('"orgId": "acme"'), findsOneWidget);
    expect(find.text('Upload now', skipOffstage: false), findsOneWidget);
  });

  testWidgets('upload sends, stamps, and confirms', (tester) async {
    final client = FakeSyncClient();
    final orgs = await memoryOrgs();
    await pumpWhatSyncs(tester, client: client, orgs: orgs);

    await tester.ensureVisible(find.text('Upload now', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upload now'));
    await tester.pumpAndSettle();

    expect(client.uploaded, hasLength(1));
    expect(client.uploaded.single['orgId'], 'acme');
    expect(client.uploaded.single['memberKey'], 'm1');
    expect(client.uploaded.single['schema'], 'owdio.sync/v1');
    expect(orgs.lastSyncedAt(7), isNotNull);
    expect(find.text('Synced'), findsOneWidget);
  });

  testWidgets('upload failure shows the error and skips the stamp', (
    tester,
  ) async {
    final client = FakeSyncClient()
      ..result = const SyncResult.error('no route to host');
    final orgs = await memoryOrgs();
    await pumpWhatSyncs(tester, client: client, orgs: orgs);

    await tester.ensureVisible(find.text('Upload now', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upload now'));
    await tester.pumpAndSettle();

    expect(find.text('no route to host'), findsOneWidget);
    expect(find.text('Synced'), findsNothing);
    expect(orgs.lastSyncedAt(7), isNull);
  });
}
