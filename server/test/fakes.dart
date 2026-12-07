import 'package:owdio_server/src/console_store.dart';
import 'package:owdio_server/src/identity_store.dart';
import 'package:owdio_server/src/org_store.dart';
import 'package:owdio_server/src/totp.dart';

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
    final existing = memberships['${invite.orgId}/$memberKey'];
    if (existing != null) {
      return (orgId: invite.orgId, role: existing);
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

/// In-memory [ConsoleStore] for console handler tests.
class FakeConsoleStore implements ConsoleStore {
  /// Whether setup already ran.
  bool adminExists = false;

  /// Current setup token (empty until ensured).
  String setupToken = '';

  /// Enroll materials by enroll token.
  final Map<String, String> enrollSecrets = {};

  /// Live session tokens.
  final Set<String> sessions = {};

  /// Orgs returned.
  List<OrgRecord> orgList = const [];

  /// Members returned.
  List<MemberDose> members = const [];

  /// Sessions returned.
  List<SessionSummary> history = const [];

  /// Invites returned.
  List<InviteRecord> inviteList = const [];

  /// Events returned.
  List<ConsoleEvent> events = const [];

  @override
  Future<bool> needsSetup() async => !adminExists;

  @override
  Future<String> ensureSetupToken() async {
    if (adminExists) {
      return '';
    }
    if (setupToken.isEmpty) {
      setupToken = 'SETUPTOKEN';
    }
    return setupToken;
  }

  @override
  Future<({String otpauthUrl, String enrollToken})?> beginEnroll(
    String setupToken,
  ) async {
    if (adminExists || setupToken != this.setupToken) {
      return null;
    }
    enrollSecrets['enroll-1'] = 'JBSWY3DPEHPK3PXP';
    return (
      otpauthUrl: 'otpauth://totp/owdio:admin?secret=JBSWY3DPEHPK3PXP',
      enrollToken: 'enroll-1',
    );
  }

  @override
  Future<String?> verifyEnroll({
    required String enrollToken,
    required String code,
    required DateTime now,
  }) async {
    final secret = enrollSecrets[enrollToken];
    if (secret == null) {
      return null;
    }
    if (!verifyTotp(secret: secret, code: code, now: now)) {
      return null;
    }
    enrollSecrets.remove(enrollToken);
    adminExists = true;
    sessions.add('session-1');
    return 'session-1';
  }

  @override
  Future<String?> login({
    required String code,
    required DateTime now,
  }) async {
    if (!adminExists) {
      return null;
    }
    if (!verifyTotp(secret: 'JBSWY3DPEHPK3PXP', code: code, now: now)) {
      return null;
    }
    sessions.add('session-1');
    return 'session-1';
  }

  @override
  Future<bool> checkSession(String token) async => sessions.contains(token);

  @override
  Future<List<OrgRecord>> orgs() async => orgList;

  @override
  Future<List<MemberDose>> memberOverview(String orgId) async => members;

  @override
  Future<List<SessionSummary>> sessionHistory(
    String orgId, {
    int limit = 100,
  }) async => history;

  @override
  Future<List<InviteRecord>> invitesOf(String orgId) async => inviteList;

  @override
  Future<List<ConsoleEvent>> recentEvents(String orgId) async => events;
}

/// In-memory [IdentityStore] for handler tests.
class FakeIdentityStore implements IdentityStore {
  /// Links by (provider, subject, memberKey).
  final links = <(String, String, String)>{};

  /// History token by (provider, subject).
  final tokens = <(String, String), String>{};

  /// Sessions served by [historyFor].
  List<SessionSummary> history = [];

  @override
  Future<String> link({
    required String provider,
    required String subject,
    required String memberKey,
  }) async {
    links.add((provider, subject, memberKey));
    return tokens.putIfAbsent((provider, subject), () => 'token-$subject');
  }

  @override
  Future<void> unlink({
    required String provider,
    required String memberKey,
  }) async {
    links.removeWhere((l) => l.$1 == provider && l.$3 == memberKey);
  }

  @override
  Future<List<String>> memberKeys({
    required String provider,
    required String subject,
  }) async => [
    for (final l in links)
      if (l.$1 == provider && l.$2 == subject) l.$3,
  ];

  @override
  Future<({String provider, String subject})?> identityFor(String token) async {
    for (final entry in tokens.entries) {
      if (entry.value == token) {
        return (provider: entry.key.$1, subject: entry.key.$2);
      }
    }
    return null;
  }

  @override
  Future<List<SessionSummary>> historyFor(List<String> memberKeys) async =>
      history;
}
