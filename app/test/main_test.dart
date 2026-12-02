import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owdio/main.dart' as app;
import 'package:owdio/src/core/audio/audio_session_config.dart';
import 'package:owdio/src/core/storage/database.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/core/audio/audio_route_monitor_test.dart' show MockAudioSession;

MockAudioSession stubbedSession() {
  final session = MockAudioSession();
  when(() => session.configure()).thenAnswer((_) async {});
  when(() => session.reassert()).thenAnswer((_) async {});
  when(
    () => session.routeChanges(),
  ).thenAnswer((_) => const Stream<RouteInfo>.empty());
  return session;
}

AppDatabase memoryDatabase() {
  final db = AppDatabase.forTesting(
    DatabaseConnection(NativeDatabase.memory()),
  );
  addTearDown(db.close);
  return db;
}

void main() {
  testWidgets('main launches the meter screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    unawaited(
      app.main(audioSession: stubbedSession(), database: memoryDatabase()),
    );
    await tester.pumpAndSettle();

    expect(find.text('owdio'), findsOneWidget);
    expect(find.text('UNCALIBRATED'), findsOneWidget);
    expect(
      find.text('Indicative sound levels. Not IEC 61672 compliant.'),
      findsOneWidget,
    );
    // Fresh pipeline: silence renders as em dashes until frames arrive.
    expect(find.text('—'), findsNWidgets(4));
  });

  testWidgets('persisted offset applies to the meter at launch', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'calibration.records.v1': jsonEncode({
        jsonEncode(const {'model': '', 'mode': 'unknown'}): {
          'offsetDb': 10.0,
          'method': 'manual',
          'calibratedAt': DateTime.now().toUtc().toIso8601String(),
        },
      }),
      'calibration.active.v1': jsonEncode(const {
        'model': '',
        'mode': 'unknown',
      }),
    });
    unawaited(
      app.main(audioSession: stubbedSession(), database: memoryDatabase()),
    );
    await tester.pumpAndSettle();

    expect(find.text('CALIBRATED'), findsOneWidget);
  });

  testWidgets('launch tolerates a missing audio channel', (tester) async {
    SharedPreferences.setMockInitialValues({});
    // Real session whose channel throws like an Android device with no
    // audio_session handler: launch continues without audio routing.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('wiki.tweak.owdio/audio_session'),
          (_) async => throw MissingPluginException('no audio_session'),
        );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('wiki.tweak.owdio/audio_session'),
            null,
          ),
    );
    unawaited(app.main(database: memoryDatabase()));
    await tester.pumpAndSettle();

    expect(find.text('owdio'), findsOneWidget);
  });

  testWidgets('launch starts the route monitor', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final session = stubbedSession();
    unawaited(app.main(audioSession: session, database: memoryDatabase()));
    await tester.pumpAndSettle();

    verify(() => session.configure()).called(1);
  });
}
