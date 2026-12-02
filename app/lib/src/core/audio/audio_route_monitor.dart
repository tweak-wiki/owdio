import 'dart:async';

import 'package:flutter/services.dart';
import 'package:owdio/src/core/audio/audio_session.dart';
import 'package:owdio/src/core/audio/audio_session_config.dart';

/// Subscribes native route events to the re-assert/fallback policy.
///
/// Started per recorded session: configures the audio session, then feeds
/// every [RouteInfo] through [RoutePolicy] — re-asserting the session when
/// the input moves and noting the fallback when the headset mic drops.
/// Stopping deactivates the session so background audio ends with it.
/// Platforms without the audio channel (Android) idle silently.
class AudioRouteMonitor {
  /// Creates a monitor driving [session].
  AudioRouteMonitor({AudioSession session = const AudioSession()})
    : _session = session;

  final AudioSession _session;
  StreamSubscription<RouteInfo>? _subscription;
  RouteInfo? _current;

  /// Action taken for the latest route event, or null before the first.
  RouteAction? lastAction;

  /// Latest observed route, or null before the first event.
  RouteInfo? get currentRoute => _current;

  /// Whether route events are currently subscribed.
  bool get isMonitoring => _subscription != null;

  /// Configures the session and subscribes to route events.
  Future<void> start() async {
    try {
      await _session.configure();
    } on MissingPluginException {
      return;
    }
    _subscription ??= _session.routeChanges().listen(_onRoute);
  }

  /// Cancels the route subscription and deactivates the session.
  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
    try {
      await _session.deactivate();
    } on MissingPluginException {
      // Nothing to deactivate without the channel.
    }
  }

  Future<void> _onRoute(RouteInfo route) async {
    final action = RoutePolicy.actionFor(_current, route);
    _current = route;
    lastAction = action;
    if (action == RouteAction.reassert) {
      await _session.reassert();
    }
  }
}
