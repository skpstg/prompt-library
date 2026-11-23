#!/usr/bin/env bash
# Checks the review-change skill and its reviewer instructions meet their agreed requirements.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/plugins/core/skills/review-change"
SKILL="$DIR/SKILL.md"
REVIEWER="$DIR/reviewer.md"
RULES="$DIR/code-rules.md"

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

# No assumptions: follow the decision rules; ask with the question tool and wait.
has "$SKILL" "Never assume"
has "$SKILL" "AskUserQuestion"

# Scope: the branch since main plus uncommitted and untracked changes, and the plan if there is one.
has "$SKILL" "git merge-base"
has "$SKILL" "untracked"
has "$SKILL" "plan.md"
has "$SKILL" "plan-change"

# One rulebook: the review checks the same code rules implement-change follows.
has "$SKILL" "(code-rules.md)"
has "$SKILL" "(completion-evidence.md)"
has "$RULES" "early return"
has "$RULES" "deepens"
has "$RULES" "more than 2 levels"
has "$RULES" "returns a value"
has "$RULES" "named like a query"
has "$RULES" "one caller"
has "$RULES" "Never swallow an error"
! grep -qiF "result type" "$RULES" "$SKILL" "$REVIEWER" || fail "Result types were not agreed"

# An independent reviewer subagent, briefed from a file in the skill folder; no custom subagent.
[ -f "$REVIEWER" ] || fail "missing $REVIEWER"
has "$SKILL" "(reviewer.md)"
has "$SKILL" "full text of"
has "$REVIEWER" "Do not change any file"
has "$REVIEWER" "code rules you were given"
has "$REVIEWER" "Review only changed lines"
has "$REVIEWER" "linter or formatter"
has "$REVIEWER" "Verify each finding"

# Correctness is a procedure: a fixed edge-case list, every caller checked, and the trace reported.
has "$REVIEWER" "null or missing, empty, one item, boundary values"
has "$REVIEWER" "including callers the diff does not touch"
! grep -qF "for context only" "$REVIEWER" || fail "callers must be checked, not read for context only"
has "$REVIEWER" "the wrong result"
for field in "Traced:" "Callers checked:"; do
  has "$REVIEWER" "$field"
  has "$SKILL" "$field"
done

# Tags, with a before/after for every Blocker.
for tag in "[Blocker]" "[Suggestion]" "[Question]" "[Nit]"; do
  has "$REVIEWER" "$tag"
  has "$SKILL" "$tag"
done
has "$REVIEWER" "Before/After"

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
! grep -qE 'round-<N>|review\.md' "$SKILL" || fail "review-change must write no report file"
has "$SKILL" "Write no file"
has "$SKILL" "Do not change code"
has "$SKILL" "Do not commit"

# New code rules, each with a good and a bad example.
for rule in "Reuse" "Security" "Accessibility" "Resource cleanup" "States and types"; do
  has "$RULES" "$rule"
done
has "$RULES" "## Examples"
[ "$(grep -c '^Bad:' "$RULES")" -ge 20 ] || fail "$RULES needs a Bad: example for every rule"
[ "$(grep -c '^Good:' "$RULES")" -ge 20 ] || fail "$RULES needs a Good: example for every rule"
# The report has a row per rule, and the reviewer follows do/don't guidance.
has "$SKILL" "| Rule | Result | Where |"
has "$REVIEWER" "## Do and don't"
# Only objective failures block; subjective points never do, so reviews end.
has "$SKILL" "## When a review ends"
has "$REVIEWER" "Only these are a \`[Blocker]\`"
has "$REVIEWER" "never a \`[Blocker]\`"
has "$SKILL" "Re-review after the fixes"
has "$SKILL" "raise nothing new on code the fixes did not touch"
has "$SKILL" "no GitHub issues"
# A subagent only where the harness has one.
has "$SKILL" "where the harness has one"
has "$SKILL" "main agent (not independent)"

# Scope is what the user names: a commit, a branch, or the uncommitted changes.
has "$SKILL" "a commit id"
has "$SKILL" "a branch name"
has "$SKILL" "uncommitted changes"
has "$SKILL" "Do not start another skill yourself"

# Listed in the README.
has "$ROOT/README.md" "review-change"
! grep -qF "review-change-reviewer" "$ROOT/README.md" || fail "README must not mention the removed subagent"

# Review fix: the reviewer subagent is sent the completion-evidence rules it is told to follow.
has "$SKILL" "and of the [completion-evidence rules](completion-evidence.md)"


# Review fixes (PR #25): same base as implement-change; ai-workspace/ is not code under review.
has "$SKILL" "Base commit:"
has "$SKILL" "':!ai-workspace'"
has "$REVIEWER" "':!ai-workspace'"
! grep -qF "Covers:" "$SKILL" "$REVIEWER" || fail "the report must not carry a covers line"

# PR #25 review: the reviewer has a slot for a Question block.
has "$REVIEWER" "Question block"
has "$SKILL" "Question block"
for skill in review-change; do has "$ROOT/plugins/core/skills/$skill/completion-evidence.md" "mark the plan-dependent review work \`not-applicable\`"; done
# #29 N13: the verdict reads user-run evidence as the shared completion-evidence copy says.
has "$ROOT/plugins/core/skills/review-change/completion-evidence.md" "recorded \`user-run\` or other-environment evidence"

# PR #25 review 4: the default scope starts at the newest addendum's base commit.
has "$SKILL" "newest \`addendum-<N>.md\`"

# PR #25 review 5: scope documents (plan and addenda), tests are run, git runs from the repo root.
has "$SKILL" "scope documents"
has "$SKILL" "highest N, as a number"
has "$SKILL" "Run every git command from the repo root."
has "$SKILL" "count a binary file as 0 lines"
has "$SKILL" "git show <id>"
has "$REVIEWER" "scope documents"
has "$REVIEWER" "Tests\` of each addendum"
has "$REVIEWER" "Run each scenario's test"
has "$REVIEWER" "git commands from the repo root"

# PR #25 review 6: a reviewer that returns a Question block gets the user's answer; reviewer.md refers
# to the rules it was sent, not to a link that does not resolve in a subagent.
has "$SKILL" "If the reviewer returns a Question block"
has "$REVIEWER" "completion-evidence rules you were given"
! grep -qF "(completion-evidence.md)" "$REVIEWER" || fail "reviewer.md links to a file the subagent was not sent"
has "$RULES" "a reviewer only reports it"
# #40 protect: tests that did not run stay Not checked and required, which is never an approval;
# running tests changes no file.
has "$REVIEWER" "under Not checked as \`required\`"
has "$SKILL" "required work was not checked"
has "$REVIEWER" "Running tests is not changing a file"
# #40 R1: before running the scenario tests the reviewer checks they can run here; never a silent skip.
has "$REVIEWER" "check they can run here"
has "$REVIEWER" "never skip them silently"
has "$REVIEWER" "say what is missing"
# #40 R2: the three options of #29, offered through a Question block because a reviewer cannot ask.
for text in "in a Question block that asks the user to choose" "\`ai-workspace/context/environments.md\`" \
            "ask every time" "never production" "pastes the output" "or stop"; do
  has "$REVIEWER" "$text"
done
# #40 R3: where each test ran is recorded by the reviewer and reported by the skill.
has "$REVIEWER" "Record where each test ran: here, \`user-run\` or the environment named, with the exact commands"
grep -F "Requirements checked:" "$REVIEWER" | grep -qF "where it ran" || fail "$REVIEWER: Requirements checked must say where it ran"
grep -F "Requirements checked:" "$SKILL" | grep -qF "where it ran" || fail "$SKILL: Requirements checked must say where it ran"
# #40 R4: when the user stops, the scenarios stay Not checked; only what ran, with output, counts.
has "$REVIEWER" "or stop, and you list the scenarios under Not checked as \`required\`"
has "$REVIEWER" "What nobody ran is not checked"
has "$REVIEWER" "a statement with no output is not evidence"
! grep -qF "If you cannot run them, list" "$REVIEWER" || fail "$REVIEWER still offers no way to get the tests run"
echo PASS
