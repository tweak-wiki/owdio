import 'package:dart_frog/dart_frog.dart';

/// Malformed request body.
class BadRequest implements Exception {
  /// Creates a failure with [message].
  const BadRequest(this.message);

  /// Human reason.
  final String message;
}

/// Decodes a JSON [request] body, throwing [BadRequest] when malformed.
Future<Object?> readJsonBody(Request request) async {
  try {
    return await request.json();
  } on FormatException catch (_) {
    throw const BadRequest('invalid JSON');
  }
}
