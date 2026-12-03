import 'package:owdio_server/src/org_ids.dart';
import 'package:test/test.dart';

void main() {
  test('org ids are 8 unambiguous chars', () {
    final ids = {for (var i = 0; i < 100; i++) generateOrgId()};
    expect(ids, hasLength(100));
    for (final id in ids) {
      expect(id.length, 8);
      expect(id, matches(RegExp(r'^[A-Z2-9]+$')));
      expect(id, isNot(contains(RegExp('[01OIL]'))));
    }
  });

  test('invite codes are 6 unambiguous chars', () {
    final codes = {for (var i = 0; i < 100; i++) generateInviteCode()};
    expect(codes, hasLength(100));
    for (final code in codes) {
      expect(code.length, 6);
      expect(code, isNot(contains(RegExp('[01OIL]'))));
    }
  });
}
