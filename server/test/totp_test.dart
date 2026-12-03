import 'package:otp/otp.dart';
import 'package:owdio_server/src/totp.dart';
import 'package:test/test.dart';

void main() {
  const secret = 'JBSWY3DPEHPK3PXP';
  final now = DateTime.utc(2026, 12, 3, 12);

  String at(DateTime at) => OTP.generateTOTPCodeString(
    secret,
    at.millisecondsSinceEpoch,
    algorithm: Algorithm.SHA1,
    isGoogle: true,
  );

  test('accepts the current step plus one step of skew', () {
    expect(verifyTotp(secret: secret, code: at(now), now: now), isTrue);
    expect(
      verifyTotp(
        secret: secret,
        code: at(now.subtract(const Duration(seconds: 30))),
        now: now,
      ),
      isTrue,
    );
    expect(
      verifyTotp(
        secret: secret,
        code: at(now.add(const Duration(seconds: 30))),
        now: now,
      ),
      isTrue,
    );
  });

  test('rejects wrong codes, far steps, and malformed input', () {
    expect(verifyTotp(secret: secret, code: '000000', now: now), isFalse);
    expect(
      verifyTotp(
        secret: secret,
        code: at(now.add(const Duration(seconds: 90))),
        now: now,
      ),
      isFalse,
    );
    expect(verifyTotp(secret: secret, code: '12345', now: now), isFalse);
    expect(verifyTotp(secret: secret, code: 'abcdef', now: now), isFalse);
  });

  test('otpauth url carries account and secret', () {
    expect(
      otpauthUrl(account: 'owdio:admin', secret: secret),
      'otpauth://totp/owdio%3Aadmin?secret=$secret&issuer=owdio',
    );
  });
}
