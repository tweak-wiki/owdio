# Patrol: native crossings + manual hardware flows

Automated flows live in `../patrol_test/` and run on real devices:

```sh
dart pub global activate patrol_cli   # once per machine
patrol test --target patrol_test/mic_permission_test.dart
patrol test --target patrol_test/background_resume_test.dart
```

Android ships scaffolded. iOS needs the one-time Xcode target from
`ios_setup.md`.

Manual flows (need hands on hardware, cannot be automated):

- `ios_audio_route.md` — AirPods connect/disconnect/fallback
- `android_audio_route.md` — headset SCO connect/disconnect/fallback
- `notifications.md` — dose-alert delivery at a real gig

The release issue template (`.github/ISSUE_TEMPLATE/release.md`)
gates shipping on all of the above.
