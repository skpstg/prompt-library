#!/usr/bin/env bash
# Checks the verify-change skill and its tester subagent meet their agreed requirements.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/plugins/core/skills/verify-change"
SKILL="$DIR/SKILL.md"
TEMPLATE="$DIR/test-plan-template.md"
AGENT="$ROOT/plugins/core/agents/verify-change-tester.md"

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

# No assumptions: ask with the question tool and wait.
has "$SKILL" "(../update-codebase-docs/writing-rules.md)"
has "$SKILL" "Never make a decision yourself"
has "$SKILL" "AskUserQuestion"
! grep -qiF "open question" "$SKILL" "$TEMPLATE" || fail "questions must be asked, not listed"

# Scope: the branch since main plus uncommitted and untracked changes, and the plan if there is one.
has "$SKILL" "git merge-base"
has "$SKILL" "untracked"
has "$SKILL" "plans/<slug>.md"
has "$SKILL" "(../plan-change/SKILL.md)"
# Changed code that a user can reach is in scope as regression; the user gives each expected outcome.
has "$SKILL" "Regression"
has "$SKILL" "Ask the user for the expected outcome"

# The skill writes its own test plan from a template, next to the plan and linked from it.
has "$SKILL" "plans/<slug>-verification.md"
has "$SKILL" "plans/<slug>-verification/"
has "$SKILL" "(test-plan-template.md)"
has "$SKILL" "Link it from"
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

# The code-blind tester runs one scenario at a time; the test plan is updated after each.
has "$SKILL" "verify-change-tester"
has "$SKILL" "one scenario at a time"
has "$SKILL" "after each scenario"
# Without the tester, the main agent runs it under the same rules and says so.
has "$SKILL" "not code-blind"

# Reports, never fixes.
has "$SKILL" "Do not change code"
has "$SKILL" "Do not commit"

# Test plan template: scenarios in user language, a result per scenario with its evidence.
for word in "Given " "When " "Then "; do has "$TEMPLATE" "$word"; done
for field in "Status:" "## Scope" "## Environment" "Tester:" "Result:" "Actual:" \
             "Screenshot:" "Reproduced on retry:" "Evidence:" "Steps to reproduce:"; do
  has "$TEMPLATE" "$field"
done

# Tester subagent: code-blind by tool restriction, keeps the browser MCP tools.
[ -f "$AGENT" ] || fail "missing $AGENT"
has "$AGENT" "name: verify-change-tester"
has "$AGENT" "description: "
! grep -q "^tools:" "$AGENT" || fail "an allow-list would drop the browser MCP tools; use disallowedTools"
for tool in Read Grep Glob LSP Bash PowerShell Edit Write NotebookEdit WebFetch WebSearch; do
  grep -q "^disallowedTools:.*\b$tool\b" "$AGENT" || fail "tester must disallow $tool"
done
# Acts and judges only through what a user can perceive.
for rule in "visible text" "CSS" "data-testid" "JavaScript" "API" "deep URL"; do
  has "$AGENT" "$rule"
done
# Setup may use documented routes; console and network are evidence, never the verdict.
has "$AGENT" "documented"
has "$AGENT" "never decides"
# Retries a failure once; returns a structured result.
has "$AGENT" "Retry once"
for field in "Result:" "Actual:" "Screenshot:" "Reproduced on retry:" "Evidence:"; do
  has "$AGENT" "$field"
done

# Listed for users.
has "$ROOT/README.md" "verify-change"

echo PASS
