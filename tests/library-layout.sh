#!/usr/bin/env bash
# Checks the library ships only instructions and skills: no subagent prompts or conventions.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

fail() { echo "FAIL: $1"; exit 1; }

! ls -d "$ROOT"/plugins/*/agents >/dev/null 2>&1 || fail "a pack still has an agents/ folder"
[ ! -e "$ROOT/templates/agent.md" ] || fail "templates/agent.md must be removed"
! grep -qF "agents/" "$ROOT/README.md" "$ROOT/CONTRIBUTING.md" \
  || fail "README.md or CONTRIBUTING.md still documents agents/"
! grep -qiF "skills and subagents" "$ROOT/README.md" "$ROOT/.claude-plugin/marketplace.json" \
  || fail "descriptions still say the library ships subagents"

echo PASS
