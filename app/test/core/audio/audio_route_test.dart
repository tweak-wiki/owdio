import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/audio/audio_route.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const method = MethodChannel('wiki.tweak.owdio/audio_route');
  const event = EventChannel('wiki.tweak.owdio/audio_route_events');

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  var devices = <Map<String, String>>[];

  setUp(() {
    calls.clear();
    devices = [];
    messenger
      ..setMockMethodCallHandler(method, (call) async {
        calls.add(call);
        if (call.method == 'availableDevices') {
          return List<Map<String, String>>.from(devices);
        }
        if (call.method == 'activeDevice') {
          return {'name': 'BT Headset', 'type': 'bluetooth'};
        }
        return null;
      })
      ..setMockStreamHandler(
        event,
        MockStreamHandler.inline(
          onListen: (args, events) {
            events.success('changed');
          },
        ),
      );
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(method, null)
      ..setMockStreamHandler(event, null);
  });

  test('prefers bluetooth when present', () async {
    devices = [
      {'name': 'Built-in Mic', 'type': 'builtin'},
      {'name': 'BT Headset', 'type': 'bluetooth'},
    ];
    final c = AudioRouteController();

    final picked = await c.selectPreferred();

    expect(picked?.name, 'BT Headset');
    expect(c.uncalibratedBuiltInMic, isFalse);
    expect(calls.map((e) => e.method), contains('selectBluetooth'));
  });

  test('falls back to builtin without native select', () async {
    devices = [
      {'name': 'Wired', 'type': 'wired'},
      {'name': 'Built-in Mic', 'type': 'builtin'},
    ];
    final c = AudioRouteController();

    final picked = await c.selectPreferred();

    expect(picked?.type, AudioDeviceType.builtin);
    expect(c.uncalibratedBuiltInMic, isTrue);
    expect(calls.map((e) => e.method), isNot(contains('selectBluetooth')));
  });

  test('teardown invokes clearRouting', () async {
    final c = AudioRouteController();

    await c.teardown();

    expect(calls.map((e) => e.method), contains('clearRouting'));
    expect(c.uncalibratedBuiltInMic, isFalse);
  });

  test('unknown type string maps to unknown', () async {
    devices = [
      {'name': 'A2DP', 'type': 'a2dp'},
    ];
    final c = AudioRouteController();

    final found = await c.availableDevices();

    expect(found.single.type, AudioDeviceType.unknown);
    expect(await c.selectPreferred(), isNull);
  });

  test('activeDevice returns the native communication device', () async {
    final c = AudioRouteController();

    final active = await c.activeDevice();

    expect(active?.name, 'BT Headset');
    expect(calls.map((e) => e.method), contains('activeDevice'));
  });

  test('route event surfaces', () async {
    final c = AudioRouteController();

    await expectLater(c.onRouteChanged, emits('changed'));
  });
}
