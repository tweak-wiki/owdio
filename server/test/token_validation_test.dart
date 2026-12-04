import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jose/jose.dart';
import 'package:owdio_server/src/token_validation.dart';
import 'package:test/test.dart';

final _now = DateTime.utc(2026, 12, 4, 12);

String _fixture(String name) => File('test/fixtures/$name').readAsStringSync();

Future<String> _mint({
  String iss = 'https://accounts.google.com',
  String aud = 'test-client',
  String sub = 'subject-1',
  DateTime? exp,
  String keyId = 'test-key-1',
}) async {
  final builder = JsonWebSignatureBuilder()
    ..jsonContent = {
      'iss': iss,
      'aud': aud,
      'sub': sub,
      'exp':
          ((exp ?? _now.add(const Duration(hours: 1))).millisecondsSinceEpoch ~/
          1000),
    }
    ..addRecipient(
      JsonWebKey.fromPem(_fixture('rsa_private.pem'), keyId: keyId),
      algorithm: 'RS256',
    );
  return builder.build().toCompactSerialization();
}

MockClient _jwksClient({int status = 200}) {
  final jwks = jsonEncode({
    'keys': [jsonDecode(_fixture('rsa_jwk.json'))],
  });
  return MockClient((_) async => http.Response(jwks, status));
}

void main() {
  test('google token validates to its subject', () async {
    expect(
      await validateIdentityToken(
        provider: 'google',
        idToken: await _mint(),
        expectedAudience: 'test-client',
        client: _jwksClient(),
        clock: () => _now,
      ),
      'subject-1',
    );
  });

  test('apple token validates to its subject', () async {
    expect(
      await validateIdentityToken(
        provider: 'apple',
        idToken: await _mint(iss: 'https://appleid.apple.com'),
        expectedAudience: 'test-client',
        client: _jwksClient(),
        clock: () => _now,
      ),
      'subject-1',
    );
  });

  test('rejects wrong audience, issuer, and expiry', () async {
    Future<String?> validate(String token) => validateIdentityToken(
      provider: 'google',
      idToken: token,
      expectedAudience: 'test-client',
      client: _jwksClient(),
      clock: () => _now,
    );

    expect(await validate(await _mint(aud: 'other-client')), isNull);
    expect(await validate(await _mint(iss: 'https://evil.example')), isNull);
    expect(
      await validate(
        await _mint(exp: _now.subtract(const Duration(seconds: 1))),
      ),
      isNull,
    );
  });

  test('rejects tampered tokens and unknown providers', () async {
    Future<String?> validate(String provider, String token) =>
        validateIdentityToken(
          provider: provider,
          idToken: token,
          expectedAudience: 'test-client',
          client: _jwksClient(),
          clock: () => _now,
        );

    final good = await _mint();
    final tampered = '${good.substring(0, good.length - 4)}AAAA';
    expect(await validate('google', tampered), isNull);
    expect(await validate('google', 'not-a-jwt'), isNull);
    expect(await validate('facebook', good), isNull);
  });

  test('rejects non-RS256 tokens', () async {
    final builder = JsonWebSignatureBuilder()
      ..jsonContent = {
        'iss': 'https://accounts.google.com',
        'aud': 'test-client',
        'sub': 'subject-1',
        'exp':
            _now.add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000,
      }
      ..addRecipient(
        JsonWebKey.fromJson({
          'kty': 'oct',
          'k':
              'AyM1SysPpbyDfgZld3umj1qzKObwVMkoqQ-EstJQLr_T-1qS0gZH75aKt'
              'MN3Yj0iPS4hcgUuTwjAzZr1Z9CAow',
        }),
        algorithm: 'HS256',
      );
    expect(
      await validateIdentityToken(
        provider: 'google',
        idToken: builder.build().toCompactSerialization(),
        expectedAudience: 'test-client',
        client: _jwksClient(),
        clock: () => _now,
      ),
      isNull,
    );
  });

  test('null when the JWKS endpoint fails', () async {
    expect(
      await validateIdentityToken(
        provider: 'google',
        idToken: await _mint(),
        expectedAudience: 'test-client',
        client: _jwksClient(status: 500),
        clock: () => _now,
      ),
      isNull,
    );
  });
}
