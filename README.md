# owdio

Indicative SPL logger for crews who already wear AirPods. Live levels, session history, exposure alerts, and optional team overview — from the Bluetooth headset mic.

**Not a certified meter.** Not IEC 61672 compliant. Do not use for legal noise-at-work assessment. AirPods Pro 3 are EN 352 hearing protection; this app only reads their mics and cannot verify your protection.

## Prerequisites

- Flutter SDK 3.41.2 (stable) — [install](https://flutter.dev/docs/get-started/install)
- iOS: Xcode 16+ / Android: Android Studio + API 31+ SDK
- Nothing else.

## Dev setup

From the repo root:

```sh
cd app && flutter pub get && flutter analyze && flutter test
```

## Deploy

Console deploys on CachyOS + Cloudflare Tunnel — see `openspec/changes/flutter-spl-meter/` (proposal, specs, design, tasks).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## Funding

[GitHub Sponsors](https://github.com/sponsors/tweak-wiki). Open Collective pending (collective not yet created).
