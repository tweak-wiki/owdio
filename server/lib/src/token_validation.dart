import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:jose/jose.dart';

/// Supported identity providers.
const googleProvider = 'google';

/// Supported identity providers.
const appleProvider = 'apple';

/// JWKS endpoints by provider.
const Map<String, String> _jwksUrls = {
  googleProvider: 'https://www.googleapis.com/oauth2/v3/certs',
  appleProvider: 'https://appleid.apple.com/auth/keys',
};

/// Valid issuers by provider.
const Map<String, Set<String>> _issuers = {
  googleProvider: {'https://accounts.google.com', 'accounts.google.com'},
  appleProvider: {'https://appleid.apple.com'},
};

/// Validates a provider ID token, returning the subject or null.
///
/// Fetches the provider JWKS (links are rare user actions; no cache),
/// verifies the RS256 signature, then checks issuer, audience, and expiry.
Future<String?> validateIdentityToken({
  required String provider,
  required String idToken,
  required String expectedAudience,
  http.Client? client,
  DateTime Function()? clock,
}) async {
  final jwksUrl = _jwksUrls[provider];
  final issuers = _issuers[provider];
  if (jwksUrl == null || issuers == null) {
    return null;
  }
  final httpClient = client ?? http.Client();
  final Map<String, Object?> jwks;
  try {
    final response = await httpClient.get(Uri.parse(jwksUrl));
    if (response.statusCode != 200) {
      return null;
    }
    jwks = jsonDecode(response.body) as Map<String, Object?>;
  } on Exception {
    return null;
  }
  final JsonWebToken jwt;
  try {
    final store = JsonWebKeyStore()..addKeySet(JsonWebKeySet.fromJson(jwks));
    jwt = await JsonWebToken.decodeAndVerify(
      idToken,
      store,
      allowedArguments: ['RS256'],
    );
    // ignore: avoid_catches_without_on_clauses, untrusted tokens throw Errors
  } catch (_) {
    return null;
  }
  final now = clock?.call() ?? DateTime.now();
  final expiry = jwt.claims.expiry;
  if (expiry == null || !expiry.isAfter(now)) {
    return null;
  }
  if (!issuers.contains(jwt.claims.issuer.toString())) {
    return null;
  }
  if (!(jwt.claims.audience ?? []).contains(expectedAudience)) {
    return null;
  }
  return jwt.claims.subject;
}
