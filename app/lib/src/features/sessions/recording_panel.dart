import 'package:flutter/cupertino.dart';
import 'package:owdio/src/features/sessions/session_chart.dart';
import 'package:owdio/src/features/sessions/session_recorder.dart';
import 'package:owdio/src/testing/patrol_keys.dart';

/// Start/stop recording plus the live chart, embedded in the meter screen.
class RecordingPanel extends StatelessWidget {
  /// Creates the panel driving [recorder].
  const RecordingPanel({required this.recorder, super.key});

  /// Recording state under test.
  final SessionRecorder recorder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: recorder,
      builder: (context, _) {
        final recording = recorder.isRecording;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (recording)
              SessionChart(
                samples: recorder.samples,
                tick: recorder.chartTick,
                height: 120,
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (recording)
                  Text(
                    key: PatrolKeys.recordingLabel,
                    '● Recording ${recorder.elapsedSeconds}s',
                    semanticsLabel:
                        'Recording, ${recorder.elapsedSeconds} seconds',
                  ),
                const SizedBox(width: 8),
                CupertinoButton.filled(
                  key: recording
                      ? PatrolKeys.stopSession
                      : PatrolKeys.startSession,
                  onPressed: recording ? recorder.stop : recorder.start,
                  child: Text(recording ? 'Stop' : 'Start session'),
                ),
              ],
            ),
            if (recorder.blockMessage != null)
              Text(
                recorder.blockMessage!,
                textAlign: TextAlign.center,
              ),
            if (recorder.writeError != null)
              Text(
                recorder.writeError!,
                textAlign: TextAlign.center,
              ),
          ],
        );
      },
    );
  }
}
