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

# A skill folder holds only its own files. Files several skills need live once in skills/_shared/,
# and a skill links outside its folder only to _shared/. deliver-change, which runs other skills, is
# the one exception and says so.
for shared in "$ROOT"/plugins/*/skills/_shared; do
  [ ! -e "$shared/SKILL.md" ] || fail "$shared must not be a skill"
  for file in "$shared"/*; do
    for copy in "$ROOT"/plugins/*/skills/*/"$(basename "$file")"; do
      [ "$copy" = "$file" ] || fail "$copy duplicates $file; link to it instead"
    done
  done
done
for dir in "$ROOT"/plugins/*/skills/*/; do
  [ "$(basename "$dir")" = deliver-change ] && continue
  ! grep -o '](\.\./[^)]*)' "$dir"*.md | grep -vF '](../_shared/' || fail "$dir links outside its folder and _shared/"
  # Links with a <placeholder> point into the user's repo, not the skill folder.
  for link in $(grep -ho '](\.\{0,2\}[^)#:<]*\.md)' "$dir"*.md | sed 's/^](//; s/)$//'); do
    [ -f "$dir$link" ] || fail "$dir links to missing $link"
  done
done
grep -qF "must be installed" "$ROOT/plugins/core/skills/deliver-change/SKILL.md" \
  || fail "deliver-change must say which skills it needs"
grep -qF "skills/_shared/" "$ROOT/CONTRIBUTING.md" || fail "CONTRIBUTING.md does not say where shared files go"
grep -qF "plus \`_shared/\`" "$ROOT/README.md" || fail "README.md must tell Copilot users to copy _shared/"

echo PASS
