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

### Requirement: Local-first identity with optional Google linking

The app SHALL work fully with no account and no login; a user MAY link a Google account (via `google_sign_in`, no Firebase required) to carry dose history across their own devices, and MAY join an org. Sync and cross-device features stay inert until linked, and unlinking stops sync while keeping all local data.

#### Scenario: Fresh install, no login

- **WHEN** the app launches with no account
- **THEN** metering, sessions, alerts, and export all work with no login screen blocking

#### Scenario: Link Google on a second device

- **WHEN** the user links the same Google account on a second device
- **THEN** dose history merges by timestamp with duplicates reconciled, and unlinking stops sync while keeping local data

### Requirement: GDPR compliance

The system SHALL practice data minimization (levels, dose, and metadata only — never audio), provide per-member data export and erasure (local export-then-wipe plus server cascade within 30 days), enforce a 13-month rolling retention on the server, and record consent at org join and Google-link time.

#### Scenario: Member requests erasure

- **WHEN** a member deletes their data or an admin removes them
- **THEN** local sessions offer export-then-wipe, server rows are deleted within 30 days, and backups age out with retention

### Requirement: Platform sign-in parity

On iOS, Google linking SHALL ship alongside Sign in with Apple (App Store Review Guideline 4.8 gives no choice); both link to the same local identity and either unlinks independently.

#### Scenario: iOS user links Google

- **WHEN** an iOS user chooses Google linking
- **THEN** Apple sign-in is offered beside it and both resolve to one identity with one dose history

### Requirement: Multi-org membership with per-session association

A user MAY join several orgs and SHALL choose, per session, which org (if any) receives its dose summary; unassociated sessions stay local-only. The console shows only sessions associated to that org, and leaving an org stops future association without touching local data.

#### Scenario: Freelancer works two gigs

- **WHEN** a member of two orgs finishes a session
- **THEN** they pick org A, org B, or neither before upload, and the other org never sees it

### Requirement: Console admin bootstrapping

The self-hosted console SHALL create its first admin via a first-run setup token (printed in server logs, single-use) with mandatory TOTP enrolment; org invites are short codes shown in the console, redeemed in-app — no email infrastructure required.

#### Scenario: Fresh console deploy

- **WHEN** an operator opens the console for the first time
- **THEN** setup completes with the one-time token plus TOTP, and no default password ever exists
