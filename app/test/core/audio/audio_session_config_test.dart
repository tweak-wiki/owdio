import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/audio/audio_session_config.dart';

void main() {
  group('AudioSessionConfig constants', () {
    test('matches AVAudioSession design values', () {
      expect(
        AudioSessionConfig.category,
        'AVAudioSessionCategoryPlayAndRecord',
      );
      expect(
        AudioSessionConfig.mode,
        'AVAudioSessionModeVoiceChat',
      );
      expect(
        AudioSessionConfig.options,
        {'allowBluetooth', 'allowBluetoothA2DP', 'defaultToSpeaker'},
      );
    });

    test('toPlatformMap carries category, mode and options', () {
      final map = const AudioSessionConfig().toPlatformMap();
      expect(map['category'], 'AVAudioSessionCategoryPlayAndRecord');
      expect(map['mode'], 'AVAudioSessionModeVoiceChat');
      expect(
        map['options'],
        containsAll([
          'allowBluetooth',
          'allowBluetoothA2DP',
          'defaultToSpeaker',
        ]),
      );
    });
  });

  group('RouteInfo.isHeadsetInput', () {
    test('true for headset port types', () {
      const ports = ['BluetoothHFP', 'BluetoothLE', 'HeadsetMic', 'USBAudio'];
      for (final port in ports) {
        expect(RouteInfo(port).isHeadsetInput, isTrue, reason: port);
      }
    });

    test('false for built-in mic and others', () {
      const ports = ['BuiltInMic', 'BuiltInReceiver', 'Speaker', 'Unknown'];
      for (final port in ports) {
        expect(RouteInfo(port).isHeadsetInput, isFalse, reason: port);
      }
    });

    test('false for unknown, empty and whitespace port types', () {
      for (final port in ['SomeFuturePort', '', '   ']) {
        expect(RouteInfo(port).isHeadsetInput, isFalse, reason: '[$port]');
      }
    });
    test('fromMap defaults missing or null portType to empty', () {
      expect(RouteInfo.fromMap({}).portType, isEmpty);
      expect(RouteInfo.fromMap({'portType': null}).portType, isEmpty);
      expect(
        RouteInfo.fromMap({'portType': 'BluetoothHFP'}).isHeadsetInput,
        isTrue,
      );
    });
  });

  group('RoutePolicy.actionFor', () {
    test('none when route is identical', () {
      expect(
        RoutePolicy.actionFor(
          const RouteInfo('BuiltInMic'),
          const RouteInfo('BuiltInMic'),
        ),
        RouteAction.none,
      );
    });

    test('reassert when port type changes to headset', () {
      expect(
        RoutePolicy.actionFor(
          const RouteInfo('BuiltInMic'),
          const RouteInfo('BluetoothHFP'),
        ),
        RouteAction.reassert,
      );
    });

    test('fallback with marker when headset lost', () {
      final action = RoutePolicy.actionFor(
        const RouteInfo('BluetoothHFP'),
        const RouteInfo('BuiltInMic'),
      );
      expect(action, RouteAction.fallback);
      expect(action.needsMarker, isTrue);
    });

    test('reassert on routeChange reason even when port matches', () {
      expect(
        RoutePolicy.actionFor(
          const RouteInfo('BluetoothHFP'),
          const RouteInfo('BluetoothHFP'),
          reason: 'routeChange',
        ),
        RouteAction.reassert,
      );
    });

    test('reassert on first route when previous is null', () {
      expect(
        RoutePolicy.actionFor(null, const RouteInfo('BuiltInMic')),
        RouteAction.reassert,
      );
    });

    test('unrelated reason keeps identical route a no-op', () {
      expect(
        RoutePolicy.actionFor(
          const RouteInfo('BuiltInMic'),
          const RouteInfo('BuiltInMic'),
          reason: 'categoryChange',
        ),
        RouteAction.none,
      );
    });
  });
}
