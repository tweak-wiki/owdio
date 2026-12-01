import 'package:flutter_test/flutter_test.dart';

import '../fixtures/synthetic_pcm.dart';

void main() {
  test('1 kHz sine at -20 dBFS has expected RMS', () {
    final pcm = sinePcm();
    expect(rmsDbfs(pcm), closeTo(-20, 0.1));
  });

  test('same seed gives identical noise; different seeds differ', () {
    final a = noisePcm(seed: 1);
    final b = noisePcm(seed: 1);
    final c = noisePcm(seed: 2);
    expect(a, equals(b));
    expect(a, isNot(equals(c)));
  });
}
