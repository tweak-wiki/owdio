import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owdio/src/core/audio/audio_route_monitor.dart';
import 'package:owdio/src/core/audio/audio_session.dart';
import 'package:owdio/src/core/audio/audio_session_config.dart';

/// Fake audio session shared with main_test's launch tests.
class MockAudioSession extends Mock implements AudioSession {}

void main() {
  late MockAudioSession session;
  late StreamController<RouteInfo> routes;

  setUp(() {
    session = MockAudioSession();
    // Broadcast: a single-subscription close() future never completes
    // when the monitor under test never listens.
    routes = StreamController<RouteInfo>.broadcast();
    addTearDown(routes.close);
    when(() => session.configure()).thenAnswer((_) async {});
    when(() => session.reassert()).thenAnswer((_) async {});
    when(() => session.deactivate()).thenAnswer((_) async {});
    when(() => session.routeChanges()).thenAnswer((_) => routes.stream);
  });

  AudioRouteMonitor startMonitor() {
    final monitor = AudioRouteMonitor(session: session);
    addTearDown(monitor.stop);
    return monitor;
  }

  test('fresh monitor has no route, action, or subscription', () {
    final monitor = startMonitor();
    expect(monitor.currentRoute, isNull);
    expect(monitor.lastAction, isNull);
    expect(monitor.isMonitoring, isFalse);
  });

  test('start configures and subscribes', () async {
    final monitor = startMonitor();
    await monitor.start();

    verify(() => session.configure()).called(1);
    expect(monitor.isMonitoring, isTrue);
  });

  test('first route event re-asserts the session', () async {
    final monitor = startMonitor();
    await monitor.start();

    routes.add(const RouteInfo('BluetoothHFP'));
    await pumpEventQueue();

    verify(() => session.reassert()).called(1);
    expect(monitor.lastAction, RouteAction.reassert);
    expect(monitor.currentRoute!.portType, 'BluetoothHFP');
  });

  test('unchanged route takes no action', () async {
    final monitor = startMonitor();
    await monitor.start();

    routes.add(const RouteInfo('BluetoothHFP'));
    await pumpEventQueue();
    routes.add(const RouteInfo('BluetoothHFP'));
    await pumpEventQueue();

    verify(() => session.reassert()).called(1);
    expect(monitor.lastAction, RouteAction.none);
  });

  test('headset loss falls back without re-asserting', () async {
    final monitor = startMonitor();
    await monitor.start();

    routes.add(const RouteInfo('BluetoothHFP'));
    await pumpEventQueue();
    routes.add(const RouteInfo('BuiltInMic'));
    await pumpEventQueue();

    // One reassert for the first observation; the loss itself falls back.
    verify(() => session.reassert()).called(1);
    expect(monitor.lastAction, RouteAction.fallback);
    expect(monitor.currentRoute!.isHeadsetInput, isFalse);
    expect(monitor.isMonitoring, isTrue);
  });

  test('stop cancels the subscription', () async {
    final monitor = startMonitor();
    await monitor.start();
    expect(monitor.isMonitoring, isTrue);

    await monitor.stop();
    expect(monitor.isMonitoring, isFalse);

    routes.add(const RouteInfo('BluetoothHFP'));
    await pumpEventQueue();
    verifyNever(() => session.reassert());
    expect(monitor.lastAction, isNull);
  });

  test('start idles when the channel is missing', () async {
    when(
      () => session.configure(),
    ).thenThrow(MissingPluginException('no audio_session'));
    final monitor = startMonitor();
    await monitor.start();

    expect(monitor.isMonitoring, isFalse);
    verifyNever(() => session.routeChanges());
  });

  test('stop deactivates the session', () async {
    final monitor = startMonitor();
    await monitor.start();
    await monitor.stop();

    verify(() => session.deactivate()).called(1);
  });

  test('stop tolerates a missing channel', () async {
    when(
      () => session.deactivate(),
    ).thenThrow(MissingPluginException('no audio_session'));
    final monitor = startMonitor();
    await monitor.start();
    await monitor.stop();

    expect(monitor.isMonitoring, isFalse);
  });
}
