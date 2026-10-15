#!/usr/bin/env bash
# Checks the ai-dlc-baseline skill briefs its independent reviewer from its own folder.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/plugins/ai-dlc/skills/ai-dlc-baseline"
SKILL="$DIR/SKILL.md"
REVIEWER="$DIR/reviewer.md"

fail() { echo "FAIL: $1"; exit 1; }
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }

[ -f "$REVIEWER" ] || fail "missing $REVIEWER"
has "$SKILL" "(reviewer.md)"
has "$SKILL" "full text of"
has "$REVIEWER" "Do not edit any file"
! grep -qF "ai-dlc-baseline-reviewer" "$SKILL" "$ROOT/README.md" \
  || fail "the removed subagent must not be mentioned"

echo PASS
