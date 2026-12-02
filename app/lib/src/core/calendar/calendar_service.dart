import 'package:device_calendar_plus/device_calendar_plus.dart';

/// A device-calendar event linkable as a gig tag. Read-only: owdio never
/// writes to the calendar.
class GigEvent {
  /// Creates an event with the calendar's [id].
  const GigEvent({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
  });

  /// Calendar event id, stored with the session.
  final String id;

  /// Event title, shown as the gig tag.
  final String title;

  /// Event start.
  final DateTime start;

  /// Event end.
  final DateTime end;
}

/// Read-only device-calendar access for gig tagging.
abstract class CalendarService {
  /// Requests calendar access; true when events may be read.
  Future<bool> requestAccess();

  /// Events overlapping [from]..[to], oldest first. Empty when denied.
  Future<List<GigEvent>> upcomingEvents({
    required DateTime from,
    required DateTime to,
  });
}

/// [CalendarService] backed by the device calendar plugin.
class DeviceCalendarService implements CalendarService {
  /// Wraps [plugin].
  DeviceCalendarService([DeviceCalendar? plugin])
    : _plugin = plugin ?? DeviceCalendar.instance;

  final DeviceCalendar _plugin;

  @override
  Future<bool> requestAccess() async {
    final status = await _plugin.requestPermissions();
    return status == CalendarPermissionStatus.granted;
  }

  @override
  Future<List<GigEvent>> upcomingEvents({
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final events = await _plugin.listEvents(from, to);
      return [
        for (final event in events)
          GigEvent(
            id: event.eventId,
            title: event.title,
            start: event.startDate,
            end: event.endDate,
          ),
      ];
    } on DeviceCalendarException catch (_) {
      return [];
    }
  }
}
