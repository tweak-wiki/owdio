# WORK.md — owdio session conventions

Normative swarm rules, from `openspec/changes/flutter-spl-meter/specs/dev-workflow/spec.md`.
`CONTRIBUTING.md` owns attribution; this file owns claiming, branches, and landing.

## Claim before code

- An issue with a board card exists before the first commit.
- Claim with self-assign plus a `claimed by <session-id>` comment; exactly one owner.
- Set Epic, Phase, and Session on your card when you claim it.
- Stale after 24h with no linked PR: any session may comment a release note,
  unassign, and re-claim or return it to the ready queue.
- Questions, blockers, and decisions live in issue comments, never in session memory.

## One worktree per session

- Work in your own `git worktree` at `../owdio-<session-id>`; never commit in
  another session's worktree or the review checkout.
- Subagents inherit the session id and stay inside its worktree; only the session
  claims, comments, pushes, opens/merges PRs, and reports.
- After merge: `git worktree remove` plus delete the merged remote branch, then report.

## Branch, rebase, land

- Branches are `<type>/#<n>-<slug>` (e.g. `feat/#12-route`); one issue per PR
  except the merge train.
- Rebase onto current `main` and resolve conflicts; never merge `main` into the branch,
  never touch another session's branch.
- Merges to `main` are squash-merges with `Closes #n` in the body (or `Refs #n`
  when the issue stays open); CI must be green.

## Board hygiene (operator side)

- `owdio.board.yaml` is the only definition of fields, views, and the gate rule.
- First run on `cachyos-x8664` (safo 0.2.0, `~/safo`):

```sh
safo --board ~/repos/owdio/owdio.board.yaml validate
safo --board ~/repos/owdio/owdio.board.yaml bootstrap   # creates missing fields/views only
```

- Install the daily timer (user units; assumes the checkout at `~/repos/owdio`):

```sh
cp ~/repos/owdio/systemd/safo-reconcile-owdio.* ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now safo-reconcile-owdio.timer
```
