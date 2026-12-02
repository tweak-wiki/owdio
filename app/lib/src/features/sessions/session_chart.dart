import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:owdio/src/core/storage/database.dart';

/// Min/max of [values] per pixel column, oldest first.
///
/// Non-finite values are skipped; empty columns yield (NaN, NaN) and
/// render as gaps.
List<(double, double)> decimateToWidth(List<double> values, int width) {
  if (width <= 0) {
    return [];
  }
  if (values.length <= width) {
    return [for (final v in values) (v, v)];
  }
  final out = <(double, double)>[];
  for (var col = 0; col < width; col++) {
    final start = (col * values.length / width).floor();
    final end = (((col + 1) * values.length) / width).floor();
    var min = double.infinity;
    var max = double.negativeInfinity;
    for (var i = start; i < end; i++) {
      final v = values[i];
      if (!v.isFinite) {
        continue;
      }
      if (v < min) {
        min = v;
      }
      if (v > max) {
        max = v;
      }
    }
    out.add(
      min.isFinite ? (min, max) : (double.nan, double.nan),
    );
  }
  return out;
}

/// Level-over-time chart: decimated to the pixel width, repaint-gated.
///
/// Live sessions pass [SessionChart.tick]: the painted frame refreshes only
/// when the tick value changes, so backgrounded/dimmed phones keep metering
/// without rendering. History passes no tick and paints on every build.
/// The chart never chases the display link, so 1 Hz always-on through
/// 120 Hz ProMotion all behave.
class SessionChart extends StatefulWidget {
  /// Creates a chart over per-second [samples].
  const SessionChart({
    required this.samples,
    this.tick,
    this.height = 180,
    super.key,
  });

  /// Per-second levels, oldest first.
  final List<LevelSample> samples;

  /// Repaint gate for live sessions; null renders statically.
  final ValueListenable<int>? tick;

  /// Chart height in logical pixels.
  final double height;

  @override
  State<SessionChart> createState() => _SessionChartState();
}

class _SessionChartState extends State<SessionChart> {
  _PaintedFrame? _frame;

  @override
  void initState() {
    super.initState();
    widget.tick?.addListener(_onTick);
  }

  @override
  void didUpdateWidget(SessionChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tick != widget.tick) {
      oldWidget.tick?.removeListener(_onTick);
      widget.tick?.addListener(_onTick);
    }
  }

  @override
  void dispose() {
    widget.tick?.removeListener(_onTick);
    super.dispose();
  }

  void _onTick() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final tick = widget.tick;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.floor();
        final stamp = tick?.value;
        var frame = _frame;
        // Static charts repaint on every build; gated charts only when the
        // tick advanced or the width changed (rotation, split view).
        if (frame == null ||
            tick == null ||
            frame.tick != stamp ||
            frame.width != width) {
          frame = _PaintedFrame(
            columns: decimateToWidth(
              [for (final s in widget.samples) s.instantA],
              width,
            ),
            sampleCount: widget.samples.length,
            tick: stamp,
            width: width,
          );
          _frame = frame;
        }
        return Semantics(
          label: frame.label,
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: CustomPaint(
              painter: _ChartPainter(
                columns: frame.columns,
                lineColor: CupertinoColors.activeBlue,
                fillColor: CupertinoColors.activeBlue.withValues(alpha: 0.2),
                labelColor: CupertinoColors.secondaryLabel,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One painted chart frame, cached across parent rebuilds.
class _PaintedFrame {
  /// Decimates [columns] over [sampleCount] samples at ([tick], [width]).
  _PaintedFrame({
    required this.columns,
    required this.sampleCount,
    required this.tick,
    required this.width,
  });

  /// Decimated min/max columns.
  final List<(double, double)> columns;

  /// Samples behind the frame, for the spoken summary.
  final int sampleCount;

  /// Tick value painted, null for static charts.
  final int? tick;

  /// Pixel width painted.
  final int width;

  /// Spoken summary of the painted (possibly frozen) frame.
  String get label {
    var peak = double.negativeInfinity;
    for (final column in columns) {
      if (column.$2.isFinite && column.$2 > peak) {
        peak = column.$2;
      }
    }
    if (sampleCount == 0 || !peak.isFinite) {
      return 'Level chart, no samples yet';
    }
    return 'Level chart, $sampleCount seconds, '
        'peak ${peak.toStringAsFixed(1)} decibels';
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({
    required this.columns,
    required this.lineColor,
    required this.fillColor,
    required this.labelColor,
  });

  final List<(double, double)> columns;
  final Color lineColor;
  final Color fillColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    var min = double.infinity;
    var max = double.negativeInfinity;
    for (final column in columns) {
      if (!column.$1.isFinite) {
        continue;
      }
      if (column.$1 < min) {
        min = column.$1;
      }
      if (column.$2 > max) {
        max = column.$2;
      }
    }
    if (!min.isFinite) {
      _paintEmpty(canvas, size);
      return;
    }
    if (max - min < 20) {
      final mid = (max + min) / 2;
      min = mid - 10;
      max = mid + 10;
    } else {
      min -= 3;
      max += 3;
    }
    final plot = Rect.fromLTWH(44, 8, size.width - 52, size.height - 24);
    double x(int col) =>
        plot.left +
        (columns.length <= 1 ? 0 : col * plot.width / (columns.length - 1));
    double y(double db) => plot.bottom - (db - min) / (max - min) * plot.height;

    for (final gridDb in [max, (max + min) / 2, min]) {
      _paintGridLine(canvas, size, plot, y(gridDb), gridDb);
    }

    // Min/max band plus the mean line; NaN columns break both paths.
    final tops = <Offset>[];
    final bottoms = <Offset>[];
    void flushBand() {
      if (tops.isEmpty) {
        return;
      }
      final band = Path()..moveTo(tops.first.dx, tops.first.dy);
      for (final point in tops.skip(1)) {
        band.lineTo(point.dx, point.dy);
      }
      for (final point in bottoms.reversed) {
        band.lineTo(point.dx, point.dy);
      }
      band.close();
      canvas.drawPath(band, Paint()..color = fillColor);
      tops.clear();
      bottoms.clear();
    }

    final line = Path();
    var lineOpen = false;
    for (var col = 0; col < columns.length; col++) {
      final (lo, hi) = columns[col];
      if (!lo.isFinite) {
        flushBand();
        lineOpen = false;
        continue;
      }
      tops.add(Offset(x(col), y(hi)));
      bottoms.add(Offset(x(col), y(lo)));
      final mean = (lo + hi) / 2;
      if (!lineOpen) {
        line.moveTo(x(col), y(mean));
        lineOpen = true;
      } else {
        line.lineTo(x(col), y(mean));
      }
    }
    flushBand();
    canvas.drawPath(
      line,
      Paint()
        ..color = lineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _paintGridLine(
    Canvas canvas,
    Size size,
    Rect plot,
    double dy,
    double db,
  ) {
    canvas.drawLine(
      Offset(plot.left, dy),
      Offset(plot.right, dy),
      Paint()..color = labelColor.withValues(alpha: 0.4),
    );
    final label = TextPainter(
      text: TextSpan(
        text: db.toStringAsFixed(0),
        style: TextStyle(color: labelColor, fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(0, dy - 7));
  }

  void _paintEmpty(Canvas canvas, Size size) {
    final label = TextPainter(
      text: TextSpan(
        text: 'No samples yet',
        style: TextStyle(color: labelColor, fontSize: 14),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(
      canvas,
      Offset(
        (size.width - label.width) / 2,
        (size.height - label.height) / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(_ChartPainter old) => !listEquals(old.columns, columns);
}
