# Proposal

## Why

Stage technicians and sound/light professionals need a pocket SPL overview during setup and show, and many already wear AirPods Pro. A Flutter app that reads the connected AirPods mic and plots/logs volume over time gives them a cheap, always-available reference instrument. AirPods Pro 3 are now EN 352-certified hearing protection (SNR 14–29 dB by mode), so the app must never present itself as a certified meter — it is an indicative logger and exposure-awareness tool, not a compliance instrument.

Team leads additionally need crew exposure oversight (who is in loud zones, dose accumulation across a gig) without ever handling anyone's audio — hence org accounts and a self-hosted web console, with raw audio never leaving the device.

Development workflow follows the irc-serve model: SAFO board-as-code, local CI mirror, forward-enforced repo rules (including the no-AI-attribution gate), and deploys through tweak-wiki runners.

- Flutter app (iOS + Android day one, Cupertino UI) with sound-engineer-standard metering: LAeq (rolling + session), LAFp instant, LAFmax/peak-hold, LCpeak, A-weighting approximation.

- Bluetooth mic routing: `playAndRecord` + `allowBluetooth` (HFP) on iOS via `audio_session`; `inCommunication` + communication-device selection on Android; re-assert route on device change. Auto-start hook when supported hardware connects (best-effort per OS limits).
- Identity: no login required for local use; optional Google-account linking carries dose history across a user's devices. GDPR-compliant throughout (minimization, export/erasure, 13-month server retention).
- Session logging: start/stop sessions, chart levels, persist locally, export CSV, optional link to calendar gigs/shifts. Raw PCM is metered in memory and discarded — never stored, never uploaded.
- Calibration: per-device-model + ANC-mode manual offset, plus guided auto-calibration (94/114 dB acoustic calibrator or side-by-side reference meter); uncalibrated-by-default with visible badge.
- Exposure alerts: NIOSH/HSE-based thresholds, dose accumulation, local notifications at 50/100% dose and peak over-limit.
- Web console: Flutter web management page, self-hosted on CachyOS x86_64 behind Cloudflare Tunnel.
- Testing framework: unit/widget/integration/Patrol layers, deterministic synthetic-input tests, red-before-green, storage-and-payload privacy audit, 100% coverage gate, and a hardware device checklist as the release gate.
- Execution: swarm of agent sessions claiming self-contained issues, coordinating in issue comments, squash-merging per-issue PRs; tracked as epic issues on a Projects board with build → ponytail-harden phases.
- Repo lives under `tweak-wiki` org to use org CI/deploy runners; GitHub Sponsors + Open Collective for donations.

## Capabilities

### New Capabilities

- `audio-capture`: connect to and stream PCM from the Bluetooth/AirPods mic on iOS and Android, with route-change handling and supported-hardware auto-start hook.
- `level-metering`: convert PCM to indicative levels (instant, Leq rolling, peak) with A-weighting approximation and per-device calibration envelopes.
- `session-logging`: record, persist, chart, and export level-over-time sessions with device/mode metadata; optional calendar linking; on-device-only raw audio guarantee.
- `exposure-alerts`: dose accumulation against NIOSH/HSE limits with local warnings, battery-efficient background operation.
- `team-sync`: org accounts sharing dose summaries and exposure events (never audio); paid-tier gating for team features.
- `web-console`: self-hosted Flutter web management page for orgs (members, exposure overview).
- `testing-framework`: layered tests, determinism, coverage gate, privacy audit, and hardware release checklist.
