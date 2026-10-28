#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$ROOT/plugins/core/skills/review-change/scripts/check-rules.py"
SKILL="$ROOT/plugins/core/skills/review-change/SKILL.md"
[ -f "$SCRIPT" ] || { echo "FAIL missing script"; exit 1; }
grep -q "check-rules.py" "$SKILL" || { echo "FAIL skill not updated"; exit 1; }
# basic smoke: script runs (exit may be 1 due to repo state, but must not crash)
python3 "$SCRIPT" --help >/dev/null
echo PASS
