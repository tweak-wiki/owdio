import 'dart:io';

import 'package:owdio_server/src/org_ids.dart';
import 'package:postgres/postgres.dart';

/// Org row.
class OrgRecord {
  /// Creates a row.
  const OrgRecord({required this.id, required this.name});

  /// Org id.
  final String id;

  /// Display name.
  final String name;
}

/// Invite row.
class InviteRecord {
  /// Creates a row.
  const InviteRecord({
    required this.code,
    required this.orgId,
    required this.role,
    required this.maxUses,
    required this.uses,
    required this.expiresAt,
  });

  /// Invite code.
  final String code;

  /// Owning org.
  final String orgId;

  /// Granted role.
  final String role;

  /// Max redemptions.
  final int maxUses;

  /// Redemptions so far.
  final int uses;

  /// Expiry.
  final DateTime expiresAt;
}

/// Subscription row.
class SubscriptionState {
  /// Creates a row.
  const SubscriptionState({
    required this.status,
    required this.periodEnd,
  });

  /// `none|trialing|active|past_due|canceled`.
  final String status;

  /// Current period end, if known.
  final DateTime? periodEnd;
}

/// Org membership + subscription persistence.
abstract class OrgStore {
  /// Creates an org named [name].
  Future<OrgRecord> createOrg(String name);

  /// Looks up [id], or null.
  Future<OrgRecord?> findOrg(String id);

  /// Creates an invite for [orgId].
  Future<InviteRecord> createInvite({
    required String orgId,
    String role = 'member',
    int maxUses = 10,
  });

  /// Looks up [code], or null.
  Future<InviteRecord?> findInvite(String code);

  /// Redeems [code] for [memberKey]; already a member rejoins with their
  /// stored role and consumes no use. Returns the org id and role.
  Future<({String orgId, String role})> redeem({
    required String code,
    required String memberKey,
  });

  /// Role of [memberKey] in [orgId], or null.
  Future<String?> memberRole({
    required String orgId,
    required String memberKey,
  });

  /// Subscription of [orgId], or null when never subscribed.
  Future<SubscriptionState?> subscriptionOf(String orgId);

  /// Org id linked to a Stripe [customerId], or null.
  Future<String?> findOrgByCustomer(String customerId);

  /// Upserts the subscription row for [orgId].
  Future<void> saveSubscription({
    required String orgId,
    required String status,
    String? customerId,
    String? subscriptionId,
    DateTime? periodEnd,
  });
}

/// Thrown by [OrgStore.redeem] when the code is unusable.
class InviteFailure implements Exception {
  /// Creates a failure with HTTP [status] and [message].
  const InviteFailure(this.status, this.message);

  /// HTTP status for the response.
  final int status;

  /// Human reason.
  final String message;
}

/// Postgres-backed [OrgStore].
class PostgresOrgStore implements OrgStore {
  /// Wraps [connection].
  PostgresOrgStore(this.connection);

  /// Opens from `DATABASE_URL` (or a local-dev default).
  static Future<PostgresOrgStore> openFromEnv() async {
    final url =
        Platform.environment['DATABASE_URL'] ??
        'postgres://owdio:owdio@localhost:5432/owdio?sslmode=disable';
    return PostgresOrgStore(await Connection.openFromUrl(url));
  }

  /// Database connection.
  final Connection connection;

  @override
  Future<OrgRecord> createOrg(String name) async {
    // Retry on the (astronomically unlikely) id collision.
    for (var attempt = 0; attempt < 3; attempt++) {
      final id = generateOrgId();
      final existing = await connection.execute(
        Sql(r'SELECT id FROM orgs WHERE id = $1'),
        parameters: [id],
      );
      if (existing.isEmpty) {
        await connection.execute(
          Sql(r'INSERT INTO orgs (id, name) VALUES ($1, $2)'),
          parameters: [id, name],
        );
        return OrgRecord(id: id, name: name);
      }
    }
    throw StateError('org id collision');
  }

  @override
  Future<OrgRecord?> findOrg(String id) async {
    final rows = await connection.execute(
      Sql(r'SELECT name FROM orgs WHERE id = $1'),
      parameters: [id],
    );
    return rows.isEmpty
        ? null
        : OrgRecord(id: id, name: rows.single[0]! as String);
  }

  @override
  Future<InviteRecord> createInvite({
    required String orgId,
    String role = 'member',
    int maxUses = 10,
  }) async {
    for (var attempt = 0; attempt < 3; attempt++) {
      final code = generateInviteCode();
      final existing = await connection.execute(
        Sql(r'SELECT code FROM invites WHERE code = $1'),
        parameters: [code],
      );
      if (existing.isEmpty) {
        final rows = await connection.execute(
          Sql(
            'INSERT INTO invites (code, org_id, role, max_uses) '
            r'VALUES ($1, $2, $3, $4) RETURNING uses, expires_at',
          ),
          parameters: [code, orgId, role, maxUses],
        );
        final row = rows.single;
        return InviteRecord(
          code: code,
          orgId: orgId,
          role: role,
          maxUses: maxUses,
          uses: row[0]! as int,
          expiresAt: (row[1]! as DateTime).toUtc(),
        );
      }
    }
    throw StateError('invite code collision');
  }

  @override
  Future<InviteRecord?> findInvite(String code) async {
    final rows = await connection.execute(
      Sql(
        'SELECT org_id, role, max_uses, uses, expires_at '
        r'FROM invites WHERE code = $1',
      ),
      parameters: [code],
    );
    if (rows.isEmpty) {
      return null;
    }
    final row = rows.single;
    return InviteRecord(
      code: code,
      orgId: row[0]! as String,
      role: row[1]! as String,
      maxUses: row[2]! as int,
      uses: row[3]! as int,
      expiresAt: (row[4]! as DateTime).toUtc(),
    );
  }

  @override
  Future<({String orgId, String role})> redeem({
    required String code,
    required String memberKey,
  }) async {
    // One transaction with a row lock: concurrent redeems of the same
    // code serialize here, so max_uses is exact (#78).
    return connection.runTx((session) async {
      final invites = await session.execute(
        Sql(
          'SELECT org_id, role, max_uses, uses, expires_at '
          r'FROM invites WHERE code = $1 FOR UPDATE',
        ),
        parameters: [code],
      );
      if (invites.isEmpty) {
        throw const InviteFailure(404, 'unknown invite code');
      }
      final invite = invites.single;
      final orgId = invite[0]! as String;
      final members = await session.execute(
        Sql(
          'SELECT role FROM memberships '
          r'WHERE org_id = $1 AND member_key = $2',
        ),
        parameters: [orgId, memberKey],
      );
      if (members.isNotEmpty) {
        return (orgId: orgId, role: members.single[0]! as String);
      }
      if ((invite[4]! as DateTime).toUtc().isBefore(
        DateTime.now().toUtc(),
      )) {
        throw const InviteFailure(410, 'invite expired');
      }
      if ((invite[3]! as int) >= (invite[2]! as int)) {
        throw const InviteFailure(410, 'invite exhausted');
      }
      final inserted = await session.execute(
        Sql(
          'INSERT INTO memberships (org_id, member_key, role) '
          r'VALUES ($1, $2, $3) ON CONFLICT DO NOTHING',
        ),
        parameters: [orgId, memberKey, invite[1]! as String],
      );
      if (inserted.affectedRows == 0) {
        // Lost a cross-code race for this membership; consume no use.
        final winner = await session.execute(
          Sql(
            'SELECT role FROM memberships '
            r'WHERE org_id = $1 AND member_key = $2',
          ),
          parameters: [orgId, memberKey],
        );
        return (orgId: orgId, role: winner.single[0]! as String);
      }
      await session.execute(
        Sql(r'UPDATE invites SET uses = uses + 1 WHERE code = $1'),
        parameters: [code],
      );
      return (orgId: orgId, role: invite[1]! as String);
    });
  }

  @override
  Future<String?> memberRole({
    required String orgId,
    required String memberKey,
  }) async {
    final rows = await connection.execute(
      Sql(
        'SELECT role FROM memberships '
        r'WHERE org_id = $1 AND member_key = $2',
      ),
      parameters: [orgId, memberKey],
    );
    return rows.isEmpty ? null : rows.single[0]! as String;
  }

  @override
  Future<SubscriptionState?> subscriptionOf(String orgId) async {
    final rows = await connection.execute(
      Sql(r'SELECT status, period_end FROM subscriptions WHERE org_id = $1'),
      parameters: [orgId],
    );
    if (rows.isEmpty) {
      return null;
    }
    final row = rows.single;
    return SubscriptionState(
      status: row[0]! as String,
      periodEnd: (row[1] as DateTime?)?.toUtc(),
    );
  }

  @override
  Future<String?> findOrgByCustomer(String customerId) async {
    final rows = await connection.execute(
      Sql(r'SELECT org_id FROM subscriptions WHERE stripe_customer_id = $1'),
      parameters: [customerId],
    );
    return rows.isEmpty ? null : rows.single[0]! as String;
  }

  @override
  Future<void> saveSubscription({
    required String orgId,
    required String status,
    String? customerId,
    String? subscriptionId,
    DateTime? periodEnd,
  }) => connection.execute(
    Sql(
      'INSERT INTO subscriptions '
      '(org_id, stripe_customer_id, stripe_subscription_id, '
      'status, period_end) '
      r'VALUES ($1, $2, $3, $4, $5) '
      'ON CONFLICT (org_id) DO UPDATE SET '
      'stripe_customer_id = COALESCE(EXCLUDED.stripe_customer_id, '
      'subscriptions.stripe_customer_id), '
      'stripe_subscription_id = '
      'COALESCE(EXCLUDED.stripe_subscription_id, '
      'subscriptions.stripe_subscription_id), '
      'status = EXCLUDED.status, '
      'period_end = EXCLUDED.period_end, '
      'updated_at = now()',
    ),
    parameters: [orgId, customerId, subscriptionId, status, periodEnd],
  );
}
