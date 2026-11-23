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

# Uses maintain-context when installed: to build the context docs when they are missing and to record
# new facts. Without it, it plans without docs and lists the facts in its report.
has "$SKILL" "the maintain-context skill is installed"
has "$SKILL" "Otherwise list them in your final report"

# No assumptions; the user decides what the decision rules put on the ask list, asked with the
# question tool even when there is one option.
has "$SKILL" "Never assume"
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

# The mode sets how much plan the change needs.
for mode in feature bugfix refactor config docs; do
  has "$SKILL" "\`$mode\`"
done
has "$SKILL" "Ask the user to confirm the mode"
has "$TEMPLATE" "Mode: feature | bugfix | refactor | config | docs"
# Investigation tables, so reuse and placement are decided from evidence.
for table in "Reusable code found" "Where new code goes" "Types to extend"; do
  has "$TEMPLATE" "$table"
done
# Steps are vertical slices with their dependencies and their own rollback; risks are a table.
has "$SKILL" "vertical slice"
has "$TEMPLATE" "Depends on:"
has "$TEMPLATE" "Rollback:"
has "$TEMPLATE" "| Risk | Likelihood | Impact | Mitigation | Rollback |"
# A finished change's plan is closed out by maintain-context.
has "$TEMPLATE" "done on YYYY-MM-DD"


# Review fixes (PR #25): no reference to a decision-rules file that no longer exists.
! grep -qF "decision rules' ask list" "$SKILL" || fail "plan-change points at a decision-rules list that is not in the skill"
has "$SKILL" "\"Ask first, decide little\" bullet"

# PR #25 review: recording facts runs only the context-writing steps of maintain-context.
has "$SKILL" "follow only its steps 1-4 and 6"

# PR #25 review 4: Steps are checkboxes so implement-change can tick them.
has "$TEMPLATE" "- [ ] 1. Add the tests"

# #28: a bug is reproduced before its cause is named.
has "$SKILL" "A symptom is not a cause"
# #29: the reproduction is never skipped silently, and the plan says where it ran.
! grep -qF "where you can" "$SKILL" || fail "plan-change still lets a reproduction be skipped where it cannot run"
has "$SKILL" "if it cannot run here"
has "$TEMPLATE" "where the reproduction ran"

# #28: a size next to the mode, proposed with its reason; quick is one plan and one approval.
has "$SKILL" "## Sizes"
has "$SKILL" "| \`quick\` | The change touches"
has "$SKILL" "| \`full\` | Anything else |"
has "$SKILL" "Ask the user to confirm the mode and the size"
has "$SKILL" "with its reason"
has "$SKILL" "touches one or two files, has no open product or design decision and needs no new dependency"
has "$SKILL" "approve them and the plan in one ask"
has "$SKILL" "in \`quick\`, list them first and approve them with the approach in one ask"
has "$SKILL" "Whenever a quick criterion fails or the root cause is not verified, at the start or during the investigation"
has "$SKILL" "(a decision is open, or the change spreads"
# Review S734: step 4's separate asks apply to full only.
has "$SKILL" "In \`full\`, ask them to confirm the split"
has "$SKILL" "In \`full\`, ask the user to approve this section"
# The switch is not automatic: the user decides (user, 2026-11-23, Q627).
has "$SKILL" "tell the user which one, recommend \`full\` and ask; the user decides"
has "$SKILL" "Quick drops sections and gates, never a Rule"
has "$SKILL" "In both sizes, reproduce a bug before naming its cause"
has "$TEMPLATE" "Size: quick | full"
grep -F "A \`quick\` plan keeps only" "$TEMPLATE" | grep -qF "Existing behaviour to protect" \
  || fail "template must name the sections a quick plan keeps, including Existing behaviour to protect"
echo PASS
