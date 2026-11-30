# Spec Delta

## Purpose

A self-hosted Flutter web console where org admins see crew exposure (members, dose, events) — deployable by a small team on existing hardware with zero cloud dependency.

## ADDED Requirements

### Requirement: Org exposure overview

The console SHALL show per-member current dose, session history, and exposure events for the admin's org, fed only by the dose-summary sync; it SHALL NOT offer audio playback or waveform views.

#### Scenario: Lead checks crew dose

- **WHEN** a lead opens the org dashboard during a gig
- **THEN** they see each member's dose %, active-session indicator, and any over-exposure events from the last 24 hours

### Requirement: Self-hostable deployment

The console SHALL ship as a container image runnable on CachyOS x86_64 behind a Cloudflare Tunnel, configured by environment variables plus a single tunnel config file, with no mandatory external services beyond the tunnel.

#### Scenario: Fresh host deploy

- **WHEN** an operator follows the deploy README on a CachyOS host
- **THEN** the console is reachable through the tunnel with auth enforced and no ports opened on the LAN firewall

### Requirement: Shared UI language

The console SHALL reuse the mobile app's Cupertino visual language (typography, controls, adverse-state colours) so crew moving between phone and desk see one product.

#### Scenario: Cross-surface consistency

- **WHEN** comparing the phone session view and the console member view
- **THEN** dose states, warning colours, and calibration badges use identical semantics
