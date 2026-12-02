import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:owdio/src/features/teams/teams_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<OrgStore> memoryOrgs() async {
  SharedPreferences.setMockInitialValues({});
  return OrgStore(await SharedPreferences.getInstance());
}

Future<void> pumpTeams(WidgetTester tester, OrgStore orgs) async {
  await tester.pumpWidget(CupertinoApp(home: TeamsView(orgs: orgs)));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('empty teams invite adding', (tester) async {
    await pumpTeams(tester, await memoryOrgs());
    expect(find.textContaining('No teams yet'), findsOneWidget);
  });

  testWidgets('add dialog validates and saves', (tester) async {
    final orgs = await memoryOrgs();
    await pumpTeams(tester, orgs);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    // Empty fields: tapping Add keeps the dialog open, saves nothing.
    await tester.tap(find.text('Add').last, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Add team'), findsOneWidget);
    expect(orgs.orgs(), isEmpty);

    final fields = find.byType(CupertinoTextField);
    await tester.enterText(fields.at(0), 'acme');
    await tester.enterText(fields.at(1), 'Acme Crew');
    await tester.pump();
    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();

    expect(find.text('Acme Crew'), findsOneWidget);
    expect(find.text('acme'), findsOneWidget);
    expect(orgs.orgs().single.id, 'acme');
  });

  testWidgets('remove drops the org', (tester) async {
    final orgs = await memoryOrgs();
    await orgs.addOrg(const Org(id: 'a', name: 'Acme'));
    await pumpTeams(tester, orgs);

    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(find.text('Acme'), findsNothing);
    expect(orgs.orgs(), isEmpty);
  });
}
