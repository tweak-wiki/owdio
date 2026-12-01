# Spec Delta

## Purpose

Persist meter sessions on-device, visualise them, export them, and optionally tie them to calendar gigs — while guaranteeing raw audio never persists or leaves the phone.

## ADDED Requirements

### Requirement: Local session persistence

The app SHALL store sessions (per-second levels, Leq, peaks, route/mode markers, device/mode metadata, calibration state) in on-device storage, list past sessions, and render a level-over-time chart per session.

#### Scenario: Reopen past session

- **WHEN** the user opens a session from history
- **THEN** the chart, peak, Leq, duration, device/mode trail, and calibration badge all render without network access

### Requirement: Raw-audio privacy guarantee

The app SHALL NOT write raw PCM to disk, SHALL NOT include audio in logs, crash reports, backups-exempt stores except the level database, and SHALL NOT transmit audio over any network path; only derived levels and metadata may sync or export.

#### Scenario: Network inspection

- **WHEN** team sync or export runs
- **THEN** payloads contain only levels, dose, and metadata, and no audio blobs exist in app storage (verifiable via storage audit)

### Requirement: CSV export

The app SHALL export any session to CSV (timestamp, instant dB, Leq, peak, input device, ANC mode, calibration state) plus a compliance-disclaimer header, via the platform share sheet.

#### Scenario: Share a session

- **WHEN** the user taps Export on a session
- **THEN** a CSV with the disclaimer header is offered through the OS share sheet

### Requirement: Calendar linking

The app SHALL allow attaching a session to a calendar event (gig/shift) from the device calendar (read-only) or a manually entered title, stored as session metadata.

#### Scenario: Tag session with gig

- **WHEN** the user links a session to tonight's calendar event
- **THEN** the session shows the event title/time and exports include it

### Requirement: Bounded local storage, never silent deletion

Local session storage SHALL be capped (warn at 1 GB, block new sessions past 2 GB with a clear message); the app SHALL NEVER auto-delete sessions — the user exports or deletes explicitly.

#### Scenario: Storage fills on a festival weekend

- **WHEN** storage passes 1 GB
- **THEN** the app warns with per-session sizes and export shortcuts, and keeps recording until the hard cap
