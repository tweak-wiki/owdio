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

The app SHALL maintain one calibration offset per (device model + ANC mode) envelope (e.g. "AirPods Pro 3 / Noise Cancellation"), apply it to all derived levels, default every envelope to 0 dB marked UNCALIBRATED, and clamp offsets to ±20 dB.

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
