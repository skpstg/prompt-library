#!/usr/bin/env bash
# Checks the library ships instructions, skills, workflows and hooks: no subagent prompts or conventions.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

fail() { echo "FAIL: $1"; exit 1; }

! ls -d "$ROOT"/plugins/*/agents >/dev/null 2>&1 || fail "a pack still has an agents/ folder"
[ ! -e "$ROOT/templates/agent.md" ] || fail "templates/agent.md must be removed"
! grep -qF "agents/" "$ROOT/README.md" "$ROOT/CONTRIBUTING.md" \
  || fail "README.md or CONTRIBUTING.md still documents agents/"
! grep -qiF "skills and subagents" "$ROOT/README.md" "$ROOT/.claude-plugin/marketplace.json" \
  || fail "descriptions still say the library ships subagents"

# The delivery loop is listed for users, and contributors know where workflows and hooks go.
grep -qF "deliver-change" "$ROOT/README.md" || fail "README.md does not list deliver-change"
grep -qF "workflows/" "$ROOT/CONTRIBUTING.md" || fail "CONTRIBUTING.md does not say where workflows go"
grep -qF "hooks/" "$ROOT/CONTRIBUTING.md" || fail "CONTRIBUTING.md does not say where hooks go"

echo PASS
