#!/usr/bin/env bash
# Checks the review-change skill and its reviewer subagent meet their agreed requirements.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/plugins/core/skills/review-change"
SKILL="$DIR/SKILL.md"
AGENT="$ROOT/plugins/core/agents/review-change-reviewer.md"
RULES="$ROOT/plugins/core/skills/implement-change/code-rules.md"

fail() { echo "FAIL: $1"; exit 1; }
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }
line() { grep -nF -- "$2" "$1" | head -1 | cut -d: -f1; }
before() { has "$1" "$2"; has "$1" "$3"; [ "$(line "$1" "$2")" -lt "$(line "$1" "$3")" ] || fail "$1: '$2' must come before '$3'"; }

[ -f "$SKILL" ] || fail "missing $SKILL"
has "$SKILL" "name: review-change"
has "$SKILL" "description: "
# Every relative markdown link must resolve.
for link in $(grep -o '](\.\{0,2\}[^)#:]*\.md)' "$SKILL" | sed 's/^](//; s/)$//'); do
  [ -f "$DIR/$link" ] || fail "$SKILL links to missing $link"
done

# Model-invocable.
! grep -qF "disable-model-invocation" "$SKILL" || fail "skill must be model-invocable"

# No assumptions: ask with the question tool and wait.
has "$SKILL" "(../update-codebase-docs/writing-rules.md)"
has "$SKILL" "Never make a decision yourself"
has "$SKILL" "AskUserQuestion"

# Scope: the branch since main plus uncommitted and untracked changes, and the plan if there is one.
has "$SKILL" "git merge-base"
has "$SKILL" "untracked"
has "$SKILL" "plans/<slug>.md"
has "$SKILL" "(../plan-change/SKILL.md)"

# One rulebook: the review checks the same code rules implement-change follows.
has "$SKILL" "(../implement-change/code-rules.md)"
has "$RULES" "early return"
has "$RULES" "deepens"
has "$RULES" "more than 2 levels"
has "$RULES" "returns a value"
has "$RULES" "named like a query"
has "$RULES" "one caller"
has "$RULES" "Never swallow an error"
! grep -qiF "result type" "$RULES" "$SKILL" "$AGENT" || fail "Result types were not agreed"

# An independent reviewer subagent that cannot edit.
[ -f "$AGENT" ] || fail "missing $AGENT"
has "$AGENT" "name: review-change-reviewer"
has "$SKILL" "(../../agents/review-change-reviewer.md)"
grep -qE '^disallowedTools:.*\bEdit\b' "$AGENT" || fail "reviewer must not have Edit"
grep -qE '^disallowedTools:.*\bWrite\b' "$AGENT" || fail "reviewer must not have Write"
has "$AGENT" "code-rules.md"
has "$AGENT" "Review only changed lines"
has "$AGENT" "linter or formatter"
has "$AGENT" "Verify each finding"

# Tags, with a before/after for every Blocker.
for tag in "[Blocker]" "[Suggestion]" "[Question]" "[Nit]"; do
  has "$AGENT" "$tag"
  has "$SKILL" "$tag"
done
has "$AGENT" "Before/After"

# Verdict follows from the tags; size is checked.
has "$SKILL" "REQUEST_CHANGES"
has "$SKILL" "COMMENT"
has "$SKILL" "APPROVE"
has "$SKILL" "400"

# Order: scope, review, verdict, report.
before "$SKILL" "**Find the changes.**" "**Review.**"
before "$SKILL" "**Review.**" "**Decide the verdict.**"
before "$SKILL" "**Decide the verdict.**" "**Report.**"

# Report only, in the chat; nothing written, fixed or committed.
has "$SKILL" "in the chat"
has "$SKILL" "Do not write a file"
has "$SKILL" "Do not change code"
has "$SKILL" "Do not commit"

# Listed in the README, with what Copilot users copy.
has "$ROOT/README.md" "review-change"
has "$ROOT/README.md" "agents/review-change-reviewer.md"

echo PASS
