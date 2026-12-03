import 'package:owdio_server/src/org_store.dart';

/// Sync gate verdict.
class AccessVerdict {
  /// Creates a verdict; [status] is set when rejected.
  const AccessVerdict._(this.allowed, this.status, this.reason);

  /// Allowed through.
  const AccessVerdict.allow() : this._(true, 200, null);

  /// Rejected with HTTP [status] and [reason].
  const AccessVerdict.deny(this.status, this.reason) : allowed = false;

  /// Whether the upload may proceed.
  final bool allowed;

  /// HTTP status for rejections.
  final int status;

  /// Human reason for rejections.
  final String? reason;
}

/// Membership + subscription gate for sync uploads.
typedef SyncAccess =
    Future<AccessVerdict> Function({
      required String orgId,
      required String memberKey,
    });

/// Grace after the period end while `past_due` still syncs.
const Duration billingGracePeriod = Duration(days: 7);

/// Pure subscription half of the gate, unit-tested directly.
bool subscriptionCovers(SubscriptionState? subscription, DateTime now) {
  if (subscription == null) {
    return false;
  }
  switch (subscription.status) {
    case 'active':
    case 'trialing':
      return true;
    case 'past_due':
      final end = subscription.periodEnd;
      return end != null && now.isBefore(end.add(billingGracePeriod));
    default:
      return false;
  }
}

/// Builds a [SyncAccess] check over [store] with clock [now].
SyncAccess syncAccessFor(OrgStore store, {DateTime Function()? now}) {
  final clock = now ?? DateTime.now;
  return ({required String orgId, required String memberKey}) async {
    final role = await store.memberRole(orgId: orgId, memberKey: memberKey);
    if (role == null) {
      return const AccessVerdict.deny(403, 'not a member of this org');
    }
    final subscription = await store.subscriptionOf(orgId);
    if (!subscriptionCovers(subscription, clock())) {
      return const AccessVerdict.deny(402, 'subscription lapsed');
    }
    return const AccessVerdict.allow();
  };
}
