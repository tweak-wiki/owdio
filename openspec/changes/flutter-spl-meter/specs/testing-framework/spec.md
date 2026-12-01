# Spec Delta

## Purpose

Prove every component works as intended: layered tests from pure DSP math to on-device end-to-end, a 100% coverage gate, and a hardware checklist for what CI emulators physically cannot cover.

## ADDED Requirements

### Requirement: Layered test pyramid

Every production file SHALL be exercised by the appropriate layer: unit tests for pure logic (DSP, dose, calibration, payload schemas), widget tests for screens (goldens for meter/session/console views), `integration_test` for in-app flows (session lifecycle, export, calibration flow), and Patrol for native crossings (mic permission, Bluetooth route, notification delivery).

#### Scenario: New production file lands

- **WHEN** a PR adds an untested production file
- **THEN** the coverage gate fails until unit or widget tests exercise every line of it

### Requirement: Deterministic tests only

Tests SHALL NOT depend on wall-clock time, real audio hardware, network, or sleeps: time is faked, PCM is synthetic (generated sine/noise at known dBFS), platform channels are mocked, and async uses fake-async or pump-settle with bounded timeouts.

#### Scenario: Suite runs twice

- **WHEN** the full suite runs twice on the same commit
- **THEN** both runs pass with identical results and neither flakes

### Requirement: Red-before-green and observable behavior

Each test SHALL assert observable behavior (displayed dB, dose %, notification fired, payload bytes) rather than internals, and SHALL be shown failing against the unimplemented or deliberately broken behavior before the fix lands.

#### Scenario: New DSP behavior

- **WHEN** a contributor adds an Leq windowing rule
- **THEN** the test fails on the old code first and passes after, reviewed as evidence in the PR

### Requirement: Privacy audit test

The suite SHALL include a storage-and-payload audit that fails if any `*.wav`/`*.m4a`/raw-PCM file is written to app storage or if any sync/export payload contains audio-shaped blobs.

#### Scenario: Accidental audio logging

- **WHEN** a change writes PCM to disk for debugging and leaves it in
- **THEN** the privacy audit test fails CI with the offending path

### Requirement: Coverage gate

`make local-ci` SHALL enforce 100% line coverage over `lib/` via `very_good_coverage` (CI does not run tests — see dev-workflow); the gate is zero-tolerance and a skipped test must carry a linked issue or fail the gate.

#### Scenario: Coverage drops

- **WHEN** coverage falls below 100% on any PR
- **THEN** the `ci_test` job fails and names the uncovered lines

### Requirement: Hardware checklist as release gate

Behavior CI emulators cannot produce (HFP mic selection on real AirPods, acoustic-calibrator tone detection, background metering on OEM-skinned Android, TestFlight/Play install) SHALL be verified from a written device checklist, and a release SHALL NOT ship with an unchecked item.

#### Scenario: Release candidate cut

- **WHEN** a release is proposed
- **THEN** the checklist (real AirPods route, calibrator flow, 1-hour screen-off session per OS, store installs) is signed off in the release issue before submission

### Requirement: Automated accessibility checks

Widget and golden tests SHALL assert Flutter's accessibility guidelines (tap-target size, text contrast, labeled controls) for every screen, so regressions fail CI instead of relying on review.

#### Scenario: Warning badge loses its label

- **WHEN** a change drops the semantic label on an exposure badge
- **THEN** the widget test fails naming the unlabeled control
