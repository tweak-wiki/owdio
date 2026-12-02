/// iOS audio-session parameters for headset-mic metering.
///
/// No Flutter imports: safe for the DSP isolate and unit tests.
class AudioSessionConfig {
  /// Creates the default voice-chat session parameters.
  const AudioSessionConfig();

  /// AVAudioSession category enabling mic input with playback.
  static const String category = 'AVAudioSessionCategoryPlayAndRecord';

  /// AVAudioSession mode optimised for voice communication (HFP path).
  static const String mode = 'AVAudioSessionModeVoiceChat';

  /// Allows routing audio to Bluetooth HFP devices.
  static const String optionAllowBluetooth = 'allowBluetooth';

  /// Allows routing audio to Bluetooth A2DP devices.
  static const String optionAllowBluetoothA2DP = 'allowBluetoothA2DP';

  /// Routes output to the speaker when no headset is connected.
  static const String optionDefaultToSpeaker = 'defaultToSpeaker';

  /// Category options: prefer the headset mic, fall back to speaker output.
  static const Set<String> options = {
    optionAllowBluetooth,
    optionAllowBluetoothA2DP,
    optionDefaultToSpeaker,
  };

  /// Arguments for the `configure` method-channel call.
  Map<String, Object> toPlatformMap() => {
    'category': category,
    'mode': mode,
    'options': options.toList(),
  };
}

/// Current audio input route, keyed off the AVAudioSession port type.
class RouteInfo {
  /// Creates a route observation for [portType].
  const RouteInfo(this.portType);

  /// Decodes a route sent over the method channel; missing port is empty.
  factory RouteInfo.fromMap(Map<Object?, Object?> map) =>
      RouteInfo((map['portType'] as String?) ?? '');

  /// Input port type, e.g. `BluetoothHFP`, `BuiltInMic`.
  final String portType;

  /// Port types that carry a headset microphone.
  static const Set<String> headsetInputPortTypes = {
    'BluetoothHFP',
    'BluetoothLE',
    'HeadsetMic',
    'USBAudio',
  };

  /// Whether this route uses a headset mic (blank/unknown means built-in).
  bool get isHeadsetInput => headsetInputPortTypes.contains(portType.trim());
}

/// What the app should do after a route observation.
enum RouteAction {
  /// Route unchanged; keep metering untouched.
  none,

  /// Input moved (or may have moved); re-assert the session config.
  reassert,

  /// Headset mic is gone; continue on the fallback input and log a marker.
  fallback;

  /// `fallback` continues metering but must write a route-change marker.
  bool get needsMarker => this == RouteAction.fallback;
}

/// Decides the response to an audio-route observation.
class RoutePolicy {
  /// Reason string the Swift plugin sends for route-change notifications.
  static const String routeChangeReason = 'routeChange';

  /// [previous] is null on the first observation (always re-assert).
  static RouteAction actionFor(
    RouteInfo? previous,
    RouteInfo current, {
    String? reason,
  }) {
    if (previous == null) return RouteAction.reassert;
    if (previous.portType == current.portType && reason != routeChangeReason) {
      return RouteAction.none;
    }
    if (previous.isHeadsetInput && !current.isHeadsetInput) {
      return RouteAction.fallback;
    }
    return RouteAction.reassert;
  }
}
