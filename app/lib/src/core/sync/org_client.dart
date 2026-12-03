import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:owdio/src/core/sync/sync_payload.dart';

/// Redeemed membership.
class Membership {
  /// Creates a membership of [orgId]/[orgName] with [role].
  const Membership({
    required this.orgId,
    required this.orgName,
    required this.role,
  });

  /// Org id.
  final String orgId;

  /// Display name.
  final String orgName;

  /// Granted role.
  final String role;
}

/// Org role + subscription snapshot.
class OrgStatus {
  /// Creates a snapshot with [role] and raw [subscription] status.
  const OrgStatus({required this.role, required this.subscription});

  /// Member role, null for strangers.
  final String? role;

  /// Raw subscription status (`active`, `past_due`, …), null when never
  /// subscribed.
  final String? subscription;

  /// Whether uploads currently flow.
  bool get coversSync => subscription == 'active' || subscription == 'trialing';
}

/// Org API failure with a UI-ready [message].
class OrgClientException implements Exception {
  /// Creates a failure with [message].
  const OrgClientException(this.message);

  /// Human reason.
  final String message;

  @override
  String toString() => 'OrgClientException: $message';
}

/// Org invites, status, and checkout over HTTP.
class OrgClient {
  /// Talks to [baseUrl] through [client].
  OrgClient({this.baseUrl = defaultSyncBaseUrl, http.Client? client})
    : _http = client ?? http.Client();

  /// Console origin.
  final String baseUrl;

  final http.Client _http;

  /// Redeems invite [code] for [memberKey].
  Future<Membership> redeem({
    required String code,
    required String memberKey,
  }) async {
    final response = await _post('/v1/invites/redeem', {
      'code': code,
      'memberKey': memberKey,
    });
    if (response.statusCode == 404) {
      throw const OrgClientException('Unknown invite code');
    }
    if (response.statusCode == 410) {
      throw const OrgClientException('Invite expired or exhausted');
    }
    _throwUnlessOk(response);
    final body = jsonDecode(response.body) as Map<String, Object?>;
    return Membership(
      orgId: body['orgId']! as String,
      orgName: body['orgName']! as String,
      role: body['role']! as String,
    );
  }

  /// Fetches [memberKey]'s role and [orgId]'s subscription.
  Future<OrgStatus> status({
    required String orgId,
    required String memberKey,
  }) async {
    final http.Response response;
    try {
      response = await _http.get(
        Uri.parse('$baseUrl/v1/orgs/$orgId/status?memberKey=$memberKey'),
      );
    } on Exception catch (_) {
      throw const OrgClientException('Sync server unreachable');
    }
    _throwUnlessOk(response);
    final body = jsonDecode(response.body) as Map<String, Object?>;
    final subscription = body['subscription'] as Map<String, Object?>?;
    return OrgStatus(
      role: body['role'] as String?,
      subscription: subscription?['status'] as String?,
    );
  }

  /// Creates a subscription Checkout session, returning its URL.
  Future<String> checkout({
    required String orgId,
    required String successUrl,
    required String cancelUrl,
  }) async {
    final response = await _post('/v1/orgs/$orgId/checkout', {
      'successUrl': successUrl,
      'cancelUrl': cancelUrl,
    });
    if (response.statusCode == 500) {
      throw const OrgClientException('Billing not configured on the server');
    }
    _throwUnlessOk(response);
    final body = jsonDecode(response.body) as Map<String, Object?>;
    return body['url']! as String;
  }

  Future<http.Response> _post(String path, Map<String, Object?> json) async {
    try {
      return await _http.post(
        Uri.parse('$baseUrl$path'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode(json),
      );
    } on Exception catch (_) {
      throw const OrgClientException('Sync server unreachable');
    }
  }

  void _throwUnlessOk(http.Response response) {
    if (response.statusCode != 200) {
      throw OrgClientException('Request failed (HTTP ${response.statusCode})');
    }
  }
}
