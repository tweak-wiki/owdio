# LOCAL_CI.md — local merge-gate mirror

`make local-ci` is the single entrypoint that mirrors the merge gate locally,
so a contributor can predict a CI pass before pushing.

## Contract

- Runs `flutter analyze` with zero warnings allowed.
- Runs the full `flutter test` suite to green.
- Resolves the Flutter/Dart toolchain through mise shims, so every machine
  and runner builds with the same pinned SDK (`mise install` first).

A local pass predicts a CI pass; a local failure blocks the push.

## Implementation

`local-ci.sh` and the `Makefile` targets land with #26 (active session s26);
this file defines the contract only, against which that session builds.
