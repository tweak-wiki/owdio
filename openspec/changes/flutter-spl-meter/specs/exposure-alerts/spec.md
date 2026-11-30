# Spec Delta

## Purpose

Warn the wearer before noise dose becomes harmful — local exposure alerts computed from metered levels against recognised limits, delivered even with the screen off and without draining the battery.

## ADDED Requirements

### Requirement: Dose computation and thresholds

The app SHALL accumulate noise dose per session against NIOSH REL (85 dBA 8-h, 3 dB exchange) with UK HSE action values surfaced (80/85 dBA), and SHALL fire local alerts at 50% dose, 100% dose, and any 140 dB(C)-equivalent peak event.

#### Scenario: Dose crosses 100%

- **WHEN** accumulated dose reaches 100% of the daily allowance
- **THEN** a high-priority local notification fires within 30 seconds and the session view shows an over-exposure banner

### Requirement: Battery-efficient background metering

Metering SHALL run in a platform background service (iOS audio background mode, Android foreground service) ONLY while a session is active, persist at most one record per second, and stop automatically when the session ends or no supported input exists; background CPU use comes from metering alone — no network, no audio encoding.

#### Scenario: Screen off during session

- **WHEN** a session runs for 1 hour with the screen off
- **THEN** metering continues, alerts still fire, and the session persists without gaps over 5 seconds

### Requirement: Hearing-protection context

Alerts SHALL include the current headset mode context (e.g. "in Noise Cancellation: external field is attenuated at the mic — reading may understate room level") so ANC users do not misread low numbers as a safe room.

#### Scenario: Low reading under NC

- **WHEN** levels stay under 80 dBA for 10 minutes while in Noise Cancellation mode
- **THEN** the UI shows a persistent note that the reading reflects attenuated sound at the mic, not necessarily room level
