import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/audio/background_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('wiki.tweak.owdio/background');
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('start forwards title and body', () async {
    const service = MethodChannelBackgroundService();
    await service.start(title: 'owdio', body: 'Recording noise levels');

    expect(calls, hasLength(1));
    expect(calls.single.method, 'start');
    expect(calls.single.arguments, {
      'title': 'owdio',
      'body': 'Recording noise levels',
    });
  });

  test('stop forwards', () async {
    const service = MethodChannelBackgroundService();
    await service.stop();

    expect(calls.single.method, 'stop');
  });

  test('missing channel no-ops (the iOS case)', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (_) async => throw MissingPluginException('no background channel'),
        );
    const service = MethodChannelBackgroundService();

    await service.start(title: 't', body: 'b');
    await service.stop();
  });
}
