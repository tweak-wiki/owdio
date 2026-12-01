import 'package:flutter/services.dart';

/// Input candidate kinds. A2DP/BLE speaker-only outputs are never
/// surfaced as candidates by the native side.
enum AudioDeviceType {
  /// Bluetooth headset mic (SCO or LE Audio).
  bluetooth,

  /// Wired headset or USB mic.
  wired,

  /// Built-in mic — uncalibrated fallback.
  builtin,

  /// Anything else (e.g. A2DP-only outputs); never auto-selected.
  unknown,
}

AudioDeviceType _typeFrom(String? raw) => switch (raw) {
  'bluetooth' => AudioDeviceType.bluetooth,
  'wired' => AudioDeviceType.wired,
  'builtin' => AudioDeviceType.builtin,
  _ => AudioDeviceType.unknown,
};

/// A single audio input candidate.
class AudioDevice {
  /// Creates a named input candidate of the given kind.
  const AudioDevice({required this.name, required this.type});

  /// Builds a candidate from a native method-channel map.
  factory AudioDevice.fromMap(Map<String, Object?> map) {
    return AudioDevice(
      name: (map['name'] as String?) ?? '',
      type: _typeFrom(map['type'] as String?),
    );
  }

  /// OS-reported device name.
  final String name;

  /// Input kind; see [AudioDeviceType].
  final AudioDeviceType type;
}

/// Prefer a bluetooth headset, else the built-in mic. Wired and
/// unknown devices are listed but never auto-selected.
AudioDevice? preferHeadset(List<AudioDevice> devices) {
  for (final d in devices) {
    if (d.type == AudioDeviceType.bluetooth) return d;
  }
  for (final d in devices) {
    if (d.type == AudioDeviceType.builtin) return d;
  }
  return null;
}

/// Routes capture audio over `wiki.tweak.owdio/audio_route`.
class AudioRouteController {
  /// Creates a controller; channels are injectable for tests.
  AudioRouteController({MethodChannel? channel, EventChannel? events})
    : _channel = channel ?? const MethodChannel('wiki.tweak.owdio/audio_route'),
      _events =
          events ?? const EventChannel('wiki.tweak.owdio/audio_route_events');

  final MethodChannel _channel;
  final EventChannel _events;

  /// True when the last [selectPreferred] settled on the built-in mic.
  bool uncalibratedBuiltInMic = false;

  /// All input candidates the native side currently reports.
  Future<List<AudioDevice>> availableDevices() async {
    final raw = await _channel.invokeMethod<List<dynamic>>('availableDevices');
    if (raw == null) return const [];
    return [
      for (final e in raw)
        if (e is Map) AudioDevice.fromMap(Map<String, Object?>.from(e)),
    ];
  }

  /// Selects the preferred device. Only bluetooth needs an explicit
  /// native call; builtin is the default once routing is cleared.
  Future<AudioDevice?> selectPreferred() async {
    final device = preferHeadset(await availableDevices());
    if (device == null) {
      uncalibratedBuiltInMic = false;
      return null;
    }
    if (device.type == AudioDeviceType.bluetooth) {
      await _channel.invokeMethod<void>('selectBluetooth');
      uncalibratedBuiltInMic = false;
    } else {
      uncalibratedBuiltInMic = true;
    }
    return device;
  }

  /// Currently active communication device, if the native side reports one.
  Future<AudioDevice?> activeDevice() async {
    final raw = await _channel.invokeMapMethod<String, Object?>(
      'activeDevice',
    );
    if (raw == null) return null;
    return AudioDevice.fromMap(raw);
  }

  /// Clears `inCommunication` / the communication device.
  Future<void> teardown() async {
    await _channel.invokeMethod<void>('clearRouting');
    uncalibratedBuiltInMic = false;
  }

  /// Emits `'changed'` whenever the OS reports an audio-route change.
  Stream<String> get onRouteChanged =>
      _events.receiveBroadcastStream().map((e) => '$e');
}
