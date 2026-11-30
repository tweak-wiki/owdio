# Spec Delta

## Purpose

Give crews and employers exposure oversight (who is accumulating dose, where events spike) without ever moving anyone's audio off their phone — team features are the paid tier on top of a FOSS core.

## ADDED Requirements

### Requirement: Org accounts and membership

The system SHALL support organisation accounts with roles (admin, lead, member), invite-based membership, and per-member device enrolment; core single-user metering works fully without any account.

#### Scenario: Join an org

- **WHEN** a member accepts an invite
- **THEN** their app links to the org and the web console lists them, with no audio requested or transferred at any point

### Requirement: Dose-summary sync only

Sync SHALL upload only derived data (per-minute levels, dose, exposure events, device/mode metadata) and SHALL reject payloads containing audio; the server stores no audio-shaped blobs and the client displays what will sync before first upload.

#### Scenario: Sync audit

- **WHEN** sync runs
- **THEN** only level/dose/event records leave the device, visible in an on-device "what syncs" screen

### Requirement: Paid-tier gating

Team features (org accounts, multi-member overview, alert history) SHALL require an active team subscription; if the subscription lapses, sync pauses, local metering keeps working, and previously synced summaries remain viewable on the web console in read-only form.

#### Scenario: Subscription lapses

- **WHEN** payment fails past grace period
- **THEN** the app notifies the org admin, stops uploading, and all local metering and history continue unaffected
