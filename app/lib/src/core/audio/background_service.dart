import 'package:flutter/services.dart';

/// Keeps metering alive while the app is backgrounded, per session.
abstract class BackgroundService {
  /// Enters background metering with a persistent [title]/[body] notice.
  Future<void> start({required String title, required String body});

  /// Leaves background metering.
  Future<void> stop();
}

/// [BackgroundService] over `wiki.tweak.owdio/background`.
///
/// Android runs a microphone foreground service; iOS has no handler (the
/// audio background mode plus the active session covers it) and the calls
/// no-op there.
class MethodChannelBackgroundService implements BackgroundService {
  /// Wraps [channel].
  const MethodChannelBackgroundService([
    this.channel = const MethodChannel('wiki.tweak.owdio/background'),
  ]);

  /// Background control channel.
  final MethodChannel channel;

  @override
  Future<void> start({required String title, required String body}) => _guard(
    channel.invokeMethod<void>('start', {'title': title, 'body': body}),
  );

  @override
  Future<void> stop() => _guard(channel.invokeMethod<void>('stop'));

  /// Missing handler means iOS: not an error. Native failures surface as
  /// [PlatformException] and still propagate.
  Future<void> _guard(Future<void> call) async {
    try {
      await call;
    } on MissingPluginException catch (_) {
      // No background channel on this platform; nothing to do.
    }
  }
}
