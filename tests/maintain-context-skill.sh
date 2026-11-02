#!/usr/bin/env bash
# Checks the maintain-context skill meets its agreed requirements.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/plugins/core/skills/maintain-context"
SKILL="$DIR/SKILL.md"
AGENTS_GUIDE="$DIR/agents-md.md"

fail() { echo "FAIL: $1"; exit 1; }
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }

[ -f "$SKILL" ] || fail "missing $SKILL"
has "$SKILL" "name: maintain-context"
has "$SKILL" "description: "
for link in "(structure.md)" "(agents-md.md)"; do
  has "$SKILL" "$link"
done
# Every relative markdown link must resolve.
for link in $(grep -o '](\.\{0,2\}[^)#:]*\.md)' "$SKILL" | sed 's/^](//; s/)$//'); do
  [ -f "$DIR/$link" ] || fail "$SKILL links to missing $link"
done
! grep -qF "disable-model-invocation" "$SKILL" || fail "skill must be model-invocable"
! grep -qiF "open question" "$SKILL" "$DIR"/*.md || fail "questions must be asked, not listed"

# One skill makes the context correct: it creates or edits files, as the facts need. It never asks
# which flows to cover and needs no subagent.
has "$SKILL" "new file or an existing one"
! grep -qiE 'which flows|never create a file|Delegate' "$SKILL" || fail "maintain-context neither asks which flows, nor forbids new files, nor delegates"
# Certain facts only, from the code, not from the plan or the reports. The doc-writing guidance that
# only this skill needs lives in the skill itself.
has "$SKILL" "Only write facts you verified in this session"
has "$SKILL" "someone new to the repo would get it wrong"
has "$SKILL" "One fact, one home"
has "$SKILL" "Never a line number"
has "$SKILL" "Verify every fact against the code"
# After a change, start from the change folder's reports.
has "$SKILL" "plan.md"
has "$SKILL" "addendum-<N>.md"
has "$SKILL" "Start from the change folder"
# Checks: cited paths exist, every link resolves, the README index lists every doc.
has "$SKILL" "every path and symbol you cited exists"
has "$SKILL" "every link"
has "$SKILL" "README index"
# Closes out the change folder.
has "$SKILL" "done on"
has "$SKILL" "plan and addenda"

# The agreed ai-workspace/context/ structure.
for path in README.md modules/ flows/ reuse.md change-maps.md glossary.md decisions/; do
  has "$DIR/structure.md" "ai-workspace/context/$path"
done

# AGENTS.md: created when missing, kept short, the four rules present, Claude Code pointed at it.
[ -f "$AGENTS_GUIDE" ] || fail "missing $AGENTS_GUIDE"
has "$SKILL" "AGENTS.md"
has "$SKILL" "under 200 lines"
has "$SKILL" "@AGENTS.md"
for rule in "Minimal responses — Fewest words needed. No fluff." \
            "Update context in same session as code changes." \
            "Never assume — If unsure, ask. Decide only what the approved plan or existing codebase conventions settle; ask about everything else." \
            "Human-readable artifacts — All generated files (code, docs, reports, plans, handoffs) must be clear, well-structured, and comprehensible to humans. No machine-optimized or opaque formats."; do
  has "$AGENTS_GUIDE" "$rule"
done
has "$AGENTS_GUIDE" "concrete enough to verify"
has "$AGENTS_GUIDE" "Move detail"
has "$AGENTS_GUIDE" "directly only when no"

# Path-blocking settings: Claude Code and OpenCode only, built from the repo's .gitignore, approved
# by the user first; never lockfiles or the agent's credentials folder; other harnesses are listed.
for text in "permissions.deny" ".claude/settings.json" "opencode.json" ".gitignore" "lockfiles" \
            "ai-workspace/local/" "Show the user the deny list" ".env" "key and certificate files"; do
  has "$AGENTS_GUIDE" "$text"
done
has "$SKILL" "Other harnesses"


# Review fixes (PR #25): done is the user's call, and the size rule has no stray capital.
has "$SKILL" "Ask the user whether the change is done"
! grep -qF "longer, Move" "$AGENTS_GUIDE" || fail "agents-md.md has a stray capital in the size rule"

# PR #25 review: deny entries have no negation, so .env files are listed by exact path.
has "$AGENTS_GUIDE" "exact path"
echo PASS
