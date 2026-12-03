import 'package:otp/otp.dart';

/// Verifies a 6-digit TOTP [code] against a base32 [secret].
///
/// Authenticator-app settings (SHA1, 30 s steps) with ±1 step of clock
/// skew tolerated. [now] is injectable for deterministic tests.
bool verifyTotp({
  required String secret,
  required String code,
  required DateTime now,
}) {
  if (!RegExp(r'^\d{6}$').hasMatch(code)) {
    return false;
  }
  final millis = now.millisecondsSinceEpoch;
  for (final skewMinutes in [-1, 0, 1]) {
    final candidate = OTP.generateTOTPCodeString(
      secret,
      millis + skewMinutes * 30 * 1000,
      algorithm: Algorithm.SHA1,
      isGoogle: true,
    );
    if (candidate == code) {
      return true;
    }
  }
  return false;
}

/// Enrollment URI for [account] to show (or QR-encode) in the console.
String otpauthUrl({required String account, required String secret}) =>
    'otpauth://totp/${Uri.encodeComponent(account)}'
    '?secret=$secret&issuer=${Uri.encodeComponent('owdio')}';
