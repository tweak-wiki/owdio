import 'package:flutter/cupertino.dart';
import 'package:owdio/src/core/calendar/calendar_service.dart';
import 'package:owdio/src/core/calibration/calibration.dart';
import 'package:owdio/src/core/dose/dose_alerts_controller.dart';
import 'package:owdio/src/core/identity/identity_service.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:owdio/src/core/sync/sync_client.dart';
import 'package:owdio/src/features/calibration/calibration_controller.dart';
import 'package:owdio/src/features/calibration/calibration_view.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';
import 'package:owdio/src/features/sessions/recording_panel.dart';
import 'package:owdio/src/features/sessions/session_recorder.dart';
import 'package:owdio/src/features/sessions/sessions_list_view.dart';
import 'package:owdio/src/features/sessions/share_csv.dart';

/// Formats a level in decibels; non-finite values render as an em dash.
String formatDb(double value) =>
    value.isFinite ? '${value.toStringAsFixed(1)} dB' : '—';

/// Full spoken label for a reading, units included.
///
/// Used as the [Semantics] label so screen readers announce the value,
/// e.g. 'Instant level 83.2 decibels A-weighted'.
String levelSemanticsLabel({
  required String name,
  required double value,
  required String weighting,
}) {
  if (!value.isFinite) {
    return '$name level unavailable';
  }
  return '$name level ${value.toStringAsFixed(1)} decibels $weighting';
}

/// Meter screen: live levels, calibration state, and session recording.
class MeterView extends StatelessWidget {
  /// Creates the meter screen showing [controller]'s levels.
  const MeterView({
    required this.controller,
    required this.calibration,
    required this.alerts,
    required this.recorder,
    required this.repo,
    required this.calendar,
    required this.orgs,
    required this.identity,
    required this.syncClient,
    this.shareCsv = shareCsvFile,
    super.key,
  });

  /// Meter state this view listens to.
  final MeterController controller;

  /// Calibration state driving the badge and the calibration screen.
  final CalibrationController calibration;

  /// Dose alerts driving the dose chip and banners.
  final DoseAlertsController alerts;

  /// Recording state driving the recording panel.
  final SessionRecorder recorder;

  /// Session persistence for the history screen.
  final SessionRepository repo;

  /// Gig tagging source for the history screen.
  final CalendarService calendar;

  /// Orgs and associations for the history screen.
  final OrgStore orgs;

  /// Account linking for the teams screen.
  final IdentityService identity;

  /// Upload transport for the history screen.
  final SyncClient syncClient;

  /// CSV share hook (injected in tests).
  final Future<void> Function(String csv, String filename) shareCsv;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute<void>(
              builder: (_) => SessionsListView(
                repo: repo,
                calendar: calendar,
                orgs: orgs,
                identity: identity,
                syncClient: syncClient,
                shareCsv: shareCsv,
              ),
            ),
          ),
          child: const Text('Sessions'),
        ),
        middle: const Text('owdio'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute<void>(
              builder: (_) => CalibrationView(
                controller: calibration,
                meter: controller,
              ),
            ),
          ),
          child: const Text('Calibrate'),
        ),
      ),
      child: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([controller, calibration, alerts]),
          builder: (context, _) {
            final levels = controller.levels;
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CalibrationBadge(state: calibration.state),
                  _DoseChip(alerts: alerts),
                  if (alerts.overExposed)
                    _OverExposureBanner(
                      calibrated: calibration.state.isActiveCalibrated,
                      onCalibrate: () => Navigator.of(context).push(
                        CupertinoPageRoute<void>(
                          builder: (_) => CalibrationView(
                            controller: calibration,
                            meter: controller,
                          ),
                        ),
                      ),
                    ),
                  if (alerts.ncNoteVisible) const _NcNote(),
                  const SizedBox(height: 24),
                  _LevelRow(
                    title: 'Instant',
                    name: 'Instant',
                    value: levels.instantA,
                    weighting: 'A-weighted',
                    large: true,
                  ),
                  const SizedBox(height: 16),
                  _LevelRow(
                    title: 'LAeq rolling',
                    name: 'Rolling average',
                    value: levels.leqRolling,
                    weighting: 'A-weighted',
                  ),
                  _LevelRow(
                    title: 'LAFmax hold',
                    name: 'Maximum hold',
                    value: levels.maxHold,
                    weighting: 'A-weighted',
                  ),
                  _LevelRow(
                    title: 'LCpeak',
                    name: 'Peak',
                    value: levels.peakC,
                    weighting: 'C-weighted',
                  ),
                  RecordingPanel(recorder: recorder),
                  const Spacer(),
                  const Text(
                    'Indicative sound levels. Not IEC 61672 compliant.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LevelRow extends StatelessWidget {
  const _LevelRow({
    required this.title,
    required this.name,
    required this.value,
    required this.weighting,
    this.large = false,
  });

  final String title;
  final String name;
  final double value;
  final String weighting;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: levelSemanticsLabel(
        name: name,
        value: value,
        weighting: weighting,
      ),
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title),
          Text(
            formatDb(value),
            style: large ? const TextStyle(fontSize: 48) : null,
          ),
        ],
      ),
    );
  }
}

/// Calibration status badge: text plus icon, never color-only.
class _CalibrationBadge extends StatelessWidget {
  /// Creates the badge for [state].
  const _CalibrationBadge({required this.state});

  /// Calibration state to summarize.
  final CalibrationState state;

  @override
  Widget build(BuildContext context) {
    final record = state.activeRecord;
    final IconData icon;
    final String text;
    if (record == null) {
      icon = CupertinoIcons.exclamationmark_triangle;
      text = 'UNCALIBRATED';
    } else if (record.isExpired(DateTime.now())) {
      icon = CupertinoIcons.clock;
      text = 'RECALIBRATE';
    } else {
      icon = CupertinoIcons.checkmark_seal;
      text = 'CALIBRATED';
    }
    return Semantics(
      label: 'Calibration status: $text. ${state.active.label}',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon),
          const SizedBox(width: 4),
          Text(text),
        ],
      ),
    );
  }
}

/// Live dose chip: percent of the NIOSH allowance plus the HSE band.
class _DoseChip extends StatelessWidget {
  /// Creates the chip over [alerts].
  const _DoseChip({required this.alerts});

  /// Dose state to summarize.
  final DoseAlertsController alerts;

  @override
  Widget build(BuildContext context) {
    final dose = alerts.dosePercent;
    final text = 'Dose ${dose.toStringAsFixed(0)}% · ${alerts.hseBand.label}';
    return Semantics(
      label:
          'Noise dose ${dose.toStringAsFixed(0)} percent. '
          '${alerts.hseBand.description}',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(CupertinoIcons.gauge),
          const SizedBox(width: 4),
          Text(text),
        ],
      ),
    );
  }
}

/// Over-exposure banner with a calibration link when uncalibrated.
class _OverExposureBanner extends StatelessWidget {
  /// Creates the banner; [onCalibrate] opens the calibration flow.
  const _OverExposureBanner({
    required this.calibrated,
    required this.onCalibrate,
  });

  /// Whether the active envelope is calibrated.
  final bool calibrated;

  /// Opens guided calibration.
  final VoidCallback onCalibrate;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: CupertinoColors.systemRed.withValues(alpha: 0.15),
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          const Icon(CupertinoIcons.exclamationmark_octagon),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              calibrated
                  ? 'Daily noise dose reached'
                  : 'UNCALIBRATED — daily noise dose reached',
            ),
          ),
          if (!calibrated)
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: onCalibrate,
              child: const Text('Calibrate'),
            ),
        ],
      ),
    );
  }
}

/// Persistent note: NC attenuates the mic reading, not necessarily the room.
class _NcNote extends StatelessWidget {
  /// Creates the note.
  const _NcNote();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(CupertinoIcons.info),
        SizedBox(width: 4),
        Flexible(
          child: Text(
            'Noise Cancellation attenuates the mic reading — '
            'the room may be louder',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
