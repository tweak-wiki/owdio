import 'dart:math';

/// Crockford-ish alphabet without confusables (no 0/O, 1/I/L).
const String _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

String _code(Random random, int length) => String.fromCharCodes([
  for (var i = 0; i < length; i++)
    _alphabet.codeUnitAt(random.nextInt(_alphabet.length)),
]);

/// Server-side org id (8 chars).
String generateOrgId([Random? random]) => _code(random ?? Random.secure(), 8);

/// Human-typable invite code (6 chars).
String generateInviteCode([Random? random]) =>
    _code(random ?? Random.secure(), 6);
