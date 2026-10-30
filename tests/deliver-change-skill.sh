#!/usr/bin/env bash
# Checks the deliver-change skill meets its agreed requirements.
set -euo pipefail

DIR="$(cd "$(dirname "$0")/.." && pwd)/plugins/core/skills/deliver-change"
SKILL="$DIR/SKILL.md"

fail() { echo "FAIL: $1"; exit 1; }
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }
line() { grep -nF -- "$2" "$1" | head -1 | cut -d: -f1; }
before() { has "$1" "$2"; has "$1" "$3"; [ "$(line "$1" "$2")" -lt "$(line "$1" "$3")" ] || fail "$1: '$2' must come before '$3'"; }

[ -f "$SKILL" ] || fail "missing $SKILL"
has "$SKILL" "name: deliver-change"
has "$SKILL" "description: "
# Every relative markdown link must resolve.
for link in $(grep -o '](\.\{0,2\}[^)#:]*\.md)' "$SKILL" | sed 's/^](//; s/)$//'); do
  [ -f "$DIR/$link" ] || fail "$SKILL links to missing $link"
done

# Model-invocable.
! grep -qF "disable-model-invocation" "$SKILL" || fail "skill must be model-invocable"

# No assumptions: follow the decision rules; ask with the question tool and wait.
has "$SKILL" "(../_shared/writing-rules.md)"
has "$SKILL" "(../_shared/decisions.md)"
has "$SKILL" "AskUserQuestion"

# Starts only from an approved plan and, for a web app change, an approved test plan.
has "$SKILL" "approved on"
has "$SKILL" "(../plan-change/SKILL.md)"
has "$SKILL" "test-plan.md"

# Runs the existing skills in order, so they must be installed with it.
has "$SKILL" "(../implement-change/SKILL.md)"
has "$SKILL" "(../verify-change/SKILL.md)"
has "$SKILL" "(../review-change/SKILL.md)"
before "$SKILL" "**Implement.**" "**Verify.**"
before "$SKILL" "**Verify.**" "**Review.**"

# Feedback goes back to the implementer, then the whole test plan and the review run again.
has "$SKILL" "feedback item"
has "$SKILL" "whole approved test plan"
# Only Blockers are fixed without the user.
for tag in "[Blocker]" "[Question]" "[Suggestion]" "[Nit]"; do has "$SKILL" "$tag"; done

# One shared limit, then the user.
has "$SKILL" "3 rounds"
has "$SKILL" "verifier or the reviewer"

# A change no web page reaches skips browser verification and says why.
has "$SKILL" "not applicable"

# The background version, and how the session resumes it after a question.
has "$SKILL" "/core:deliver-change-bg"
has "$SKILL" "relaunch"
has "$SKILL" "## Decisions"

# Records the outcome in the plan and never commits.
has "$SKILL" "delivery-log.md"
has "$SKILL" "Do not commit"
# The background run puts each round's conventionChoices where the foreground run does.
has "$SKILL" "conventionChoices"
has "$SKILL" "\"Conventions followed\" line"

# #19 completion is evidence-backed in both delivery paths.
has "$SKILL" "(../_shared/completion-evidence.md)"
has "$SKILL" "**Completion gate.**"
for status in "awaiting-user" "blocked" "failed" "passed"; do has "$SKILL" "$status"; done
! grep -qF "and unanswered [Question]" "$SKILL" || fail "an unanswered Question must prevent success"
has "$SKILL" "resolution"
has "$SKILL" "revision"

echo PASS
