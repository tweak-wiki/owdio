import 'package:flutter/services.dart';
import 'package:owdio/src/core/audio/audio_session_config.dart';

/// Decodes a route event from the native event channel.
RouteInfo routeInfoFromEvent(Object? event) {
  if (event is String) return RouteInfo(event);
  if (event is Map) return RouteInfo.fromMap(event.cast<Object?, Object?>());
  return const RouteInfo('');
}

/// iOS audio-session control over `wiki.tweak.owdio/audio_session`.
class AudioSession {
  /// Creates audio-session control.
  const AudioSession();

  static const MethodChannel _channel = MethodChannel(
    'wiki.tweak.owdio/audio_session',
  );
  static const EventChannel _routeEvents = EventChannel(
    'wiki.tweak.owdio/audio_session/route',
  );

  /// Applies the voice-chat session category (Bluetooth mic preferred).
  Future<void> configure() => _channel.invokeMethod(
    'configure',
    const AudioSessionConfig().toPlatformMap(),
  );

  /// Re-asserts the session config after a route change.
  Future<void> reassert() => _channel.invokeMethod('reassert');

  /// Deactivates the session so background audio stops with the session.
  Future<void> deactivate() => _channel.invokeMethod('deactivate');

  /// Broadcast stream of input-route observations.
  Stream<RouteInfo> routeChanges() =>
      _routeEvents.receiveBroadcastStream().map(routeInfoFromEvent);
}
