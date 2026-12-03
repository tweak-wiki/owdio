#!/usr/bin/env bash
# Local mirror of the CI merge gate (strict superset: CI runs only the
# format check; this runs analyze with zero warnings plus the full test suite).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT/app"
# Infos are non-fatal (SDK deprecation notices); warnings and errors still fail.
mise x -- flutter analyze --no-fatal-infos
mise x -- flutter test
cd "$ROOT/server"
mise x -- dart analyze --fatal-infos
mise x -- dart test
cd "$ROOT/console"
mise x -- flutter analyze --no-fatal-infos
mise x -- flutter test
cd "$ROOT"
mise x -- dart format --output=none --set-exit-if-changed .
