import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:owdio/src/core/sync/sync_payload.dart';

/// One session from another linked device.
class LinkedSession {
  /// Creates a linked session row.
  const LinkedSession({
    required this.memberKey,
    required this.sessionId,
    required this.startedAt,
    required this.endedAt,
    required this.gigTitle,
    this.dosePercent,
  });

  /// Creates a row from a history payload.
  factory LinkedSession.fromJson(Map<String, Object?> json) => LinkedSession(
    memberKey: json['memberKey']! as String,
    sessionId: json['sessionId']! as int,
    startedAt: json['startedAt']! as String,
    endedAt: json['endedAt'] as String?,
    gigTitle: json['gigTitle'] as String?,
    dosePercent: (json['dosePercent'] as num?)?.toDouble(),
  );

  /// Uploading member.
  final String memberKey;

  /// Client session id (unique per member only).
  final int sessionId;

  /// Session start (ISO).
  final String startedAt;

  /// Session end (ISO) or null.
  final String? endedAt;

  /// Gig tag or null.
  final String? gigTitle;

  /// Dose percent, null for local rows (computed on detail open).
  final double? dosePercent;
}

/// Identity API failure with a UI-ready [message].
class IdentityException implements Exception {
  /// Creates a failure with [message].
  const IdentityException(this.message);

  /// Human reason.
  final String message;

  @override
  String toString() => 'IdentityException: $message';
}

/// Account linking over HTTP.
class IdentityClient {
  /// Talks to [baseUrl] through [client].
  IdentityClient({this.baseUrl = defaultSyncBaseUrl, http.Client? client})
    : _http = client ?? http.Client();

  /// Sync origin.
  final String baseUrl;

  final http.Client _http;

  /// Links [memberKey] to [provider] via a validated [idToken].
  Future<({String subject, String linkToken, List<String> memberKeys})> link({
    required String provider,
    required String idToken,
    required String memberKey,
  }) async {
    final response = await _post('/v1/identities/link', {
      'provider': provider,
      'idToken': idToken,
      'memberKey': memberKey,
    });
    if (response.statusCode == 401) {
      throw const IdentityException('Sign-in expired — try again');
    }
    if (response.statusCode == 501) {
      throw const IdentityException('Account linking is not set up yet');
    }
    _throwUnlessOk(response);
    final body = jsonDecode(response.body) as Map<String, Object?>;
    return (
      subject: body['subject']! as String,
      linkToken: body['linkToken']! as String,
      memberKeys: [
        for (final k in body['memberKeys']! as List<Object?>) k! as String,
      ],
    );
  }

  /// Removes [memberKey] from the identity behind [linkToken].
  Future<void> unlink({
    required String linkToken,
    required String memberKey,
  }) async {
    final response = await _post('/v1/identities/unlink', {
      'linkToken': linkToken,
      'memberKey': memberKey,
    });
    if (response.statusCode == 404) {
      throw const IdentityException('Link already removed');
    }
    _throwUnlessOk(response);
  }

  /// Session summaries for every member key behind [linkToken].
  Future<List<LinkedSession>> history({required String linkToken}) async {
    final http.Response response;
    try {
      response = await _http.get(
        Uri.parse('$baseUrl/v1/identities/history?linkToken=$linkToken'),
      );
    } on Exception catch (_) {
      throw const IdentityException('Sync server unreachable');
    }
    if (response.statusCode == 404) {
      throw const IdentityException('Link already removed');
    }
    _throwUnlessOk(response);
    final body = jsonDecode(response.body) as Map<String, Object?>;
    return [
      for (final s in body['sessions']! as List<Object?>)
        LinkedSession.fromJson(s! as Map<String, Object?>),
    ];
  }

  Future<http.Response> _post(String path, Map<String, Object?> json) async {
    try {
      return await _http.post(
        Uri.parse('$baseUrl$path'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode(json),
      );
    } on Exception catch (_) {
      throw const IdentityException('Sync server unreachable');
    }
  }

  void _throwUnlessOk(http.Response response) {
    if (response.statusCode != 200) {
      throw IdentityException('Request failed (HTTP ${response.statusCode})');
    }
  }
}
