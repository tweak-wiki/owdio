import 'package:flutter/cupertino.dart';
import 'package:owdio/src/core/calibration/calibration.dart';
import 'package:owdio/src/features/calibration/calibration_controller.dart';
import 'package:owdio/src/features/meter/meter_controller.dart';
import 'package:owdio/src/features/meter/meter_view.dart';

/// Calibration screen: envelope picker plus manual and guided flows.
///
/// Live samples for guided measurements come from [meter]: while a
/// measurement runs, every meter notification feeds one sample.
class CalibrationView extends StatefulWidget {
  /// Creates the calibration screen for [controller], measuring [meter].
  const CalibrationView({
    required this.controller,
    required this.meter,
    super.key,
  });

  /// Calibration state under test.
  final CalibrationController controller;

  /// Live meter feeding guided-flow measurements.
  final MeterController meter;

  @override
  State<CalibrationView> createState() => _CalibrationViewState();
}

class _CalibrationViewState extends State<CalibrationView> {
  late final TextEditingController _model;
  late AncMode _mode;
  CalibrationMethod _method = CalibrationMethod.manual;
  late double _manualOffset;
  double _calibratorLevel = 94;
  late final TextEditingController _reference;

  @override
  void initState() {
    super.initState();
    final active = widget.controller.state.active;
    _model = TextEditingController(text: active.model);
    _mode = active.mode;
    _manualOffset = widget.controller.state.activeRecord?.offsetDb ?? 0;
    _reference = TextEditingController();
    widget.meter.addListener(_onMeter);
  }

  @override
  void dispose() {
    widget.meter.removeListener(_onMeter);
    _model.dispose();
    _reference.dispose();
    super.dispose();
  }

  void _onMeter() {
    if (widget.controller.isMeasuring) {
      widget.controller.addSample(widget.meter.levels.instantA);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Calibration'),
      ),
      child: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([widget.controller, widget.meter]),
          builder: (context, _) {
            final state = widget.controller.state;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _StatusBadge(state: state),
                const SizedBox(height: 16),
                const _SectionTitle('Headset envelope'),
                CupertinoTextField(
                  controller: _model,
                  placeholder: 'Device model, e.g. AirPods Pro 3',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                for (final mode in AncMode.values)
                  _ModeRow(
                    mode: mode,
                    selected: _mode == mode,
                    onTap: () => setState(() => _mode = mode),
                  ),
                const SizedBox(height: 8),
                CupertinoButton.filled(
                  onPressed: () => widget.controller.selectEnvelope(
                    CalibrationKey(model: _model.text.trim(), mode: _mode),
                  ),
                  child: const Text('Use envelope'),
                ),
                const SizedBox(height: 16),
                const _SectionTitle('Method'),
                CupertinoSlidingSegmentedControl<CalibrationMethod>(
                  groupValue: _method,
                  onValueChanged: (method) => setState(() => _method = method!),
                  children: const {
                    CalibrationMethod.manual: Text('Manual'),
                    CalibrationMethod.acousticCalibrator: Text('Calibrator'),
                    CalibrationMethod.referenceMeter: Text('Reference'),
                  },
                ),
                const SizedBox(height: 16),
                switch (_method) {
                  CalibrationMethod.manual => _ManualPanel(
                    offsetDb: _manualOffset,
                    onChanged: (value) => setState(() => _manualOffset = value),
                    onSave: () => widget.controller.saveManual(_manualOffset),
                  ),
                  CalibrationMethod.acousticCalibrator => _GuidedPanel(
                    controller: widget.controller,
                    meter: widget.meter,
                    method: CalibrationMethod.acousticCalibrator,
                    instructions:
                        'Couple the 1 kHz acoustic calibrator to the bud, '
                        'then start the measurement.',
                    referenceDb: _calibratorLevel,
                    referencePicker: CupertinoSlidingSegmentedControl<double>(
                      groupValue: _calibratorLevel,
                      onValueChanged: (level) =>
                          setState(() => _calibratorLevel = level!),
                      children: {
                        94: const Text('94 dB'),
                        114: const Text('114 dB'),
                      },
                    ),
                  ),
                  CalibrationMethod.referenceMeter => _GuidedPanel(
                    controller: widget.controller,
                    meter: widget.meter,
                    method: CalibrationMethod.referenceMeter,
                    instructions:
                        'Place a reference meter beside the headset in '
                        'stable noise (≥30 s), enter its reading, then '
                        'start the measurement.',
                    referenceDb: double.tryParse(_reference.text),
                    referencePicker: CupertinoTextField(
                      controller: _reference,
                      placeholder: 'Reference reading in dB',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                },
                const SizedBox(height: 24),
                const Text(
                  'Indicative sound levels. Not IEC 61672 compliant.',
                  textAlign: TextAlign.center,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Calibration status badge: text plus icon, never color-only.
class _StatusBadge extends StatelessWidget {
  /// Creates the badge for [state].
  const _StatusBadge({required this.state});

  /// Calibration state to summarize.
  final CalibrationState state;

  @override
  Widget build(BuildContext context) {
    final record = state.activeRecord;
    final IconData icon;
    final String text;
    final String semantics;
    if (record == null) {
      icon = CupertinoIcons.exclamationmark_triangle;
      text = 'UNCALIBRATED';
      semantics = 'Uncalibrated';
    } else if (record.isExpired(DateTime.now())) {
      icon = CupertinoIcons.clock;
      text =
          'RECALIBRATE · ${record.method.label} ${_date(record)} '
          'is over 12 months old';
      semantics = 'Calibration expired, recalibration due';
    } else {
      icon = CupertinoIcons.checkmark_seal;
      text =
          'CALIBRATED ${formatSignedDb(record.offsetDb)} · '
          '${record.method.label} ${_date(record)}';
      semantics = 'Calibrated';
    }
    return Semantics(
      label: 'Calibration status: $semantics. ${state.active.label}',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon),
          const SizedBox(width: 4),
          Flexible(child: Text(text, textAlign: TextAlign.center)),
        ],
      ),
    );
  }

  static String _date(CalibrationRecord record) =>
      record.calibratedAt.toIso8601String().split('T').first;
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: CupertinoTheme.of(
          context,
        ).textTheme.navTitleTextStyle.copyWith(fontSize: 17),
      ),
    );
  }
}

class _ModeRow extends StatelessWidget {
  const _ModeRow({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final AncMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Semantics(
        button: true,
        selected: selected,
        label: 'ANC mode ${mode.label}',
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(child: Text(mode.label)),
              if (selected) const Icon(CupertinoIcons.checkmark),
            ],
          ),
        ),
      ),
    );
  }
}

class _ManualPanel extends StatelessWidget {
  const _ManualPanel({
    required this.offsetDb,
    required this.onChanged,
    required this.onSave,
  });

  final double offsetDb;
  final ValueChanged<double> onChanged;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: 'Manual offset in decibels',
          value: formatSignedDb(offsetDb),
          slider: true,
          child: CupertinoSlider(
            min: -maxCalibrationOffsetDb,
            max: maxCalibrationOffsetDb,
            divisions: 80,
            value: offsetDb,
            onChanged: onChanged,
          ),
        ),
        Text(
          'Offset ${formatSignedDb(offsetDb)}',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        CupertinoButton.filled(onPressed: onSave, child: const Text('Save')),
      ],
    );
  }
}

class _GuidedPanel extends StatelessWidget {
  const _GuidedPanel({
    required this.controller,
    required this.meter,
    required this.method,
    required this.instructions,
    required this.referenceDb,
    required this.referencePicker,
  });

  final CalibrationController controller;
  final MeterController meter;
  final CalibrationMethod method;
  final String instructions;
  final double? referenceDb;
  final Widget referencePicker;

  @override
  Widget build(BuildContext context) {
    final measuring = controller.isMeasuring;
    final complete = controller.measurementComplete && !measuring;
    final measured = complete ? controller.measuredLevel : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        referencePicker,
        const SizedBox(height: 8),
        Text(instructions),
        const SizedBox(height: 8),
        Text(
          'Live level ${formatDb(meter.levels.instantA)}',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        if (measuring)
          Text(
            'Measuring ${controller.sampleCount} / $measurementSamples…',
            textAlign: TextAlign.center,
          )
        else if (complete && measured != null)
          Text(
            'Stable at ${formatDb(measured)} — ready to save',
            textAlign: TextAlign.center,
          )
        else if (complete)
          const Text(
            'Unstable — check the setup and measure again',
            textAlign: TextAlign.center,
          ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            CupertinoButton(
              onPressed: measuring ? null : controller.beginMeasurement,
              child: Text(complete ? 'Measure again' : 'Start measurement'),
            ),
            if (complete && measured != null)
              CupertinoButton.filled(
                onPressed: referenceDb == null
                    ? null
                    : () => controller.saveMeasurement(
                        referenceDb: referenceDb!,
                        method: method,
                      ),
                child: const Text('Save offset'),
              ),
            if (measuring)
              CupertinoButton(
                onPressed: controller.cancelMeasurement,
                child: const Text('Cancel'),
              ),
          ],
        ),
      ],
    );
  }
}

/// Formats a signed offset, e.g. `+2.5 dB` or `-0.0 dB`.
String formatSignedDb(double value) =>
    '${value >= 0 ? '+' : '−'}${value.abs().toStringAsFixed(1)} dB';
