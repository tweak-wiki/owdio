# Notifications — manual Patrol flow

Human-executed on a real phone. Permission granting is covered by
the automated flows (`patrol_test/mic_permission_test.dart` grants
the notification prompt too); delivery below needs a real dose.

## 1. Permission prompt

1. Fresh-install the app and start a session, granting the mic.
2. **Expect:** a notification-permission prompt follows; granting it
   shows no error and recording continues.

## 2. Half-dose and full-dose alerts (gig loop)

1. Run a session in genuinely loud sound until dose crosses 50%,
   then 100% (a rehearsal PA at close range; do not use earbuds
   as the meter input while wearing them).
2. **Expect:** a local notification at each crossing; the meter
   shows the over-exposure banner with a calibration link when
   uncalibrated.
3. Tap the full-dose notification.
4. **Expect:** the app opens to the meter with the banner visible.

## 3. Background delivery

1. With a session recording, send the app to the background.
2. Let a dose crossing occur while backgrounded.
3. **Expect:** the notification still fires (delivery is local,
   no network involved).
