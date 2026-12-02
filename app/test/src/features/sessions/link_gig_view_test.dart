import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/calendar/calendar_service.dart';
import 'package:owdio/src/features/sessions/link_gig_view.dart';

import 'fakes.dart';

Future<void> pumpLink(
  WidgetTester tester, {
  required FakeSessionRepository repo,
  required FakeCalendarService calendar,
  required int sessionId,
}) async {
  await tester.pumpWidget(
    CupertinoApp(
      home: LinkGigView(
        repo: repo,
        calendar: calendar,
        sessionId: sessionId,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  GigEvent event() => GigEvent(
    id: 'evt-1',
    title: 'Friday headliner',
    start: DateTime.utc(2026, 12, 4, 20),
    end: DateTime.utc(2026, 12, 4, 23),
  );

  testWidgets('calendar event links and pops', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded();
    final calendar = FakeCalendarService()..events = [event()];
    await pumpLink(tester, repo: repo, calendar: calendar, sessionId: id);

    expect(calendar.requested, isTrue);
    await tester.tap(find.text('Friday headliner'));
    await tester.pumpAndSettle();

    final session = (await repo.sessionBundle(id))!.session;
    expect(session.gigTitle, 'Friday headliner');
    expect(session.calendarEventId, 'evt-1');
  });

  testWidgets('denied access falls back to manual titles', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded();
    final calendar = FakeCalendarService()..access = false;
    await pumpLink(tester, repo: repo, calendar: calendar, sessionId: id);

    expect(find.textContaining('No events found'), findsOneWidget);

    final save = find.text('Save title');
    await tester.ensureVisible(save);
    CupertinoButton button() => tester.widget<CupertinoButton>(
      find.ancestor(
        of: save,
        matching: find.byType(CupertinoButton),
      ),
    );
    expect(button().enabled, isFalse);

    await tester.enterText(find.byType(CupertinoTextField), 'Garage gig');
    await tester.pump();
    expect(button().enabled, isTrue);
    await tester.tap(save);
    await tester.pumpAndSettle();

    final session = (await repo.sessionBundle(id))!.session;
    expect(session.gigTitle, 'Garage gig');
    expect(session.calendarEventId, isNull);
  });

  testWidgets('clear removes the tag', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded(gigTitle: 'Friday set');
    await pumpLink(
      tester,
      repo: repo,
      calendar: FakeCalendarService(),
      sessionId: id,
    );

    await tester.tap(find.text('Clear tag'));
    await tester.pumpAndSettle();

    expect((await repo.sessionBundle(id))!.session.gigTitle, isNull);
  });

  testWidgets('blank title does not save', (tester) async {
    final repo = FakeSessionRepository();
    final id = repo.seedEnded();
    await pumpLink(
      tester,
      repo: repo,
      calendar: FakeCalendarService(),
      sessionId: id,
    );

    // Disabled button: tapping does nothing, the view stays.
    final save = find.text('Save title');
    await tester.ensureVisible(save);
    await tester.tap(save, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Link gig'), findsOneWidget);
    expect((await repo.sessionBundle(id))!.session.gigTitle, isNull);
  });
}
