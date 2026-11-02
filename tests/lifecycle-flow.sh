#!/usr/bin/env bash
# Checks the five skills each work alone yet chain in order: each names the next step in plain text,
# no skill counts rounds, and
# maintain-context runs before any commit.
set -euo pipefail

SKILLS="$(cd "$(dirname "$0")/.." && pwd)/plugins/core/skills"

fail() { echo "FAIL: $1"; exit 1; }
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }

# Every skill names its next step in plain text, as a suggestion, never as a requirement.
for pair in "plan-change:implement-change" "implement-change:verify-change" "verify-change:review-change" \
            "review-change:maintain-context" "maintain-context:the user commits"; do
  skill="${pair%%:*}"
  next="${pair#*:}"
  has "$SKILLS/$skill/SKILL.md" "Next: $next"
done

# No round counting and no loop limit: each skill reports and stops, and the user runs the next one.
! grep -rnE 'At most 2|2 rounds|3 rounds|three rounds|feedback round|feedback items?|The loop|Outside a loop' "$SKILLS" \
  || fail "a skill still counts rounds or names feedback items"
! grep -rnE 'round-<N>|test-plan|verification\.md|review\.md|screenshots/' "$SKILLS" \
  || fail "a skill still writes per-round report files"
for skill in verify-change review-change; do
  has "$SKILLS/$skill/SKILL.md" "Do not start another skill yourself"
done
has "$SKILLS/review-change/SKILL.md" "never means approval"
has "$SKILLS/verify-change/SKILL.md" "never as successful verification"
# Code changes after the plan is done go in addenda; a plan with open steps is re-planned.
has "$SKILLS/implement-change/SKILL.md" "## Addenda"
has "$SKILLS/implement-change/SKILL.md" "addendum-<N>.md"
has "$SKILLS/implement-change/SKILL.md" "every step in \`plan.md\` is ticked"

# maintain-context runs before any commit, by the agent's judgement of when, and says so itself.
has "$SKILLS/maintain-context/SKILL.md" "before any commit"
has "$SKILLS/maintain-context/SKILL.md" "the agent decides when"

# implement-change works without a plan from plan-change: it asks and records the answers.
has "$SKILLS/implement-change/SKILL.md" "If there is no \`plan.md\`"
has "$SKILLS/implement-change/SKILL.md" "Ask the user for the change"
has "$SKILLS/implement-change/SKILL.md" "Existing behaviour to protect"


# PR #25 review 4: the approved plan describes the shipped behaviour, with no rounds.
! grep -nE '2 rounds|at most 2|round-<N>|feedback round|no round|a round' \
  "$SKILLS/../../../ai-workspace/changes/five-lifecycle-skills/plan.md" \
  || fail "five-lifecycle-skills/plan.md still describes rounds"
echo PASS
