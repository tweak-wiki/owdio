import 'package:flutter/cupertino.dart';
import 'package:owdio/src/core/calendar/calendar_service.dart';
import 'package:owdio/src/core/storage/session_repository.dart';

/// Tags a session with a calendar event or a hand-entered title.
class LinkGigView extends StatefulWidget {
  /// Creates the gig linker for [sessionId].
  const LinkGigView({
    required this.repo,
    required this.calendar,
    required this.sessionId,
    super.key,
  });

  /// Session persistence.
  final SessionRepository repo;

  /// Event source.
  final CalendarService calendar;

  /// Session to tag.
  final int sessionId;

  @override
  State<LinkGigView> createState() => _LinkGigViewState();
}

class _LinkGigViewState extends State<LinkGigView> {
  late final TextEditingController _title;
  late Future<List<GigEvent>> _events;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController();
    _events = _load();
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<List<GigEvent>> _load() async {
    final granted = await widget.calendar.requestAccess();
    if (!granted) {
      return [];
    }
    final now = DateTime.now();
    return widget.calendar.upcomingEvents(
      from: now.subtract(const Duration(days: 7)),
      to: now.add(const Duration(days: 30)),
    );
  }

  Future<void> _linkEvent(GigEvent event) async {
    await widget.repo.setGig(
      widget.sessionId,
      title: event.title,
      calendarEventId: event.id,
    );
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _linkTitle() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      return;
    }
    await widget.repo.setGig(widget.sessionId, title: title);
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _clear() async {
    await widget.repo.setGig(widget.sessionId);
    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Link gig'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CupertinoTextField(
              controller: _title,
              placeholder: 'Gig title, e.g. Friday headliner set',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            CupertinoButton.filled(
              onPressed: _title.text.trim().isEmpty ? null : _linkTitle,
              child: const Text('Save title'),
            ),
            const SizedBox(height: 8),
            CupertinoButton(onPressed: _clear, child: const Text('Clear tag')),
            const SizedBox(height: 16),
            const Text('Calendar events'),
            FutureBuilder<List<GigEvent>>(
              future: _events,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const CupertinoActivityIndicator();
                }
                final events = snapshot.data!;
                if (events.isEmpty) {
                  return const Text(
                    'No events found. Grant calendar access or use a '
                    'hand-entered title.',
                  );
                }
                return Column(
                  children: [
                    for (final event in events)
                      _EventRow(
                        event: event,
                        onTap: () => _linkEvent(event),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.event, required this.onTap});

  final GigEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Semantics(
        button: true,
        label: '${event.title}, ${_date(event.start)}',
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(event.title),
                    Text(_date(event.start)),
                  ],
                ),
              ),
              const Icon(CupertinoIcons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  static String _date(DateTime when) =>
      when.toLocal().toIso8601String().split('T').first;
}
