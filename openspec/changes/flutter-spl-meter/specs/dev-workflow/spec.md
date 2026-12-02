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

### Requirement: Pinned toolchain via mise

`mise.toml` SHALL pin the Flutter/Dart SDK versions (and any working tools such as `cloudflared` for console deploy drills); `local-ci.sh` and CI jobs resolve tools through mise shims so every machine and runner builds with the same toolchain, and contributor onboarding is `mise install` followed by `make local-ci`.

#### Scenario: SDK drifts on a contributor machine

- **WHEN** a contributor has a different Flutter version active
- **THEN** mise pins and provides the repo version on directory entry, and CI builds with the same pinned version

### Requirement: Self-contained issues

Every issue SHALL carry everything a cold agent session needs: goal, observable acceptance criteria, files and scope in/out, test expectations, and `Blocked by #n` links. An issue missing any of these is not ready and SHALL NOT be claimed.

#### Scenario: Cold session picks up work

- **WHEN** an agent session with no prior context claims a ready issue
- **THEN** it can implement, test, and open a PR without asking questions outside the issue thread

### Requirement: Claiming and coordination protocol

Claiming SHALL be self-assign plus a `claimed by <session-id>` comment; exactly one owner per issue. A claim with no linked PR within 24 hours goes stale and any session MAY release and re-claim it with a comment. All questions, blockers, and decisions live in issue comments — never in session-local memory — so any session can resume from the thread.

#### Scenario: Stale claim

- **WHEN** 24 hours pass with no linked PR on a claimed issue
- **THEN** another session comments release rationale, unassigns, and re-claims or returns it to the ready queue

#### Scenario: Early claim against an open base branch

- **WHEN** an issue is blocked by an unmerged PR
- **THEN** a session may still claim it to implement against that PR's branch (noting the base commit), but its PR merges only after the base lands

### Requirement: Swarm PR discipline

Branches SHALL be named `<type>/#<n>-<slug>` (e.g. `feat/#12-leq-rolling`); one issue per PR except the merge train. The PR author SHALL rebase onto current `main` and resolve conflicts — never merge `main` into the branch, never touch another session's branch. Merges to `main` SHALL be squash-merges with `Closes #n` in the body, gated on green CI.

#### Scenario: Two sessions touch the same file

- **WHEN** the second PR to merge conflicts
- **THEN** its author rebases, resolves, re-greens CI, and notes the resolution on the issue — the first author's merged work is never rewritten

### Requirement: Epics, project tracking, and phase gates

Work SHALL be tracked as epic issues (checklist of child issues, one per task slice) on a GitHub Projects board with views by epic, by status, and review queue; the SAFO board file defines the fields (Epic, Phase `build`/`harden`, Session). Build-phase epics close only when every child issue is closed and the integration check is green; then ponytail sweep issues are filed per area under a hardening epic and flow through the same claim → PR → merge loop.

#### Scenario: Hardening sweep finds bloat

- **WHEN** a ponytail review flags dead code
- **THEN** it is filed as an issue under the hardening epic with the offending lines cited, and a swarm session picks it up like any other issue

### Requirement: One worktree per session

Each agent session SHALL work in its own `git worktree` (`../owdio-<session-id>`); sessions SHALL NOT commit in another session's worktree or in the review checkout. Conflicts surface at PR rebase time, never as dirty-tree collisions.

#### Scenario: Two sessions run concurrently

- **WHEN** two sessions work at the same time
- **THEN** neither sees the other's uncommitted work, and the review checkout stays clean

### Requirement: Human-only device testing

Agents SHALL NOT launch the iOS Simulator, Android emulators, physical devices, `flutter run`, or device-backed Patrol runs — heavyweight and operator-triggered only — and CI SHALL NOT run them either. Device verification is a release gate ONLY: no PR merge SHALL require operator hardware results; merge on green CI plus static verification against platform documentation.

#### Scenario: Agent needs route verification

- **WHEN** an agent must verify Bluetooth-route behavior
- **THEN** it authors the Patrol flow plus checklist steps for the release run, verifies behavior statically against platform docs for the merge, and the operator executes on hardware at release-checklist time and pastes results to the release issue

### Requirement: Release-time hardware runs

The operator SHALL execute the hardware checklist (Patrol flows, device runs) at release time on the MacBook Simulator and Android devices, recording results on the release issue. No session SHALL idle waiting for hardware results; unmerged work never depends on them.

#### Scenario: Release candidate cut

- **WHEN** a release is proposed
- **THEN** the operator runs the full hardware checklist before submission, and any failure files a blocking issue instead of holding a merge

### Requirement: hk hooks via mise

`hk.pkl` SHALL define the hooks, installed with the toolchain via mise (`hk install`): format on commit, analyze plus the attribution check on push. A commit or push with failing hooks SHALL NOT land (`--no-verify` is forbidden), and CI re-checks formatting as backstop.

#### Scenario: Unformatted code committed

- **WHEN** a commit contains unformatted Dart
- **THEN** the hook blocks it locally, or the CI format gate fails and files a bug issue

### Requirement: Self-hosted-only CI with narrow scope

All workflow jobs SHALL run on tweak-wiki self-hosted runners, never github-hosted. CI scope is the `dart format` check plus bug reporting: a failed required check files (or updates) a bug issue with the run-log link. Build, full test-suite, and release jobs stay OUT of CI for now — the full gates run locally via `make local-ci`, which remains the strict superset.

#### Scenario: Format violation pushed

- **WHEN** a PR contains unformatted code
- **THEN** the format job fails on a self-hosted runner and a bug issue appears with the log link, without building anything

### Requirement: Worktree lifecycle and cleanup

Sessions SHALL remove their worktree (`git worktree remove`) and delete the
merged remote branch within one step of the PR merging and the issue closing;
a `git worktree list` with no stale entries is part of the session's report.
Abandoned work (stale claim released) SHALL have its worktree removed by the
releasing session with a comment recording it.

#### Scenario: PR merges

- **WHEN** a session's PR squash-merges and its issue closes
- **THEN** the worktree and remote branch are gone, verified by
  `git worktree list`, before the session reports done

### Requirement: Subagents act under the session

Sessions SHALL fan work out through subagents but remain the single actor on
shared state: only the session claims issues, comments, pushes, opens/merges
PRs, and reports. Subagents inherit the session id and stay inside its
worktree.

#### Scenario: Parallel implementation and test review

- **WHEN** a session tackles an issue with independent files
- **THEN** subagents split the work (e.g. implement vs tests) while the
  session alone owns the claim, the branch, and the merge

### Requirement: Coordinate instead of duplicating, never burn tokens idle

Before claiming, sessions SHALL read the full issue thread and the board: if a solution is already emerging (active claim, open PR, recent progress comment), they SHALL contribute there (review, comment, unblock) rather than start parallel duplicate work. Sessions SHALL NOT poll or busy-wait (re-checking CI, re-reading unchanged files, bare sleeps); while waiting on CI or another session they SHALL do other claimable work or end the turn until woken.

#### Scenario: Two sessions eye the same issue

- **WHEN** a second session finds the issue already claimed with recent activity
- **THEN** it does not claim, posts any useful finding as a comment, and picks a different issue

#### Scenario: CI is still running

- **WHEN** a session's PR checks are pending
- **THEN** it starts the next claimable issue or yields instead of polling the run
