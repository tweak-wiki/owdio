# Spec Delta

## Purpose

Turn raw PCM into indicative sound levels users can trust as trends — instant, rolling Leq, and peak — with calibration envelopes that keep AirPods Pro 3 ANC-mode attenuation from silently skewing readings.

## ADDED Requirements

### Requirement: Level computation

The app SHALL compute, at least once per second, instantaneous dB (A-weighted approximation), a rolling Leq (60 s default), and peak-hold since session start, all derived from metered PCM that is discarded after computation.

#### Scenario: Live metering

- **WHEN** a session is active
- **THEN** the UI updates instant level at >=1 Hz and rolling Leq and peak are visible alongside it

### Requirement: Calibration envelopes

The app SHALL maintain one calibration offset per (device model + ANC mode) envelope (e.g. "AirPods Pro 3 / Noise Cancellation"), apply it to all derived levels, default every envelope to 0 dB marked UNCALIBRATED, and clamp offsets to −20…+150 dB (the offset maps digital full-scale onto SPL, so sensitivity offsets are large positive).

#### Scenario: Mode change invalidates offset

- **WHEN** the headset switches ANC mode mid-session (e.g. Transparency to Noise Cancellation)
- **THEN** the app switches to that mode's envelope, marks the session timeline, and shows UNCALIBRATED if that envelope has no offset

### Requirement: Guided calibration

The app SHALL offer two guided flows: (a) acoustic calibrator (94 or 114 dB @ 1 kHz) and (b) side-by-side reference meter comparison; both write the resulting offset into the active envelope and record method plus date.

#### Scenario: Calibrator flow completes

- **WHEN** the user runs the 94 dB calibrator flow with the headset mic coupled
- **THEN** the offset is stored against the active envelope with method "acoustic-calibrator", timestamp, and an expiry reminder after 12 months

### Requirement: Non-compliance labelling

The app SHALL label every level display and export as indicative/uncalibrated-or-calibrated-against-reference and SHALL NOT claim IEC 61672 compliance anywhere in UI, copy, or exports.

#### Scenario: Export header

- **WHEN** a session is exported to CSV
- **THEN** the header states the instrument is not IEC 61672 compliant, the calibration state of each envelope used, and the AirPods model plus ANC modes recorded

### Requirement: Accessible metering by default

Meter views SHALL follow platform accessibility best practices: semantic labels on every reading (a screen reader announces "LAeq 84 decibels", not a bare number), minimum 4.5:1 text contrast, Dynamic Type support, and full operability of start/stop/calibrate via VoiceOver/TalkBack and switch control. Color is never the only carrier of warning state — every state also has badge text and an icon.

#### Scenario: Screen reader on the meter screen

- **WHEN** VoiceOver or TalkBack is on during a session
- **THEN** every reading, badge, and alert is announced with units and state, and all controls are reachable and activatable

### Requirement: Real-time performance budget

Metering SHALL process each 100 ms frame in under 10 ms on target devices, SHALL NEVER run DSP on the UI thread, SHALL allocate no per-frame heap objects in the steady state (reused typed-data buffers), and SHALL deliver UI updates at most 10 Hz with chart data decimated to screen width.

#### Scenario: Sustained session on a low-end device

- **WHEN** a session runs for 1 hour on the oldest supported device per OS
- **THEN** no frame overruns, no UI jank attributable to metering, and per-frame allocations stay at zero after warmup

### Requirement: Display-rate independence

The meter SHALL render correctly on any panel from 1 Hz LTPS always-on through 120 Hz ProMotion: it never chases the display link, and when the screen dims or the app backgrounds, chart rendering pauses while the isolate keeps metering.

#### Scenario: Screen dims to 1 Hz always-on mid-session

- **WHEN** the display drops to its lowest refresh while a session runs
- **THEN** metering continues uninterrupted in the isolate, chart rendering pauses, and readings resume live on wake with no gap in the recorded levels
