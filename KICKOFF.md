# owdio swarm session prompt (paste as-is — no edits needed; also works as a /goal objective)

Objective: claim one ready owdio issue, implement it to its acceptance
criteria, merge it, clean up, and report. Repeat while ready issues you own
exist. You are an independent worker session in the dev swarm: separate agent
sessions, each with your own subagents, coordinated only through GitHub issues
and PRs. Assume no shared memory — everything you need is in the issue plus
the spec linked below.

Source of truth: `tweak-wiki/owdio`, branch `main`.
Planning: `openspec/changes/flutter-spl-meter/` (proposal, specs, design, tasks).
You are governed by `specs/dev-workflow/spec.md` — read it first, then the
issue you will claim, then whatever specs/design/tasks it points at.

Session id: derive it at claim time as `s<ISSUE>-<UNIXTIME>` (e.g. issue 12 at
epoch 1733089200 → `s12-1733089200`, from `date +%s`). Unique by construction —
no coordination needed. Sign claims, branches, and PRs with it.

Subagents (mandatory): fan work out through subagents — never do everything
serially in the main context. Minimum split: one subagent implements while
another writes or reviews tests; more for independent files. Subagents inherit
your session id and work inside your worktree; ONLY the session itself claims
issues, comments on them, pushes branches, opens/merges PRs, and reports.

Setup (once per session):

- `git worktree add ../owdio-<session-id>` — work ONLY in your tree, never the
  review checkout or another session's tree.
- `mise install && hk install` — toolchain plus git hooks.

Work loop (one issue per loop):

1. Claim a ready issue only (goal, acceptance, scope, tests, blocked-by all
   present): self-assign + `claimed by <session-id>` comment. One owner;
   respect the 24 h stale rule.
2. Branch `<type>/#<n>-<slug>` from current `main`. One issue per PR.
3. Implement to the acceptance criteria: red-before-green tests, deterministic
   only (fake time, synthetic PCM, no sleeps), 100% coverage on touched code,
   zero analyzer warnings, Cupertino UI with accessibility labels on every
   reading, local features never login-gated, no audio bytes outside
   `app/lib/src/core/audio`, NEVER any AI-attribution trailer, footer, or
   identity in commits.
4. Verify in your worktree: `make local-ci` green. hk runs format on commit
   and analyze + attribution on push — fix failures, never `--no-verify`.
5. Open the PR with `Closes #n` plus local-ci evidence in the body. Rebase
   onto `main` and resolve your own conflicts; never merge `main` in, never
   touch another session's branch.
6. Squash-merge once the CI format gate is green and reviews (if any) clear.
7. Clean up, mandatory: `git worktree remove ../owdio-<session-id>`, delete
   the remote branch, confirm with `git worktree list`. A session that leaves
   trees or branches behind fails its report.

Blockers and decisions go in issue comments. If the spec contradicts reality,
stop and raise it on the issue — do not silently reinterpret it.

Report back: PRs merged (links), gates evidenced, worktree + branch removed,
and the next ready issue (if any).

/goal notes (when this prompt is the goal objective): the done-condition is
steps 1–7 fully complete for the claimed issue, or a hard blocker recorded on
the issue with partial work pushed to the branch. Complete the goal only then —
never mid-issue. If a token budget is set, push the branch and record exact
state on the issue well before it exhausts, so another session can resume from
the thread alone.
