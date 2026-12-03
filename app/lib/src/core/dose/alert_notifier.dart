import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Local exposure-alert delivery. Thin seam over the notifications plugin.
abstract class AlertNotifier {
  /// Requests notification permission; true when alerts may show.
  Future<bool> ensurePermission();

  /// Shows one alert. [payload] comes back through the tap callback.
  Future<void> notify({
    required int id,
    required String title,
    required String body,
    String? payload,
  });
}

/// [AlertNotifier] backed by local notifications.
class LocalAlertNotifier implements AlertNotifier {
  /// Wraps [plugin]; notification taps report their [onTap] payload.
  LocalAlertNotifier({
    FlutterLocalNotificationsPlugin? plugin,
    void Function(String? payload)? onTap,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _onTap = onTap;

  final FlutterLocalNotificationsPlugin _plugin;
  final void Function(String? payload)? _onTap;
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) {
      return;
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) =>
          _onTap?.call(response.payload),
    );
    _ready = true;
  }

  @override
  Future<bool> ensurePermission() async {
    await _init();
    final iGranted = await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    final aGranted = await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    return (iGranted ?? false) || (aGranted ?? false);
  }

  @override
  Future<void> notify({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await _init();
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      payload: payload,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'owdio_alerts',
          'Exposure alerts',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
    );
  }
}
