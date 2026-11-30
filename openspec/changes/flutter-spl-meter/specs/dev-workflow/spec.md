# Spec Delta

## Purpose

Define how owdio work is tracked and shipped, modelled on irc-serve: no hidden work, a local mirror of CI, forward-enforced repo rules, and deploys through tweak-wiki runners.

## ADDED Requirements

### Requirement: No hidden work

Every change SHALL be traceable from board card to issue to pull request to merge: an issue with a board card exists before the first commit, and the PR body contains `Refs #n` or `Closes #n`.

#### Scenario: New work starts

- **WHEN** work starts (human or agent)
- **THEN** an issue exists and carries a board card before the first commit

#### Scenario: PR without issue link

- **WHEN** a pull request opens without `Refs #n` or `Closes #n`
- **THEN** board audit reports it as drift until linked

### Requirement: Board as code

A SAFO-managed board definition file SHALL be the only definition of the project's fields, views, and gate rules; a daily timer on `cachyos-x8664` reconciles open issues/PRs onto cards and moves closed ones to Done.

#### Scenario: Daily reconcile

- **WHEN** the reconcile timer fires
- **THEN** open issues and PRs gain cards, closed ones move to Done with the date, and items needing a person are flagged HUMAN

### Requirement: Local CI mirror

`./local-ci.sh` (via `make local-ci`) SHALL mirror the primary CI jobs — `flutter analyze` with zero warnings plus the full `flutter test` suite — so a contributor can run the merge gate before pushing.

#### Scenario: Contributor pre-push check

- **WHEN** a contributor runs `make local-ci`
- **THEN** the same analyze + test gate CI enforces runs locally, and a local pass predicts a CI pass

### Requirement: Forward-enforced repo rules

CI SHALL fail a push that adds AI-attribution trailers, footers, or identities (same rule set as irc-serve's `check-attribution.sh`, Copilot exempted as the operator's own commits), and SHALL fail on analyzer warnings and test failures.

#### Scenario: Attribution sneaks into a PR

- **WHEN** a pushed commit carries an AI `Co-Authored-By` trailer or "Generated with" footer
- **THEN** the attribution check fails and the PR is blocked until the trailer is removed

### Requirement: Branching and review

`main` SHALL be protected; work lands via `feat/`, `fix/`, `docs/`, `ci/` branches (phase work `phase/N-*`) with required checks green; simultaneous PRs merge via a merge-train script, never by bypassing protection.

#### Scenario: Landing several PRs

- **WHEN** multiple PRs are green
- **THEN** the merge train rebases and merges each in turn without disabling branch protection

### Requirement: Distribution pipeline

Merges to `main` SHALL build signed dev artifacts: iOS via TestFlight internal group, Android via Play internal track, and the web console container deployed to the CachyOS host through the Cloudflare Tunnel — all on tweak-wiki runners (`tweak-deploy` label family).

#### Scenario: Main goes green

- **WHEN** a PR merges to `main`
- **THEN** TestFlight, Play internal, and the console deploy all trigger, and a failed deploy pages the run log without touching the other two slots
