import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/sync/org_client.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:owdio/src/features/teams/teams_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Scriptable [OrgClient] for teams widget tests.
class FakeOrgClient extends OrgClient {
  /// Creates a fake that never touches the network.
  FakeOrgClient() : super();

  /// Membership returned by [redeem].
  Membership? membershipToReturn;

  /// Error thrown by [redeem], if any.
  OrgClientException? redeemError;

  /// Statuses returned by [status].
  final Map<String, OrgStatus> statuses = {};

  /// URL returned by [checkout].
  String checkoutUrl = 'https://checkout/x';

  /// Error thrown by [checkout], if any.
  OrgClientException? checkoutError;

  /// Codes redeemed so far.
  final List<String> redeemedCodes = [];

  @override
  Future<Membership> redeem({
    required String code,
    required String memberKey,
  }) async {
    redeemedCodes.add(code);
    if (redeemError != null) {
      throw redeemError!;
    }
    return membershipToReturn!;
  }

  @override
  Future<OrgStatus> status({
    required String orgId,
    required String memberKey,
  }) async =>
      statuses[orgId] ?? const OrgStatus(role: null, subscription: null);

  @override
  Future<String> checkout({
    required String orgId,
    required String successUrl,
    required String cancelUrl,
  }) async {
    if (checkoutError != null) {
      throw checkoutError!;
    }
    return checkoutUrl;
  }
}

Future<OrgStore> memoryOrgs() async {
  SharedPreferences.setMockInitialValues({});
  return OrgStore(await SharedPreferences.getInstance());
}

Future<void> pumpTeams(
  WidgetTester tester, {
  required OrgStore orgs,
  required FakeOrgClient client,
  List<Uri>? launched,
}) async {
  await tester.pumpWidget(
    CupertinoApp(
      home: TeamsView(
        orgs: orgs,
        client: client,
        launch: (uri) async {
          launched?.add(uri);
          return true;
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('empty teams invite joining', (tester) async {
    await pumpTeams(
      tester,
      orgs: await memoryOrgs(),
      client: FakeOrgClient(),
    );
    expect(find.textContaining('No teams yet'), findsOneWidget);
  });

  testWidgets('join dialog redeems and saves', (tester) async {
    final orgs = await memoryOrgs();
    final client = FakeOrgClient()
      ..membershipToReturn = const Membership(
        orgId: 'ORG1',
        orgName: 'Acme',
        role: 'member',
      );
    await pumpTeams(tester, orgs: orgs, client: client);

    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();
    // Empty code: tapping Join keeps the dialog open, redeems nothing.
    await tester.tap(find.text('Join').last, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(client.redeemedCodes, isEmpty);

    await tester.enterText(find.byType(CupertinoTextField), 'ABC123');
    await tester.pump();
    await tester.tap(find.text('Join').last);
    await tester.pumpAndSettle();

    expect(client.redeemedCodes, ['ABC123']);
    expect(find.text('Acme'), findsOneWidget);
    expect(orgs.orgs().single.id, 'ORG1');
  });

  testWidgets('join failure shows the error', (tester) async {
    final client = FakeOrgClient()
      ..redeemError = const OrgClientException('Unknown invite code');
    await pumpTeams(tester, orgs: await memoryOrgs(), client: client);

    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(CupertinoTextField), 'NOPE12');
    await tester.pump();
    await tester.tap(find.text('Join').last);
    await tester.pumpAndSettle();

    expect(find.text('Unknown invite code'), findsOneWidget);
  });

  testWidgets('refresh caches subscription status', (tester) async {
    final orgs = await memoryOrgs();
    await orgs.addOrg(const Org(id: 'ORG1', name: 'Acme'));
    final client = FakeOrgClient()
      ..statuses['ORG1'] = const OrgStatus(
        role: 'member',
        subscription: 'past_due',
      );
    await pumpTeams(tester, orgs: orgs, client: client);
    expect(find.text('Subscription: unknown'), findsOneWidget);

    await tester.tap(find.text('Refresh'));
    await tester.pumpAndSettle();

    expect(find.text('Subscription: past_due'), findsOneWidget);
    expect(orgs.orgStatus('ORG1'), 'past_due');
  });

  testWidgets('subscribe opens checkout for lapsed orgs', (tester) async {
    final orgs = await memoryOrgs();
    await orgs.addOrg(const Org(id: 'ORG1', name: 'Acme'));
    await orgs.setOrgStatus('ORG1', 'past_due');
    final launched = <Uri>[];
    await pumpTeams(
      tester,
      orgs: orgs,
      client: FakeOrgClient(),
      launched: launched,
    );

    await tester.tap(find.text('Subscribe'));
    await tester.pumpAndSettle();

    expect(launched.single.toString(), 'https://checkout/x');
  });

  testWidgets('subscribed orgs hide the subscribe button', (tester) async {
    final orgs = await memoryOrgs();
    await orgs.addOrg(const Org(id: 'ORG1', name: 'Acme'));
    await orgs.setOrgStatus('ORG1', 'active');
    await pumpTeams(
      tester,
      orgs: orgs,
      client: FakeOrgClient(),
    );

    expect(find.text('Subscribe'), findsNothing);
  });

  testWidgets('remove drops the org', (tester) async {
    final orgs = await memoryOrgs();
    await orgs.addOrg(const Org(id: 'a', name: 'Acme'));
    await pumpTeams(tester, orgs: orgs, client: FakeOrgClient());

    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(find.text('Acme'), findsNothing);
    expect(orgs.orgs(), isEmpty);
  });
}
