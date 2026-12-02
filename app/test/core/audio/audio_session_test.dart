import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/audio/audio_session.dart';
import 'package:owdio/src/core/audio/audio_session_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('wiki.tweak.owdio/audio_session');
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return null;
        });
  });
  test('reassert invokes reassert', () async {
    await const AudioSession().reassert();
    expect(calls, hasLength(1));
    expect(calls.single.method, 'reassert');
  });

  test('routeInfoFromEvent decodes string, map, null and junk', () {
    expect(routeInfoFromEvent('BluetoothHFP').isHeadsetInput, isTrue);
    expect(
      routeInfoFromEvent({'portType': 'BuiltInMic'}).portType,
      'BuiltInMic',
    );
    expect(routeInfoFromEvent(null).portType, isEmpty);
    expect(routeInfoFromEvent(42).portType, isEmpty);
  });

  test('configure invokes configure with platform map', () async {
    await const AudioSession().configure();
    expect(calls, hasLength(1));
    expect(calls.single.method, 'configure');
    expect(calls.single.arguments, const AudioSessionConfig().toPlatformMap());
  });

  test('routeChanges returns a broadcast stream of RouteInfo', () {
    expect(const AudioSession().routeChanges(), isA<Stream<RouteInfo>>());
  });

  test('deactivate invokes deactivate', () async {
    await const AudioSession().deactivate();
    expect(calls, hasLength(1));
    expect(calls.single.method, 'deactivate');
  });
}
