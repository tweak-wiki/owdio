# Design

## Context

Greenfield Flutter app in `owdio/`, iOS + Android day one, repo to live under the `tweak-wiki` GitHub org (CI/deploy runners). See proposal.md for why. Key constraints: HFP mic is mono/telephone-bandwidth while input is active; iOS cannot cold-launch on Bluetooth connect; AirPods Pro 3 ANC modes attenuate the measured field (SNR 14–29 by mode); nothing we ship is IEC 61672 compliant. App identity: display name `owdio`, application ID `wiki.tweak.owdio`, console hostname `owdio.tweak.wiki`.

## Goals / Non-Goals

**Goals:** indicative SPL trends + dose awareness for crew; on-device privacy; battery-safe background metering; FOSS core with paid team tier; self-hostable console. Platform floor: iOS 17+, Android 12+ (API 31). Lead alerting: dashboard + end-of-day summary, no live push.

**Non-Goals:** certified/legal dosimetry; audio recording or playback of any kind; cloud audio processing; pre-API-31 Android (no SCO fallback); live push alerts to leads (summary only).

## Decisions

- **Audio:** `record` (PCM stream) + `audio_session` (iOS `playAndRecord` + `allowBluetooth`/`allowBluetoothA2dp`/`defaultToSpeaker`, mode `voiceChat`; Android `inCommunication` + `setCommunicationDevice`, API 31+). Route listener re-asserts config; teardown clears communication device. Mic permission + `NSMicrophoneUsageDescription`, `AUDIO_SESSION_MICROPHONE=1`, Android `RECORD_AUDIO` + `MODIFY_AUDIO_SETTINGS` + runtime `BLUETOOTH_CONNECT`.
- **DSP:** long-lived worker isolate owns the pipeline (UI thread never touches PCM); 100 ms mono frames at device rate (8/16 kHz HFP — resample only if a rate outside this appears), reused `Float32List` buffers, zero per-frame allocation after warmup; A-weighting as fixed biquad cascade + RMS/peak in Dart (this workload is ~1.6k samples/frame — trivially within budget, so no native code yet); 1 Hz persist, discard PCM immediately. Native fallback (Swift `Accelerate/vDSP`, Kotlin + NEON intrinsics via FFI plugin) ONLY if profiling shows frame budget exceeded — never speculative. Charts render decimated series (≤ screen width points); drift writes batched per second; meter UI updates throttled to 10 Hz via single isolate→UI port message. Metering set: LAeq (rolling + session), LAFp 125 ms, LAFmax/peak-hold, LCpeak 140 dB(C) alert, NIOSH 85/3 + HSE 80/85.
- **Calibration:** envelope key = (model, ANC mode). Manual offset −20…+150 dB clamp (the offset maps digital full-scale onto SPL). Guided flows: (a) 94/114 dB 1 kHz acoustic calibrator coupled to the bud — gold standard; (b) reference-meter side-by-side, same position, ≥30 s stable noise, mean-difference offset. Auto-calibration without external reference is NOT offered (no published AirPods mic sensitivity/FR to anchor to); "auto" = the app detects a stable 1 kHz tone and computes the offset itself. 12-month re-cal reminder.
- **State/UI:** Cupertino (`cupertino_ui` package per current Flutter docs — decoupled from SDK) throughout, accessible by default (semantic labels with units, 4.5:1 contrast, Dynamic Type, VoiceOver/TalkBack + switch control, never color-only state); Riverpod for state; `drift` for local sessions; `flutter_local_notifications` for exposure alerts; `device_calendar_plus` read-only + `table_calendar` for gig linking. Identity: no login; optional `google_sign_in` (no Firebase dependency — server validates ID tokens against Google) for cross-device history and org join.
- **Privacy:** no audio file I/O anywhere (lint-gated: ban `*.m4a/*.wav` writes); sync payloads are levels/dose/events only, with an in-app "what syncs" screen. Local-first: self-hosted sync is the default; Firebase is used ONLY for enterprise/teams accounts that opt in, never analytics on audio paths. GDPR: minimization, per-member export/erasure with 30-day server cascade, 13-month rolling retention, consent at join/link.
- **Backend/console:** Dart Frog API + Flutter web console, Postgres always (no SQLite tier), container image, CachyOS host + `cloudflared` tunnel, env-var config. No inbound firewall ports. Backups: encrypted `pg_dump` on a timer, retention-aligned with the 13-month window (GDPR: erasure requests purge rows; backups age out). Team billing through Stripe Checkout (price IDs from env, portal for invoices), no card data in-app, local-first grace on lapse.
- **FOSS + money:** client GPL-3.0-or-later (keeps forks open, paid-hosting model compatible); team backend + console under the same repo, team features gated by Stripe subscription status. Identity is multi-org: per-session org association chosen at upload time. Donations: GitHub Sponsors (Open Collective deferred — no account, not needed for app completion). No AI-attribution lines in commits, code, or docs — house rule, enforced in review.
- **Testing:** `flutter test` (unit: mocktail + fake_async; widget: golden_toolkit for Cupertino screens) + `integration_test` for in-app flows + Patrol for native crossings (mic/BT permission, route change, notifications). Synthetic PCM fixtures (sine/noise at known dBFS) shared across DSP tests. `very_good_coverage` 100% gate in `local-ci` (agents run it; CI does not). Patrol flows are authored by agents and executed by the operator on MacBook/Android. Device checklist lives in the release issue template — HFP route, calibrator tone, 1-hour screen-off per OS, store installs.
- **Workflow (modelled on irc-serve):** SAFO board file (`owdio.board.yaml`) as sole board definition + daily systemd reconcile on `cachyos-x8664` (second board alongside irc-serve's, same `~/safo` install); `mise.toml` pinning Flutter/Dart SDKs (mirrors irc-serve's cmake pin) with `local-ci.sh` + `make local-ci` resolving tools through mise shims; `hk.pkl` hooks via mise (`hk install`) — format on commit, analyze + attribution on push, `--no-verify` forbidden; one worktree per session (`../owdio-<session-id>`) with mandatory cleanup after merge, review checkout stays clean; human-only device testing (agents and CI never launch Simulator/emulators/devices or device-backed runs); CI runs ONLY on tweak-wiki self-hosted runners, scope = `dart format` check + failure-to-issue bug reporting, no build/test/release jobs yet — `make local-ci` (analyze, tests, coverage) is the strict superset run by agents locally; gates: attribution check (ported `check-attribution.sh`, same pattern set, Copilot exempt), analyzer, tests; branches `feat/`, `fix/`, `docs/`, `ci/` (`phase/N-*` for phase work), protected `main`, merge-train script; `.github/WORK.md` tracker (issue → branch → PR → test), `LOCAL_CI.md` job map, `CONTRIBUTING.md`. Required CI check for now = format gate. Coverage gate included in local-ci; skipped flutter tests must carry a linked issue or fail the gate.
- **Swarm execution:** separate agent sessions with own subagents; issues are the work packets (self-contained per spec); claim via assign + session-id comment, 24 h stale release; coordination in issue comments; branches `feat/#n-slug`, author-owned rebases, squash-merge with `Closes #n`. Epics (one per task group 1–6 plus a hardening epic): epic issues with child checklists, Projects board views (by epic / status / review queue) defined in `owdio.board.yaml`. Phase gate: build epics all green + integration check → ponytail sweeps filed as hardening-epic issues → same loop until feature-complete.

## Structure

```
owdio/
├── app/                  # Flutter client (iOS + Android)
│   ├── lib/src/
│   │   ├── core/         # audio, dsp, storage, permissions — no UI, no feature imports
│   │   └── features/     # meter, sessions, calibration, alerts, teams, settings —
│   │                     # one folder each (view + controller + widgets)
│   ├── test/             # mirrors lib/src; shared synthetic-PCM fixtures
│   ├── integration_test/ # in-app flows (session lifecycle, export, calibration)
│   └── patrol/           # native crossings (permissions, BT route, notifications)
├── server/               # Dart Frog API (sync, orgs, Stripe webhooks)
├── console/              # Flutter web management console
├── scripts/              # local-ci.sh, check-attribution.sh
├── .github/workflows/    # ci.yml, release.yml, deploy.yml; WORK.md, LOCAL_CI.md
├── openspec/
└── Makefile, mise.toml, README.md, CONTRIBUTING.md
```

Rules: features never import each other, only `core/`; Riverpod providers live in their feature folder; no audio bytes outside `core/audio` (privacy audit test enforces it).

## Risks / Trade-offs

Hiccups foreseen: HFP forces mono narrowband (fine for SPL, document it); iOS route ownership is app-wide — any other audio plugin can steal the category, so own session config centrally; SCO failures on some Android OEMs need fallback + visible indicator; AirPods Pro 2 vs 3 behave differently (3 has EN 352 modes, 2 does not) — always key behaviour off detected model; ANC transparency "conversation aware" pumping causes level jumps — log mode switches as session markers; background kills (OEM battery savers) — foreground service + user guidance; dose math on uncalibrated data misleads — UNCALIBRATED badge is mandatory, not cosmetic; org Bluetooth checks by employers are their policy burden, not ours. Paid tier adds entitlement-server ops cost — keep grace-period behaviour local-first.

## Resolved (2026-11-29)

1. Backend: Dart Frog (one language). 2. Auth/sync: local-first, self-host default; Firebase only for enterprise/teams accounts. 3. Licence: GPL-3.0-or-later. 4. Billing: Stripe Checkout. 5. SAFO: yes, `owdio.board.yaml` + reconcile alongside irc-serve. 6. Metering: LAeq/LAFp/LAFmax/LCpeak set. 7. Calendar: read-only v1. 8. Lead alerts: summary only, no live push. 9. OS floor: iOS 17+, Android 12+.
