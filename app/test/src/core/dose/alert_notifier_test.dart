import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owdio/src/core/dose/alert_notifier.dart';

class MockPlugin extends Mock implements FlutterLocalNotificationsPlugin {}

class MockIOS extends Mock implements IOSFlutterLocalNotificationsPlugin {}

class MockAndroid extends Mock
    implements AndroidFlutterLocalNotificationsPlugin {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const InitializationSettings(android: null, iOS: null),
    );
    registerFallbackValue(const NotificationDetails());
    registerFallbackValue(
      (NotificationResponse _) {},
    );
  });

  late MockPlugin plugin;

  setUp(() {
    plugin = MockPlugin();
    when(
      () => plugin.initialize(
        settings: any(named: 'settings'),
        onDidReceiveNotificationResponse: any(
          named: 'onDidReceiveNotificationResponse',
        ),
      ),
    ).thenAnswer((_) async => true);
    when(
      () => plugin.show(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        notificationDetails: any(named: 'notificationDetails'),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});
  });

  test('notify initializes once and shows id, title, body, payload', () async {
    final notifier = LocalAlertNotifier(plugin: plugin);
    await notifier.notify(id: 7, title: 't', body: 'b', payload: 'p');
    await notifier.notify(id: 8, title: 't2', body: 'b2');

    verify(
      () => plugin.initialize(
        settings: any(named: 'settings'),
        onDidReceiveNotificationResponse: any(
          named: 'onDidReceiveNotificationResponse',
        ),
      ),
    ).called(1);
    final shown = verify(
      () => plugin.show(
        id: captureAny(named: 'id'),
        title: captureAny(named: 'title'),
        body: captureAny(named: 'body'),
        notificationDetails: any(named: 'notificationDetails'),
        payload: captureAny(named: 'payload'),
      ),
    ).captured;
    expect(shown, [7, 't', 'b', 'p', 8, 't2', 'b2', null]);
  });

  test('notify uses the exposure-alerts channel', () async {
    final notifier = LocalAlertNotifier(plugin: plugin);
    await notifier.notify(id: 1, title: 't', body: 'b');

    final details =
        verify(
              () => plugin.show(
                id: any(named: 'id'),
                title: any(named: 'title'),
                body: any(named: 'body'),
                notificationDetails: captureAny(named: 'notificationDetails'),
                payload: any(named: 'payload'),
              ),
            ).captured.single
            as NotificationDetails;
    expect(details.android!.channelId, 'owdio_alerts');
    expect(details.iOS!.presentAlert, isTrue);
  });

  test('tap forwards the payload to onTap', () async {
    String? tapped;
    final notifier = LocalAlertNotifier(
      plugin: plugin,
      onTap: (payload) => tapped = payload,
    );
    await notifier.notify(id: 1, title: 't', body: 'b');

    final callback =
        verify(
              () => plugin.initialize(
                settings: any(named: 'settings'),
                onDidReceiveNotificationResponse: captureAny(
                  named: 'onDidReceiveNotificationResponse',
                ),
              ),
            ).captured.single
            as void Function(NotificationResponse);
    callback(
      const NotificationResponse(
        notificationResponseType: NotificationResponseType.selectedNotification,
        payload: 'dose-100',
      ),
    );
    expect(tapped, 'dose-100');
  });

  test('ensurePermission grants when either platform grants', () async {
    Future<bool> grantedBy({required bool ios, required bool android}) async {
      final stubbed = MockPlugin();
      when(
        () => stubbed.initialize(
          settings: any(named: 'settings'),
          onDidReceiveNotificationResponse: any(
            named: 'onDidReceiveNotificationResponse',
          ),
        ),
      ).thenAnswer((_) async => true);
      final iosImpl = MockIOS();
      final androidImpl = MockAndroid();
      when(
        () => stubbed
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >(),
      ).thenReturn(iosImpl);
      when(
        () => stubbed
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >(),
      ).thenReturn(androidImpl);
      when(
        () => iosImpl.requestPermissions(alert: true, badge: true, sound: true),
      ).thenAnswer((_) async => ios);
      when(
        () => androidImpl.requestNotificationsPermission(),
      ).thenAnswer((_) async => android);
      return LocalAlertNotifier(plugin: stubbed).ensurePermission();
    }

    expect(await grantedBy(ios: true, android: false), isTrue);
    expect(await grantedBy(ios: false, android: true), isTrue);
    expect(await grantedBy(ios: false, android: false), isFalse);
  });

  test('ensurePermission denies when nothing grants', () async {
    // Unstubbed platform implementations resolve to null.
    expect(
      await LocalAlertNotifier(plugin: plugin).ensurePermission(),
      isFalse,
    );
  });
}
