#!/usr/bin/env bash
# Checks the map-codebase and update-codebase-docs skills meet their agreed requirements.
set -euo pipefail

SKILLS="$(cd "$(dirname "$0")/.." && pwd)/plugins/core/skills"
MAP="$SKILLS/map-codebase"
UPDATE="$SKILLS/update-codebase-docs"

fail() { echo "FAIL: $1"; exit 1; }
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }

for dir in "$MAP" "$UPDATE"; do
  [ -f "$dir/SKILL.md" ] || fail "missing $dir/SKILL.md"
  has "$dir/SKILL.md" "name: $(basename "$dir")"
  has "$dir/SKILL.md" "description: "
  has "$dir/SKILL.md" "writing-rules.md)"
  # Every relative markdown link must resolve.
  for link in $(grep -o '](\.\{0,2\}[^)#:]*\.md)' "$dir/SKILL.md" | sed 's/^](//; s/)$//'); do
    [ -f "$dir/$link" ] || fail "$dir/SKILL.md links to missing $link"
  done
done

# Both skills are model-invocable.
! grep -qF "disable-model-invocation" "$MAP/SKILL.md" "$UPDATE/SKILL.md" \
  || fail "both skills must be model-invocable"

# Only map-codebase creates files.
has "$UPDATE/SKILL.md" "Never create a file."

# Certain facts only. No assumptions: ask with the question tool and wait, never park questions in a list.
has "$UPDATE/writing-rules.md" "Only write facts you verified"
has "$UPDATE/writing-rules.md" "Never assume"
has "$UPDATE/writing-rules.md" "AskUserQuestion"
! grep -qiF "open question" "$MAP"/*.md "$UPDATE"/*.md || fail "questions must be asked, not listed"

# The agreed docs/ structure.
for path in docs/README.md docs/modules/ docs/flows/ docs/reuse.md docs/change-maps.md \
            docs/glossary.md docs/decisions/; do
  has "$MAP/structure.md" "$path"
done

echo PASS
