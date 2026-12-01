#!/usr/bin/env bash
# Fail when any executable line lacks coverage (DA:line,count with count 0).
# Usage: scripts/coverage-gate.sh [path/to/lcov.info] (defaults to coverage/lcov.info, then app/coverage/lcov.info).
# #26 wires this with: ./scripts/coverage-gate.sh
set -euo pipefail
if [[ $# -gt 0 ]]; then lcov="$1"; elif [[ -f coverage/lcov.info ]]; then lcov=coverage/lcov.info; else lcov=app/coverage/lcov.info; fi
[[ -f $lcov ]] || { echo "coverage-gate: missing $lcov" >&2; exit 1; }
file=""; skip=0; bad=()
while IFS= read -r line; do
  case "$line" in
    SF:*) file="${line#SF:}"; skip=0
      [[ $file == *.g.dart || $file == *.freezed.dart ]] && skip=1
      [[ $file == "$PWD/"* ]] && file="${file#"$PWD"/}";;
  DA:*) (( skip )) && continue
    rest="${line#DA:}"; n="${rest%%,*}"; c="${rest#*,}"; c="${c%%,*}"
    [[ $c == 0 ]] && bad+=("$file:$n");; esac
done < "$lcov"
((${#bad[@]})) && { printf 'uncovered %s\n' "${bad[@]}"; exit 1; }
echo "coverage-gate: ok"
