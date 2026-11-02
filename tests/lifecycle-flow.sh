#!/usr/bin/env bash
# Checks the five skills each work alone yet chain in order: each names the next step in plain text,
# the 2-round loop applies only when the loop's skills are all available and run as a loop, and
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

# The loop: implement, verify and review state the limit, and only when all three run as a loop.
! grep -rnE '3 rounds|three rounds|3 feedback|three feedback' "$SKILLS" || fail "a skill still allows 3 rounds"
for skill in implement-change verify-change review-change; do
  file="$SKILLS/$skill/SKILL.md"
  has "$file" "only when implement-change, verify-change and review-change are all available and run as a loop"
  has "$file" "At most 2 rounds"
  has "$file" "hand it to the user"
  has "$file" "Outside a loop"
  has "$file" "never means approval"
done
# Failures go back to implement-change as feedback items.
has "$SKILLS/verify-change/SKILL.md" "as feedback items"
has "$SKILLS/review-change/SKILL.md" "feedback items"
has "$SKILLS/implement-change/SKILL.md" "## Feedback items"

# maintain-context runs before any commit, by the agent's judgement of when, and says so itself.
has "$SKILLS/maintain-context/SKILL.md" "before any commit"
has "$SKILLS/maintain-context/SKILL.md" "the agent decides when"

# implement-change works without a plan from plan-change: it asks and records the answers.
has "$SKILLS/implement-change/SKILL.md" "no approved plan.md"
has "$SKILLS/implement-change/SKILL.md" "Ask the user for the change"
has "$SKILLS/implement-change/SKILL.md" "Existing behaviour to protect"

echo PASS
