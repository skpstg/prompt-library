#!/usr/bin/env bash
# Checks the map-codebase and update-codebase-docs skills meet their agreed requirements.
set -euo pipefail

SKILLS="$(cd "$(dirname "$0")/.." && pwd)/plugins/core/skills"
MAP="$SKILLS/map-codebase"
UPDATE="$SKILLS/update-codebase-docs"
RULES="$SKILLS/_shared/writing-rules.md"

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
has "$RULES" "Only write facts you verified"
has "$RULES" "Never assume"
has "$RULES" "AskUserQuestion"
! grep -qiF "open question" "$MAP"/*.md "$UPDATE"/*.md || fail "questions must be asked, not listed"
# An agent that cannot ask returns a Question block and stops, so every skill also works as a subagent.
for word in "Question block" "options" "evidence" "recommend" "stop"; do
  has "$RULES" "$word"
done

# Facts any exploring agent finds reach ai-workspace/context/: a portable rule and a Claude Code hook on Agent.
ROOT="$(cd "$SKILLS/../../.." && pwd)"
has "$ROOT/instructions/base/general.md" "update-codebase-docs"
HOOKS="$ROOT/plugins/core/hooks/hooks.json"
for word in "PostToolUse" "\"matcher\": \"Agent\"" "additionalContext" "update-codebase-docs" "ai-workspace/context/README.md"; do
  has "$HOOKS" "$word"
done
python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$HOOKS" || fail "$HOOKS is not valid JSON"

# The agreed ai-workspace/context/ structure.
for path in README.md modules/ flows/ reuse.md change-maps.md glossary.md decisions/; do
  path="ai-workspace/context/$path"
  has "$MAP/structure.md" "$path"
done

echo PASS
