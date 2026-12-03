import 'package:owdio_server/src/org_store.dart';
import 'package:owdio_server/src/sync_access.dart';
import 'package:test/test.dart';

import 'fakes.dart';

void main() {
  final now = DateTime.utc(2026, 12, 2);

  group('subscriptionCovers', () {
    test('active and trialing always cover', () {
      expect(
        subscriptionCovers(
          const SubscriptionState(status: 'active', periodEnd: null),
          now,
        ),
        isTrue,
      );
      expect(
        subscriptionCovers(
          const SubscriptionState(status: 'trialing', periodEnd: null),
          now,
        ),
        isTrue,
      );
    });

    test('nothing, canceled, and unknown never cover', () {
      expect(subscriptionCovers(null, now), isFalse);
      for (final status in ['none', 'canceled', 'weird']) {
        expect(
          subscriptionCovers(
            SubscriptionState(status: status, periodEnd: null),
            now,
          ),
          isFalse,
          reason: status,
        );
      }
    });

    test('past_due covers inside the 7-day grace only', () {
      final fresh = SubscriptionState(
        status: 'past_due',
        periodEnd: now.subtract(const Duration(days: 6)),
      );
      expect(subscriptionCovers(fresh, now), isTrue);

      final stale = SubscriptionState(
        status: 'past_due',
        periodEnd: now.subtract(const Duration(days: 8)),
      );
      expect(subscriptionCovers(stale, now), isFalse);

      const dateless = SubscriptionState(
        status: 'past_due',
        periodEnd: null,
      );
      expect(subscriptionCovers(dateless, now), isFalse);
    });
  });

  group('syncAccessFor', () {
    Future<FakeOrgStore> storeWithMember() async {
      final store = FakeOrgStore();
      final org = await store.createOrg('Acme');
      final invite = await store.createInvite(orgId: org.id);
      await store.redeem(code: invite.code, memberKey: 'm1');
      return store;
    }

    test('non-members get 403', () async {
      final access = syncAccessFor(await storeWithMember(), now: () => now);
      final verdict = await access(orgId: 'org1', memberKey: 'ghost');

      expect(verdict.allowed, isFalse);
      expect(verdict.status, 403);
    });

    test('lapsed members get 402, active members pass', () async {
      final store = await storeWithMember();
      final access = syncAccessFor(store, now: () => now);

      final lapsed = await access(orgId: 'org1', memberKey: 'm1');
      expect(lapsed.allowed, isFalse);
      expect(lapsed.status, 402);

      await store.saveSubscription(orgId: 'org1', status: 'active');
      final ok = await access(orgId: 'org1', memberKey: 'm1');
      expect(ok.allowed, isTrue);
    });
  });
}
