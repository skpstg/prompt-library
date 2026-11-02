#!/usr/bin/env bash
# Checks the verify-change skill meets its agreed requirements.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/plugins/core/skills/verify-change"
SKILL="$DIR/SKILL.md"
TEMPLATE="$DIR/test-plan-template.md"

fail() { echo "FAIL: $1"; exit 1; }
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }
line() { grep -nF -- "$2" "$1" | head -1 | cut -d: -f1; }
before() { has "$1" "$2"; has "$1" "$3"; [ "$(line "$1" "$2")" -lt "$(line "$1" "$3")" ] || fail "$1: '$2' must come before '$3'"; }

[ -f "$SKILL" ] || fail "missing $SKILL"
has "$SKILL" "name: verify-change"
has "$SKILL" "description: "
# Every relative markdown link must resolve.
for link in $(grep -o '](\.\{0,2\}[^)#:]*\.md)' "$SKILL" | sed 's/^](//; s/)$//'); do
  [ -f "$DIR/$link" ] || fail "$SKILL links to missing $link"
done

# Model-invocable.
! grep -qF "disable-model-invocation" "$SKILL" || fail "skill must be model-invocable"

# Web apps only.
has "$SKILL" "web app"

# No assumptions: follow the decision rules; ask with the question tool and wait.
has "$SKILL" "Never assume"
has "$SKILL" "AskUserQuestion"
! grep -qiF "open question" "$SKILL" "$TEMPLATE" || fail "questions must be asked, not listed"

# Scope: the branch since main plus uncommitted and untracked changes, and the plan if there is one.
has "$SKILL" "git merge-base"
has "$SKILL" "untracked"
has "$SKILL" "plan.md"
has "$SKILL" "plan-change"
has "$SKILL" "(completion-evidence.md)"
# Changed code that a user can reach is in scope as regression. The expected outcome comes from the
# plan's approved protect rows; a flow with no row is asked, never inferred from the code.
has "$SKILL" "Regression"
has "$SKILL" "Existing behaviour to protect"
has "$SKILL" "Ask the user what the flow should do"
has "$SKILL" "add it to the plan as a protect row"
# The skill writes the scenario list from a template; there is no separate approval step.
has "$SKILL" "test-plan.md"
has "$SKILL" "round-<N>/verification.md"
has "$SKILL" "round-<N>/screenshots/"
has "$TEMPLATE" "# Round results"
has "$SKILL" "(test-plan-template.md)"
! grep -qF "Get approval" "$SKILL" || fail "verify-change has no test-plan approval step"
! grep -qF "approved on" "$TEMPLATE" || fail "the test plan has no approval status"
# Run every scenario first; only then the time-boxed off-script pass, reported as observations.
has "$SKILL" "Run every scenario in the test plan"
has "$SKILL" "Off-script pass"
has "$SKILL" "time-boxed"
has "$SKILL" "observations"
before "$SKILL" "**Run each scenario.**" "**Off-script pass.**"
before "$SKILL" "**Off-script pass.**" "**Report.**"
before "$SKILL" "**Write the test plan.**" "**Prepare.**"
before "$SKILL" "**Prepare.**" "**Run each scenario.**"

# The main agent runs the scenarios: no tester subagent, so no harness without subagents is excluded.
[ ! -e "$DIR/tester.md" ] || fail "tester.md must be removed"
! grep -qiE 'tester|code-blind|new subagent' "$SKILL" "$TEMPLATE" || fail "verify-change must not need a tester subagent"

# Like a user, through agent-browser only; never a fallback to HTTP calls; local dev only.
has "$SKILL" "Act like a user"
has "$SKILL" "Do not fall back"
for rule in "visible text" "CSS" "JavaScript" "deep URL"; do
  has "$SKILL" "$rule"
done
has "$SKILL" "agent-browser"
! grep -rqF "playwright" "$SKILL" "$TEMPLATE" || fail "agent-browser replaces playwright-cli"
has "$SKILL" "npm install -g agent-browser"
has "$SKILL" "agent-browser install"
has "$SKILL" "after the user approves"
has "$SKILL" "outside the repo"
has "$SKILL" "mktemp -d"
has "$SKILL" "Refuse to run against anything that is not a local address"
has "$SKILL" "localhost"
# Login: the user logs in until the agent has its own account; then its credentials live only in a
# gitignored ai-workspace/local/ file, confirmed ignored before writing.
has "$SKILL" "--headed"
has "$SKILL" "state save"
has "$SKILL" "Until the agent has its own account"
has "$SKILL" "ai-workspace/local/"
has "$SKILL" "git check-ignore"
has "$SKILL" "Write no password anywhere else"
has "$SKILL" "Delete the working folder"
has "$TEMPLATE" "Login:"
# How to run the app is recorded once, in ai-workspace/context/README.md.
has "$SKILL" "Run and test"
has "$SKILL" "the maintain-context skill is installed"
has "$SKILL" "otherwise in your report"
# Before any code changes, the scenarios are scoped from the plan; a later diff outside it is added.
has "$SKILL" "the plan's Context and Steps"
has "$SKILL" "outside its Scope"
# A second run for the same change reuses the test plan.
has "$SKILL" "re-run every scenario"
# Per-scenario extras, reported as observations.
for extra in "loading" "empty" "error" "console" "mobile"; do
  has "$SKILL" "$extra"
done

# Works without a plan: the user gives each scenario's expected outcome.
has "$SKILL" "Without a plan.md"
# Round numbering, so one run's verification and review sit together.
has "$SKILL" "Round N is the newest"

# Reports, never fixes; failures go back to implement-change as feedback items.
has "$SKILL" "as feedback items"
! grep -qF "as a re-plan" "$SKILL" || fail "failures are feedback items, not a re-plan"
has "$SKILL" "Do not change code"
has "$SKILL" "Do not commit"
has "$SKILL" "Do not fall back"

# Severity table for failures.
for sev in "Critical" "Major" "Minor"; do
  has "$SKILL" "$sev"
  has "$TEMPLATE" "$sev"
done
has "$TEMPLATE" "| Severity | Scenario | Steps to reproduce | Expected | Actual |"

# Test plan template: scenarios in user language, a result per scenario with its evidence.
for word in "Given " "When " "Then "; do has "$TEMPLATE" "$word"; done
for field in "Status:" "## Scope" "## Environment" "Result:" "Actual:" \
             "Screenshot:" "Reproduced on retry:" "Evidence:" "Steps to reproduce:" "## Observations"; do
  has "$TEMPLATE" "$field"
done

# Listed for users.
has "$ROOT/README.md" "verify-change"

# Review fixes: no reuse of deleted state, write list matches the steps, interrupted rounds resume.
! grep -qF "earlier round of this change" "$SKILL" || fail "verify-change reuses state it deletes at the end of every run"
has "$SKILL" "the user logs in again each round"
has "$SKILL" "the plan's \`## Decisions\` and protect rows"
has "$SKILL" "the \`ai-workspace/local/\` line in \`.gitignore\`"
has "$SKILL" "A round whose \`verification.md\` status is \`running\` is resumed"

echo PASS
