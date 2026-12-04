---
name: Release
about: Ship gate — every box checked or no release
title: "[release] owdio x.y.z"
labels: release
---

# Release owdio x.y.z

**A release SHALL NOT ship with an unchecked item.** Check a box only
after running that item on the named hardware.

## Automated gates

- [ ] `make local-ci` green on the release commit (100% coverage gate)
- [ ] Patrol `mic_permission_test` green on iPhone (iOS 17+)
- [ ] Patrol `mic_permission_test` green on Android (API 31+)
- [ ] Patrol `background_resume_test` green on iPhone
- [ ] Patrol `background_resume_test` green on Android

## Manual hardware flows (`app/patrol/`)

- [ ] `ios_audio_route.md` on iPhone + AirPods (connect/disconnect/fallback)
- [ ] `android_audio_route.md` on Android + BT headset (SCO connect/disconnect/fallback)
- [ ] `notifications.md` half/full-dose delivery + tap-through
- [ ] Acoustic-calibrator tone detected at the expected offset (#15)
- [ ] Background metering on an OEM-skinned Android (Samsung/Xiaomi)

## Distribution

- [ ] Battery profile attached for both platforms, no background network or audio-encoding work (#19)
- [ ] Full gig loop: calibrate → session → alert → export → sync → console view (#25)
- [ ] TestFlight internal installs and meters (#23)
- [ ] Play internal installs and meters (#23)

## Sign-off

- [ ] Operator: <!-- name --> — date: <!-- YYYY-MM-DD -->
