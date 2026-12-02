import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/features/sessions/session_detail_view.dart';

import 'fakes.dart';

Future<void> pumpDetail(
  WidgetTester tester, {
  required FakeSessionRepository repo,
  required int sessionId,
  Future<void> Function(String csv, String filename)? shareCsv,
}) async {
  await tester.pumpWidget(
    CupertinoApp(
      home: SessionDetailView(
        repo: repo,
        calendar: FakeCalendarService(),
        sessionId: sessionId,
        shareCsv: shareCsv ?? (csv, name) async {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('detail renders chart, stats, markers, and gig', (
    tester,
  ) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded(gigTitle: 'Friday set');
    await pumpDetail(tester, repo: repo, sessionId: id);

    expect(find.text('Session $id'), findsOneWidget);
    expect(find.text('Overall LAeq'), findsOneWidget);
    expect(find.text('Session peak'), findsOneWidget);
    expect(find.text('Friday set'), findsOneWidget);
    expect(find.text('+1s route: a → b'), findsOneWidget);
    expect(
      find.text('Indicative sound levels. Not IEC 61672 compliant.'),
      findsOneWidget,
    );
  });

  testWidgets('missing session explains itself', (tester) async {
    await pumpDetail(
      tester,
      repo: FakeSessionRepository(),
      sessionId: 999,
    );
    expect(find.text('Session not found.'), findsOneWidget);
  });

  testWidgets('export shares the session CSV', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded(gigTitle: 'Friday set');
    String? csv;
    String? name;
    await pumpDetail(
      tester,
      repo: repo,
      sessionId: id,
      shareCsv: (c, n) async {
        csv = c;
        name = n;
      },
    );

    await tester.ensureVisible(find.text('Export CSV'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export CSV'));
    await tester.pumpAndSettle();

    expect(name, 'owdio-session-$id-2026-11-30.csv');
    expect(csv, contains('# Indicative sound levels'));
    expect(csv, contains('# gig: Friday set'));
  });

  testWidgets('delete asks, then removes and pops', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded();
    await tester.pumpWidget(
      CupertinoApp(
        home: CupertinoPageScaffold(
          child: Builder(
            builder: (context) => CupertinoButton(
              onPressed: () => Navigator.of(context).push(
                CupertinoPageRoute<bool>(
                  builder: (_) => SessionDetailView(
                    repo: repo,
                    calendar: FakeCalendarService(),
                    sessionId: id,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    // Cancel first: the session survives.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await repo.sessionBundle(id), isNotNull);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(await repo.sessionBundle(id), isNull);
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('link gig opens the linker', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded();
    await pumpDetail(tester, repo: repo, sessionId: id);

    await tester.ensureVisible(find.text('Link gig'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Link gig'));
    await tester.pumpAndSettle();

    expect(find.text('Calendar events'), findsOneWidget);
  });
}
