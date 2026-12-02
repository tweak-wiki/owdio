import 'package:flutter/cupertino.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';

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

/// Display-only meter screen: four level readings plus calibration state.
///
/// No start/stop/microphone controls live here; session lifecycle and audio
/// capture land in issues #12/#13/#16.
class MeterView extends StatelessWidget {
  /// Creates the meter screen showing [controller]'s levels.
  const MeterView({required this.controller, super.key});

  /// Meter state this view listens to.
  final MeterController controller;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('owdio'),
      ),
      child: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final levels = controller.levels;
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _UncalibratedBadge(),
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

class _UncalibratedBadge extends StatelessWidget {
  const _UncalibratedBadge();

  @override
  Widget build(BuildContext context) {
    // Text plus icon: the warning is never color-only.
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(CupertinoIcons.exclamationmark_triangle),
        SizedBox(width: 4),
        Text('UNCALIBRATED'),
      ],
    );
  }
}
