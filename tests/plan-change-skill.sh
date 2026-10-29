#!/usr/bin/env bash
# Checks the plan-change skill meets its agreed requirements.
set -euo pipefail

DIR="$(cd "$(dirname "$0")/.." && pwd)/plugins/core/skills/plan-change"
SKILL="$DIR/SKILL.md"
TEMPLATE="$DIR/plan-template.md"

fail() { echo "FAIL: $1"; exit 1; }
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }
line() { grep -nF -- "$2" "$1" | head -1 | cut -d: -f1; }
before() { has "$1" "$2"; has "$1" "$3"; [ "$(line "$1" "$2")" -lt "$(line "$1" "$3")" ] || fail "$1: '$2' must come before '$3'"; }

[ -f "$SKILL" ] || fail "missing $SKILL"
has "$SKILL" "name: plan-change"
has "$SKILL" "description: "
# Every relative markdown link must resolve.
for link in $(grep -o '](\.\{0,2\}[^)#:]*\.md)' "$SKILL" | sed 's/^](//; s/)$//'); do
  [ -f "$DIR/$link" ] || fail "$SKILL links to missing $link"
done

# Model-invocable.
! grep -qF "disable-model-invocation" "$SKILL" || fail "skill must be model-invocable"

# Uses the docs skills when installed: map-codebase when docs/ is missing, update-codebase-docs for new
# facts. Without them, it plans without docs and lists the facts in its report.
has "$SKILL" "the map-codebase skill is installed"
has "$SKILL" "the update-codebase-docs skill is installed"
has "$SKILL" "Otherwise list them in your final report"

# No assumptions; the user decides what the decision rules put on the ask list, asked with the
# question tool even when there is one option.
has "$SKILL" "(../_shared/writing-rules.md)"
has "$SKILL" "(../_shared/decisions.md)"
has "$SKILL" "even when there is only one option"
has "$SKILL" "AskUserQuestion"
! grep -qiF "open question" "$SKILL" "$TEMPLATE" || fail "questions must be asked, not listed"

# Writes the plan to plans/<slug>.md from the template, and stops at the approved plan.
has "$SKILL" "plan.md"
# Creates the change folder, asking for the ticket ID.
has "$SKILL" "ticket ID"
has "$SKILL" "(plan-template.md)"
has "$SKILL" "Do not implement"
has "$SKILL" "Do not commit"

# The plan covers what makes a plan good.
for section in "## Problem" "## Done when" "## Out of scope" "## Decisions" "## Context" \
               "## Steps" "## Risks and rollback" "## Stop and re-plan if"; do
  has "$TEMPLATE" "$section"
done

# BDD feeding TDD: user stories with Given/When/Then scenarios, each one a failing test.
has "$TEMPLATE" "As a <role>, I can <capability>, so that <benefit>."
for word in "Given " "When " "Then "; do has "$TEMPLATE" "$word"; done
# Regression safety net: tests that pass on today's code, and tests that the change updates.
has "$TEMPLATE" "### Existing behaviour to protect"
has "$TEMPLATE" "### Existing tests to update"
has "$SKILL" "passes on today's code"
# Stories and tests are approved before any code change is discussed.
has "$SKILL" "Do not discuss code changes until the user approves"
before "$SKILL" "**Write the stories and tests.**" "**Choose the direction.**"
before "$TEMPLATE" "## User stories and tests" "## Steps"
# Refactoring only after existing behaviour is protected and the new tests are written.
has "$SKILL" "Always plan to refactor only after"

echo PASS
