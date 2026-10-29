#!/usr/bin/env bash
# Checks the verify-change skill and its tester instructions meet their agreed requirements.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/plugins/core/skills/verify-change"
SKILL="$DIR/SKILL.md"
TEMPLATE="$DIR/test-plan-template.md"
TESTER="$DIR/tester.md"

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
has "$SKILL" "(../_shared/writing-rules.md)"
has "$SKILL" "(../_shared/decisions.md)"
has "$SKILL" "AskUserQuestion"
! grep -qiF "open question" "$SKILL" "$TEMPLATE" || fail "questions must be asked, not listed"

# Scope: the branch since main plus uncommitted and untracked changes, and the plan if there is one.
has "$SKILL" "git merge-base"
has "$SKILL" "untracked"
has "$SKILL" "plan.md"
has "$SKILL" "plan-change"
# Changed code that a user can reach is in scope as regression; the user gives each expected outcome.
has "$SKILL" "Regression"
has "$SKILL" "Ask the user for the expected outcome"

# The skill writes its own test plan from a template, next to the plan and linked from it.
has "$SKILL" "test-plan.md"
has "$SKILL" "round-<N>/verification.md"
has "$SKILL" "round-<N>/screenshots/"
has "$TEMPLATE" "# Round results"
has "$SKILL" "(test-plan-template.md)"
# Only the test plan's scenarios run; nothing exploratory.
has "$SKILL" "Run only the scenarios in the test plan"

# Order: test plan, user approval, then running.
before "$SKILL" "**Write the test plan.**" "**Get approval.**"
before "$SKILL" "**Get approval.**" "**Prepare.**"
before "$SKILL" "**Prepare.**" "**Run each scenario.**"
before "$SKILL" "**Run each scenario.**" "**Report.**"

# Like a user: a browser tool is required, never a fallback to HTTP calls; never production.
has "$SKILL" "browser tool"
has "$SKILL" "Do not fall back"
has "$SKILL" "production"
# The browser is a CLI: the installed one, default Playwright CLI, installed only after approval.
has "$SKILL" "playwright-cli"
has "$SKILL" "agent-browser"
has "$SKILL" "npm install -g @playwright/cli@latest"
has "$SKILL" "after the user approves"
has "$SKILL" "outside the repo"
# Login is handed to the user once; the saved state lives outside the repo and is deleted at the end.
has "$SKILL" "--headed"
has "$SKILL" "state-save"
has "$SKILL" "mktemp -d"
has "$SKILL" "Delete the login state"
has "$TEMPLATE" "Login:"
# How to run the app is recorded once, in ai-workspace/context/README.md.
has "$SKILL" "Run and test"
has "$SKILL" "the update-codebase-docs skill is installed"
has "$SKILL" "otherwise in your report"
# Before any code changes, the test plan is scoped from the plan; a later diff outside it is added.
has "$SKILL" "the plan's Context and Steps"
has "$SKILL" "outside its Scope"
# A second run for the same change reuses the approved test plan.
has "$SKILL" "re-run every scenario"

# A new code-blind tester subagent per scenario, one at a time; the test plan is updated after each.
has "$SKILL" "(tester.md)"
has "$SKILL" "full text of"
has "$SKILL" "new subagent"
has "$SKILL" "one scenario at a time"
has "$SKILL" "after each scenario"
# Without the tester, the main agent runs it under the same rules and says so.
has "$SKILL" "not code-blind"

# Reports, never fixes; failures go back to implement-change as feedback items.
has "$SKILL" "as feedback items"
! grep -qF "as a re-plan" "$SKILL" || fail "failures are feedback items, not a re-plan"
has "$SKILL" "Do not change code"
has "$SKILL" "Do not commit"

# Test plan template: scenarios in user language, a result per scenario with its evidence.
for word in "Given " "When " "Then "; do has "$TEMPLATE" "$word"; done
for field in "Status:" "## Scope" "## Environment" "Tester:" "Result:" "Actual:" \
             "Screenshot:" "Reproduced on retry:" "Evidence:" "Steps to reproduce:"; do
  has "$TEMPLATE" "$field"
done

# Tester instructions in the skill folder, no custom subagent: code-blind by instruction.
[ -f "$TESTER" ] || fail "missing $TESTER"
! grep -qF "verify-change-tester" "$SKILL" "$TEMPLATE" "$ROOT/README.md" \
  || fail "the removed subagent must not be mentioned"
has "$TESTER" "Run only \`playwright-cli\` or \`agent-browser\` commands"
has "$TESTER" "Do not read files or search the code"
# Commands that would let the tester see past the screen.
for cmd in "\`eval\`" "\`run-code\`" "\`route\`" "\`addinitscript\`" "\`get html\`" "\`read\`"; do
  has "$TESTER" "$cmd"
done
# Starts from the saved login unless the scenario's Given says logged out.
has "$TESTER" "state-load"
has "$TESTER" "logged out"
# Acts and judges only through what a user can perceive.
for rule in "visible text" "CSS" "data-testid" "JavaScript" "API" "deep URL"; do
  has "$TESTER" "$rule"
done
# Setup may use documented routes; console and network are evidence, never the verdict.
has "$TESTER" "documented"
has "$TESTER" "never decides"
# Retries a failure once; returns a structured result.
has "$TESTER" "Retry once"
for field in "Result:" "Actual:" "Screenshot:" "Reproduced on retry:" "Evidence:"; do
  has "$TESTER" "$field"
done

# Listed for users.
has "$ROOT/README.md" "verify-change"

echo PASS
