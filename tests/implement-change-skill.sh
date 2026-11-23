#!/usr/bin/env bash
# Checks the implement-change skill meets its agreed requirements.
set -euo pipefail

DIR="$(cd "$(dirname "$0")/.." && pwd)/plugins/core/skills/implement-change"
SKILL="$DIR/SKILL.md"
RULES="$DIR/code-rules.md"

fail() { echo "FAIL: $1"; exit 1; }
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }
line() { grep -nF -- "$2" "$1" | head -1 | cut -d: -f1; }
before() { has "$1" "$2"; has "$1" "$3"; [ "$(line "$1" "$2")" -lt "$(line "$1" "$3")" ] || fail "$1: '$2' must come before '$3'"; }

[ -f "$SKILL" ] || fail "missing $SKILL"
has "$SKILL" "name: implement-change"
has "$SKILL" "description: "
# Every relative markdown link must resolve.
for link in $(grep -o '](\.\{0,2\}[^)#:]*\.md)' "$SKILL" | sed 's/^](//; s/)$//'); do
  [ -f "$DIR/$link" ] || fail "$SKILL links to missing $link"
done

# Model-invocable.
! grep -qF "disable-model-invocation" "$SKILL" || fail "skill must be model-invocable"

# Starts only from an approved plan made by plan-change.
has "$SKILL" "plan-change"
has "$SKILL" "plan.md"
has "$SKILL" "approved on"

# No assumptions: keep going while the plan or a convention answers a choice, otherwise follow the
# decision rules and ask with the question tool.
has "$SKILL" "Never assume"
has "$SKILL" "AskUserQuestion"
! grep -qiF "open question" "$SKILL" "$RULES" || fail "questions must be asked, not listed"

# Re-plan in place: ask, then record the answer in the plan.
has "$SKILL" "Stop and re-plan if"
has "$SKILL" "## Decisions"
has "$SKILL" "Update the plan"

# Test order: protect existing behaviour, then new failing tests, then code, then refactor.
before "$SKILL" "**Protect existing behaviour.**" "**Add the new tests.**"
before "$SKILL" "**Add the new tests.**" "**Change the code.**"
before "$SKILL" "**Change the code.**" "**Refactor.**"
has "$SKILL" "Fails today because"
has "$SKILL" "Never edit, skip or loosen a test"

# Changes after the plan is done go in an addendum; each is reproduced in a test before the fix.
has "$SKILL" "## Addenda"
before "$SKILL" "reproduces it and see it fail" "Then fix the code"
has "$SKILL" "[Re-plan](#re-plan)"

# Every line follows checkable code rules.
has "$SKILL" "(code-rules.md)"
has "$SKILL" "(completion-evidence.md)"
for rule in "maps to a plan or addendum step" "nearest existing convention" "without \"and\"" \
            "named constant" "entry point" "empty \`catch\`" "has a caller" \
            "commented-out code" "new dependency"; do
  has "$RULES" "$rule"
done

# Runs every static check and test the repo has before handing back.
has "$SKILL" "every static check and test the repo has"

# The report names each choice taken from a convention, with the file followed, so the user can overrule it.
has "$SKILL" "Conventions followed"
has "$SKILL" "one line per"
has "$SKILL" "convention followed, with the file you followed"

# The user commits.
has "$SKILL" "Do not commit"

# Progress is visible: each plan step is ticked when its tests pass.
has "$SKILL" "tick the step"
# Regressions are checked once, after the last step, not after every step.
! grep -qF "and the tests from step" "$SKILL" || fail "protect-existing tests must not re-run after every step"
has "$SKILL" "Only after the last step"
# Order at the end: self-review, then every check, then the report.
before "$SKILL" "**Self-review.**" "**Check everything.**"
before "$SKILL" "**Check everything.**" "**Report:**"
has "$SKILL" "one pass"
# Unit and integration tests only; browser checks belong to verify-change.
has "$SKILL" "unit and integration tests only"
has "$SKILL" "verify-change"
# A failure in the final run is fixed here and needs no addendum.
has "$SKILL" "it needs no addendum"
# #29: a check that cannot run here is never skipped silently, and the report says where each ran.
has "$SKILL" "A check or test nobody ran"
has "$SKILL" "where it ran and who ran it"
# No tiered gates: every check runs.
! grep -qiE 'strict|light' "$SKILL" || fail "no tiered quality gates"
# New code rules apply to implementation too.
for rule in "Reuse" "Security" "Accessibility" "Resource cleanup" "States and types"; do
  has "$RULES" "$rule"
done

# Review fixes: self-review sees untracked files, finished plans are reusable, and one rule for accepted failures.
has "$SKILL" "git ls-files --others --exclude-standard"
has "$RULES" "git ls-files --others --exclude-standard"
has "$SKILL" "or \`done on <YYYY-MM-DD>\`"
has "$SKILL" "recorded in the plan's \`## Decisions\`"


# Review fixes (PR #25): the change under review excludes ai-workspace/, the base is recorded in the plan,
# a missing plan gets its Steps from the code and the user's choice, and later changes go in addenda.
has "$SKILL" "':!ai-workspace'"
has "$RULES" "':!ai-workspace'"
has "$SKILL" "Base commit:"
has "$SKILL" "keep it"
has "$SKILL" "ask the user to choose the approach"
has "$SKILL" "addendum-<N>.md"
has "$SKILL" "Reason: <qa feedback | review feedback | change of direction | other: say what>"
has "$RULES" "plan or addendum step"

# PR #25 review: a new Base commit needs a clean tree.
has "$SKILL" "ask the user to commit or stash"

# PR #25 review 4: base commit is written on a clean tree too; a no-plan plan.md gets its header
# lines; an addendum has its own base commit and stops when its reproducing test passes.
! grep -qF "and wait, then write" "$SKILL" || fail "Base commit is written only when the tree is dirty"
has "$SKILL" "Then write \`Base commit:"
has "$SKILL" "Start it with a \`# <title>\` line"
has "$SKILL" "Base commit: <written when the addendum starts>"
has "$SKILL" "its Base commit line"
has "$SKILL" "If it passes, stop and ask the user"

# PR #25 review 5: an addendum starts on the uncommitted work it follows, may update stale tests, and
# every git command runs from the repo root.
has "$SKILL" "copy the newest earlier Base commit"
has "$SKILL" "highest N, as a number"
has "$SKILL" "## Existing tests to update"
has "$SKILL" "or its addendum lists"
has "$SKILL" "Run every git command from the repo root."
# The code rules take the diff they are given, so they fit a review of a commit or a branch too.
has "$RULES" "git diff <base> [<head>]"
! grep -qF "git diff <base commit>" "$RULES" || fail "code-rules.md must not fix the head to the working tree"

# PR #25 review 6: a draft plan is shown for approval, never replaced; a created plan has checkbox Steps;
# the code rules say who fixes a failing line (the author), so a reviewer is never told to edit.
! grep -qF "If there is no approved plan.md" "$SKILL" || fail "a draft plan must not match the no-plan bullet"
has "$SKILL" "If there is no \`plan.md\`"
has "$SKILL" "Write the Steps as \`- [ ] <file: symbol, and the tests it needs>\` items"
has "$RULES" "a reviewer only reports it"
! grep -qF "If a rule fails, fix the line" "$RULES" || fail "code-rules.md tells a reviewer to fix lines"
# #28: the plan written when there is none is a quick plan.
has "$SKILL" "\`Size: quick\`"
# Review S734: that quick plan has the short Context plan-change's template keeps for quick.
has "$SKILL" "\`## Context\` (the code involved and every other place the same rule lives)"
echo PASS
