import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/storage/database.dart';
import 'package:owdio/src/features/sessions/session_chart.dart';

LevelSample sample(int offset, double level) => LevelSample(
  id: offset,
  sessionId: 1,
  offsetSeconds: offset,
  instantA: level,
  leq: level,
  peakC: level + 3,
  device: 'd',
  ancMode: 'm',
  calibrated: true,
  offsetDb: 0,
);

void main() {
  group('decimateToWidth', () {
    test('narrow series passes through untouched', () {
      expect(decimateToWidth([80, 81], 800), [(80, 80), (81, 81)]);
    });

    test('wide series folds to min/max per column', () {
      final columns = decimateToWidth([80, 90, 70, 60], 2);
      expect(columns, [(80, 90), (60, 70)]);
    });

    test('non-finite values become gaps', () {
      final columns = decimateToWidth(
        [80, double.nan, double.negativeInfinity, 70],
        2,
      );
      expect(columns[0].$1, 80);
      expect(columns[1].$1, 70);
      expect(
        decimateToWidth([double.nan, double.nan], 1).single.$1,
        isNaN,
      );
    });

    test('zero width yields nothing', () {
      expect(decimateToWidth([80], 0), isEmpty);
      expect(decimateToWidth([], 100), isEmpty);
    });
  });

  group('SessionChart', () {
    testWidgets('renders paint plus spoken summary', (tester) async {
      await tester.pumpWidget(
        CupertinoApp(
          home: SessionChart(samples: [sample(0, 80), sample(1, 84)]),
        ),
      );
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(SessionChart),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Level chart, 2 seconds, peak 84.0 decibels',
        ),
        findsOneWidget,
      );
    });

    testWidgets('empty samples render the empty state', (tester) async {
      await tester.pumpWidget(
        const CupertinoApp(home: SessionChart(samples: [])),
      );
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(SessionChart),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Level chart, no samples yet'),
        findsOneWidget,
      );
    });

    testWidgets('gated chart freezes until the tick fires', (tester) async {
      final tick = ValueNotifier(0);
      addTearDown(tick.dispose);
      Widget build(List<LevelSample> samples) => CupertinoApp(
        home: SessionChart(samples: samples, tick: tick),
      );

      await tester.pumpWidget(build([sample(0, 80)]));
      await tester.pump();
      expect(
        find.bySemanticsLabel('Level chart, 1 seconds, peak 80.0 decibels'),
        findsOneWidget,
      );

      // New data without a tick: the frozen frame stays.
      await tester.pumpWidget(build([sample(0, 80), sample(1, 84)]));
      await tester.pump();
      expect(
        find.bySemanticsLabel('Level chart, 1 seconds, peak 80.0 decibels'),
        findsOneWidget,
      );

      tick.value++;
      await tester.pump();
      expect(
        find.bySemanticsLabel('Level chart, 2 seconds, peak 84.0 decibels'),
        findsOneWidget,
      );
    });
  });
}
