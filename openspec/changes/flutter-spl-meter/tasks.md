# Tasks

Build order: 1 (scaffold) → 6.1 + 5.4 + 5.5 (harness, local-ci, board — green before any feature) → 2 (metering core) → 3 (alerts + battery) → 4 (team/server/console) → 5 (distribution) → 6.2–6.4 alongside their features, 6.4 signed at release. No phase starts until the previous gate is green.

## 1. Repo and CI scaffold

- [ ] 1.1 Create Flutter app scaffold under tweak-wiki org repo with very_good_analysis lints and verify `flutter analyze` passes
- [ ] 1.2 Add GitHub Actions CI pinned to self-hosted runners only (format check + failure-to-issue bug reporting, no builds) and verify a format violation files a bug issue
- [ ] 1.3 Write simple README (what it is, non-meter disclaimer, dev setup, deploy pointer) and verify instructions work from a clean checkout
- [ ] 1.4 Set repo hygiene: no-AI-attribution rule in CONTRIBUTING and verify no attribution strings exist in tree

## 2. Audio capture + metering (FOSS core)

- [ ] 2.1 Implement audio-session config + route handling per design on iOS and verify headset-mic input is selected with AirPods connected
- [ ] 2.2 Implement Android communication-device routing + teardown and verify no narrowband lock after session end
- [ ] 2.3 Implement level pipeline in a worker isolate (instant, Leq-60s, peak, A-weighting approx, PCM discarded, reused buffers) with unit tests on synthetic PCM and verify tests pass plus frame time under 10 ms with zero per-frame allocations
- [ ] 2.4 Implement calibration envelopes + guided flows (manual, calibrator-tone detect, reference comparison) and verify offsets persist per envelope and clamp at ±20 dB
- [ ] 2.5 Implement session persistence (drift), chart, CSV export with disclaimer header, calendar linking; verify offline reopen + export contents

## 3. Exposure alerts + battery

- [ ] 3.1 Implement dose accumulation (NIOSH + HSE values) and local notifications at 50/100%/peak (140 dB(C) LCpeak) and verify alerts fire from a scripted level sequence
- [ ] 3.2 Implement background metering (iOS audio mode, Android foreground service), 1 Hz persist, auto-stop with no input; verify 1-hour screen-off session has no gaps over 5 s
- [ ] 3.3 Profile battery on both platforms during a 1-hour session and verify no network/audio-encoding work occurs in background

## 4. Team sync + web console (paid tier)

- [ ] 4.1 Implement dose-summary sync payload (levels/dose/events only) with "what syncs" screen and verify via storage audit that no audio is written or sent
- [ ] 4.2 Implement org accounts, invites, roles, Stripe Checkout billing and subscription gating with local-first grace behaviour using TEST credentials only, and verify lapse pauses sync without touching local metering (live verification is a separate operator-gated issue)
- [ ] 4.3 Build Flutter web console (org overview, Cupertino language) + container image and verify the image builds and serves locally per README (deploy verification is a separate operator-gated issue)
- [ ] 4.4 LIVE (operator-gated, do not claim until live values exist): verify billing + sign-in with production credentials
- [ ] 4.5 LIVE (operator-gated, do not claim until host/DNS exist): deploy console to CachyOS + Cloudflare Tunnel per README

## 5. Distribution, workflow, and funding
- [ ] 5.1 Publish dev builds to TestFlight internal + Play internal track and verify install on one device each
- [ ] 5.2 Enable GitHub Sponsors link and verify it resolves from the README (Open Collective deferred — not required for app completion)
- [ ] 5.3 Integration check: full gig loop (calibrate, session, alert, export, sync, console view) on iOS and Android and verify each step against its spec scenario
- [ ] 5.4 Port irc-serve workflow: `mise.toml` (pinned Flutter/Dart), `hk.pkl` hooks (format on commit, analyze + attribution on push), one-worktree-per-session convention with cleanup, `local-ci.sh` + Makefile targets + `check-attribution.sh` and verify `make local-ci` passes on the scaffold
- [ ] 5.5 Add SAFO board file, daily reconcile timer entry, WORK.md / LOCAL_CI.md / CONTRIBUTING.md and verify board audit reports zero drift
- [ ] 5.6 Pin every workflow to self-hosted runners with no build/release jobs (distribution stays manual via TestFlight internal + Play internal for now) and verify no workflow builds artifacts automatically
- [ ] 5.7 Define the issue template (goal, acceptance, scope, tests, blocked-by) and file one epic per task group plus the hardening epic, and verify every task slice maps to a child issue
- [ ] 5.8 Configure Projects views (by epic, by status, review queue) in `owdio.board.yaml` and verify board audit reports zero drift with seeded issues

## 6. Testing framework

- [ ] 6.1 Set up unit/widget harness (mocktail, fake_async, golden_toolkit) + synthetic PCM fixtures + `very_good_coverage` gate in `local-ci.sh` (not CI), and verify the gate fails on deliberately uncovered lines
- [ ] 6.2 Write DSP/dose/calibration unit tests with red-before-green evidence and verify 100% coverage over the metering core
- [ ] 6.3 Write the storage-and-payload privacy audit test and verify it fails when a debug PCM write is introduced
- [ ] 6.4 Author Patrol flows for permission/route/notification crossings plus the release-issue hardware checklist for human execution on MacBook/Android (never agent- or CI-triggered), and verify a release cannot ship with an unchecked item

## Workflow follow-up

- Archive the change after review requirements are satisfied.
- Verify the archived result.
