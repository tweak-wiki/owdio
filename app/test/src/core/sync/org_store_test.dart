import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<OrgStore> memoryStore() async {
  SharedPreferences.setMockInitialValues({});
  return OrgStore(await SharedPreferences.getInstance());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('orgs add, replace, and remove with associations', () async {
    final store = await memoryStore();
    expect(store.orgs(), isEmpty);

    await store.addOrg(const Org(id: 'a', name: 'Acme'));
    await store.addOrg(const Org(id: 'b', name: 'Beta'));
    await store.addOrg(const Org(id: 'a', name: 'Acme renamed'));
    expect(
      [for (final o in store.orgs()) o.name],
      ['Beta', 'Acme renamed'],
    );

    await store.setAssociation(7, 'a');
    await store.removeOrg('a');
    expect(store.orgs().map((o) => o.id), ['b']);
    expect(store.association(7), isNull);
  });

  test('associations set and clear', () async {
    final store = await memoryStore();
    expect(store.association(7), isNull);

    await store.setAssociation(7, 'acme');
    expect(store.association(7), 'acme');

    await store.setAssociation(7, null);
    expect(store.association(7), isNull);
  });

  test('sync stamps round-trip', () async {
    final store = await memoryStore();
    expect(store.lastSyncedAt(7), isNull);

    final at = DateTime.utc(2026, 11, 30, 20);
    await store.setSynced(7, at);
    expect(store.lastSyncedAt(7), at);
  });

  test('corrupt payloads read as empty', () async {
    SharedPreferences.setMockInitialValues({
      'sync.orgs.v1': 'not json',
      'sync.assoc.v1': '{"7": 42}',
      'sync.stamps.v1': 'not json',
    });
    final store = OrgStore(await SharedPreferences.getInstance());
    expect(store.orgs(), isEmpty);
    expect(store.association(7), isNull);
    expect(store.lastSyncedAt(7), isNull);
  });

  test('mutations notify', () async {
    final store = await memoryStore();
    var count = 0;
    store.addListener(() => count++);
    await store.addOrg(const Org(id: 'a', name: 'Acme'));
    await store.setAssociation(1, 'a');
    await store.setSynced(1, DateTime.utc(2026));
    await store.removeOrg('a');
    expect(count, 4);
    store.dispose();
  });

  test('member key generates once and persists', () async {
    final store = await memoryStore();
    final first = await store.memberKey();
    expect(first.length, 32);
    expect(await store.memberKey(), first);
  });

  test('org statuses cache and clear with the org', () async {
    final store = await memoryStore();
    expect(store.orgStatus('a'), isNull);

    await store.addOrg(const Org(id: 'a', name: 'Acme'));
    await store.setOrgStatus('a', 'past_due');
    expect(store.orgStatus('a'), 'past_due');

    await store.removeOrg('a');
    expect(store.orgStatus('a'), isNull);
  });
}
