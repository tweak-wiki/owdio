# Contributing

No AI-attribution lines in commits, code, or docs — house rule.

Do not add AI-attribution trailers (e.g. `Co-Authored-By` naming an AI),
footers (e.g. `Generated-with` lines), or AI identities anywhere.

Exempt: the operator's own Copilot commits.

Enforcement:

- `scripts/check-attribution.sh` (lands with task 5.4) fails offending pushes.
- `hk` push hook runs the same check locally.
- CI gates on it; `--no-verify` is forbidden.

Blocked push? Remove the trailer/footer, amend, re-push:

```sh
git commit --amend
git push --force-with-lease
```
