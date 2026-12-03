import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:owdio/src/core/sync/sync_payload.dart';

/// Upload outcome.
class SyncResult {
  /// Creates an outcome; exactly one of [error] or success.
  const SyncResult._(this.statusCode, this.error, {this.lapsed = false});

  /// Successful upload.
  const SyncResult.ok() : this._(200, null);

  /// Failed upload with [error] for the UI.
  const SyncResult.error(this.error) : statusCode = 0, lapsed = false;

  /// Subscription lapsed: sync pauses, local metering continues.
  const SyncResult.lapsed()
    : this._(
        402,
        'Subscription lapsed — sync paused. Local metering is unaffected.',
        lapsed: true,
      );

  /// HTTP status (200 on success, 0 on transport failure).
  final int statusCode;

  /// Human error, null on success.
  final String? error;

  /// Whether the failure is a lapsed subscription.
  final bool lapsed;

  /// Whether the batch landed.
  bool get uploaded => error == null;
}

/// POSTs [payload] to `/v1/sync`. Synchronous, user-triggered, never
/// backgrounded.
typedef SyncClient = Future<SyncResult> Function(Map<String, Object?> payload);

/// HTTP [SyncClient] posting to [HttpSyncClient.baseUrl].
class HttpSyncClient {
  /// Posts to [baseUrl]/v1/sync through [client].
  HttpSyncClient({this.baseUrl = defaultSyncBaseUrl, http.Client? client})
    : _http = client ?? http.Client();

  /// Console origin, e.g. `https://owdio.tweak.wiki`.
  final String baseUrl;

  final http.Client _http;

  /// Uploads [payload], mapping transport and server failures to results.
  Future<SyncResult> upload(Map<String, Object?> payload) async {
    http.Response response;
    try {
      response = await _http.post(
        Uri.parse('$baseUrl/v1/sync'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode(payload),
      );
    } on Exception catch (_) {
      return const SyncResult.error('Sync server unreachable');
    }
    if (response.statusCode == 200) {
      return const SyncResult.ok();
    }
    if (response.statusCode == 400) {
      return SyncResult.error('Server rejected the payload: ${response.body}');
    }
    if (response.statusCode == 402) {
      return const SyncResult.lapsed();
    }
    return SyncResult.error('Sync failed (HTTP ${response.statusCode})');
  }
}
