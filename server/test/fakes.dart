import 'package:owdio_server/src/org_store.dart';

/// In-memory [OrgStore] for handler tests.
class FakeOrgStore implements OrgStore {
  /// Orgs by id.
  final Map<String, OrgRecord> orgs = {};

  /// Invites by code.
  final Map<String, InviteRecord> invites = {};

  /// Roles by `$orgId/$memberKey`.
  final Map<String, String> memberships = {};

  /// Subscriptions by org id.
  final Map<String, SubscriptionState> subscriptions = {};

  /// Customers by org id.
  final Map<String, String> customers = {};

  @override
  Future<OrgRecord> createOrg(String name) async {
    final org = OrgRecord(id: 'org${orgs.length + 1}', name: name);
    orgs[org.id] = org;
    return org;
  }

  @override
  Future<OrgRecord?> findOrg(String id) async => orgs[id];

  @override
  Future<InviteRecord> createInvite({
    required String orgId,
    String role = 'member',
    int maxUses = 10,
  }) async {
    final invite = InviteRecord(
      code: 'CODE${invites.length + 1}',
      orgId: orgId,
      role: role,
      maxUses: maxUses,
      uses: 0,
      expiresAt: DateTime.utc(2030),
    );
    invites[invite.code] = invite;
    return invite;
  }

  @override
  Future<InviteRecord?> findInvite(String code) async => invites[code];

  @override
  Future<({String orgId, String role})> redeem({
    required String code,
    required String memberKey,
  }) async {
    final invite = invites[code];
    if (invite == null) {
      throw const InviteFailure(404, 'unknown invite code');
    }
    if (invite.expiresAt.isBefore(DateTime.now().toUtc())) {
      throw const InviteFailure(410, 'invite expired');
    }
    if (invite.uses >= invite.maxUses) {
      throw const InviteFailure(410, 'invite exhausted');
    }
    invites[code] = InviteRecord(
      code: code,
      orgId: invite.orgId,
      role: invite.role,
      maxUses: invite.maxUses,
      uses: invite.uses + 1,
      expiresAt: invite.expiresAt,
    );
    memberships['${invite.orgId}/$memberKey'] = invite.role;
    return (orgId: invite.orgId, role: invite.role);
  }

  @override
  Future<String?> memberRole({
    required String orgId,
    required String memberKey,
  }) async => memberships['$orgId/$memberKey'];

  @override
  Future<SubscriptionState?> subscriptionOf(String orgId) async =>
      subscriptions[orgId];

  @override
  Future<String?> findOrgByCustomer(String customerId) async {
    for (final entry in customers.entries) {
      if (entry.value == customerId) {
        return entry.key;
      }
    }
    return null;
  }

  @override
  Future<void> saveSubscription({
    required String orgId,
    required String status,
    String? customerId,
    String? subscriptionId,
    DateTime? periodEnd,
  }) async {
    if (customerId != null) {
      customers[orgId] = customerId;
    }
    subscriptions[orgId] = SubscriptionState(
      status: status,
      periodEnd: periodEnd,
    );
  }
}
