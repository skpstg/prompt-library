#!/usr/bin/env bash
# Checks the verify-change skill meets its agreed requirements.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/plugins/core/skills/verify-change"
SKILL="$DIR/SKILL.md"
TEMPLATE="$DIR/report-template.md"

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

# Browser mode for web apps.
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
has "$SKILL" "(report-template.md)"
[ ! -e "$DIR/test-plan-template.md" ] || fail "test-plan-template.md must be removed"
! grep -qF "Get approval" "$SKILL" || fail "verify-change has no test-plan approval step"
! grep -qF "approved on" "$TEMPLATE" || fail "the scenario list has no approval status"
! grep -qE 'round-<N>|test-plan\.md|verification\.md|screenshot' "$SKILL" "$TEMPLATE" || fail "verify-change must write no report file"
has "$SKILL" "Write no report file"
# Run every scenario first; only then the time-boxed off-script pass, reported as observations.
has "$SKILL" "Run every scenario in your list"
has "$SKILL" "Off-script pass"
has "$SKILL" "time-boxed"
has "$SKILL" "observations"
before "$SKILL" "**Run each scenario.**" "**Off-script pass.**"
before "$SKILL" "**Off-script pass.**" "**Report.**"
before "$SKILL" "**Write the scenarios.**" "**Prepare.**"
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
# #29 protect: the scenarios this skill runs never leave the local machine.
has "$SKILL" "Never test against production or a shared environment"
# Login: the user logs in until the agent has its own account; then its credentials live only in a
# gitignored ai-workspace/local/ file, confirmed ignored before writing.
has "$SKILL" "--headed"
has "$SKILL" "state save"
has "$SKILL" "does not exist**, the user logs in"
has "$SKILL" "ai-workspace/local/"
has "$SKILL" "git check-ignore"
has "$SKILL" "Write no password anywhere else"
has "$SKILL" "Delete the working folder"
has "$TEMPLATE" "Login:"
# How to run the app is recorded once, in ai-workspace/context/README.md.
has "$SKILL" "Run and test"
has "$SKILL" "the maintain-context skill is installed"
has "$SKILL" "otherwise in your report"
# Before any code changes, the scenarios are scoped from the plan.
has "$SKILL" "the plan's Context and Steps"
# Per-scenario extras, reported as observations.
for extra in "loading" "empty" "error" "console" "mobile"; do
  has "$SKILL" "$extra"
done

# Works without a plan: the user gives each scenario's expected outcome.
has "$SKILL" "Without a plan.md"
# Scope is what the user names: a commit, a branch, or the uncommitted changes.
has "$SKILL" "a commit id"
has "$SKILL" "a branch name"
has "$SKILL" "uncommitted changes"
has "$SKILL" "never switch"

# Reports, never fixes; fixing is implement-change's job and the user asks for it.
has "$SKILL" "Do not start another skill yourself"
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
for field in "## Scope" "## Environment" "Result:" "Actual:" \
             "Reproduced on retry:" "Evidence:" "Steps to reproduce:" "## Observations"; do
  has "$TEMPLATE" "$field"
done

# Listed for users.
has "$ROOT/README.md" "verify-change"

# Review fixes: no reuse of deleted state, write list matches the steps.
! grep -qF "earlier round of this change" "$SKILL" || fail "verify-change reuses state it deletes at the end of every run"
has "$SKILL" "the user logs in again each run"
has "$SKILL" "the plan's \`## Decisions\` and protect rows"
has "$SKILL" "the \`ai-workspace/local/\` line in \`.gitignore\`"


# Review fixes (PR #25): same base as implement-change; ai-workspace/ is not code under test.
has "$SKILL" "Base commit:"
has "$SKILL" "':!ai-workspace'"

# PR #25 review fixes.
has "$SKILL" "follow only its steps 1-4 and 6"
has "$SKILL" "This skill never creates it."
! grep -qF "This skill creates it when there is none" "$SKILL" || fail "stale rule: verify-change creates the change folder"
has "$SKILL" "without a plan.md, keep them in the chat"
has "$SKILL" "Revised on <YYYY-MM-DD>"
has "$SKILL" "If \`ai-workspace/local/agent-account.md\` exists"
has "$SKILL" "agent-browser state load"
has "$SKILL" "except when the user gives it in the chat for that file"

# PR #25 review 4: the started app can be stopped; context docs are written only where they exist;
# the default scope starts at the newest addendum's base commit.
has "$SKILL" "app.pid"
has "$SKILL" "installed and \`ai-workspace/context/README.md\` exists"
has "$SKILL" "newest \`addendum-<N>.md\`"

# PR #25 review 5: addendum scenarios are run; the app and the saved login are always cleaned up.
has "$SKILL" "scope documents"
has "$SKILL" "highest N, as a number"
has "$SKILL" "an addendum's Tests"
has "$SKILL" "Run every git command from the repo root."
has "$SKILL" "## Clean up"
has "$SKILL" "lsof -ti tcp:"
has "$SKILL" "however the run ends"

# PR #25 review 6: only the listener is killed, never a browser connected to the port.
has "$SKILL" "-sTCP:LISTEN"

# #16 protect: regression Then never from the code; setup outside the UI; an unreachable Given is blocked.
has "$SKILL" "never infer it from the code"
has "$SKILL" "Do its setup outside the UI"
has "$SKILL" "blocked when the Given cannot be reached"

# #16 N1: every change is classified by its consumer interface, with evidence.
has "$SKILL" "**Classify each change by its consumer.**"
for kind in "browser" "HTTP API" "CLI" "library" "job"; do has "$SKILL" "$kind"; done
has "$TEMPLATE" "| Changed file: symbol | Consumer | Evidence | Scenario |"
# N2: the user confirms the classification before the scenarios are written.
before "$SKILL" "confirm the classification" "**Write the scenarios.**"
# N3: an unclear consumer is asked about, never skipped or not-applicable.
has "$SKILL" "consumer is unclear, ask"
! grep -qF "not reachable from the UI" "$SKILL" "$TEMPLATE" || fail "a change no page reaches must be classified, not set aside"
# N12: found for API changes.
grep -q '^description:.*HTTP API' "$SKILL" || fail "description must mention HTTP API"
# N4: API mode sends real requests with curl; missing curl blocks, nothing is installed.
has "$SKILL" "curl"
has "$SKILL" "command -v curl"
has "$SKILL" "install nothing"
# N5: assert status, headers and body; effects through another public request, never the database.
has "$SKILL" "status code, headers and body"
has "$SKILL" "another public request"
has "$SKILL" "never the database"
# N6: expected results from the plan, never from the code or a response.
has "$SKILL" "never from the code or a response"
# N7: a request never stands in for a browser scenario.
has "$SKILL" "never stands in for a browser scenario"
# N8: local only for every request; tokens only in the working folder, redacted in the report.
has "$SKILL" "every request URL"
has "$SKILL" "only in the working folder"
has "$SKILL" "<redacted>"
# N9: a consumer neither mode supports is blocked, not verified, with a manual checklist.
has "$SKILL" "not verified"
has "$SKILL" "manual checklist"
has "$TEMPLATE" "## Not verified"
# N11: the exact request and the observed response are reported.
for field in "Request:" "Response:" "API client:"; do has "$TEMPLATE" "$field"; done
# N13: README describes the scope.
grep -o '`verify-change` tests[^|]*' "$ROOT/README.md" | grep -qF "HTTP API" || fail "README verify-change text must mention HTTP API"
# N14: secrets are read from files in the working folder, never written in a command.
has "$SKILL" "-H @<working folder>/auth-header"
has "$SKILL" "--data @<working folder>/login.json"
has "$SKILL" "never in a command"
# N15: the confirmation line says when the user confirmed.
has "$TEMPLATE" "Classification confirmed by the user: yes, <when or in which message>"
# N16: steps to reproduce also cover an API scenario's requests.
has "$TEMPLATE" "or the requests, for an API scenario"
# N17: Critical covers an API client too.
has "$SKILL" "the user or client cannot finish the flow"
# #29 N7: a consumer neither mode supports can pass on what the user ran and pasted.
! grep -qF "Never run it here. Each makes the outcome" "$SKILL" || fail "an unsupported consumer still has no user-run path"
has "$SKILL" "whether they will run its checklist now"
has "$SKILL" "what to see"
has "$SKILL" "\`user-run\`"
has "$TEMPLATE" "| Changed file: symbol | Consumer | Manual checklist: what to run and what to see | Result |"
# #29 N5: each result says where it ran.
has "$TEMPLATE" "Ran: here | user-run"
# #29 N10: an API scenario may be user-run; a browser scenario never.
has "$SKILL" "an API scenario may be \`user-run\`"
has "$SKILL" "a browser scenario that cannot run here stays \`blocked\`"
# #29 addendum 1: a change with no browser or API scenario can pass on user-run passes alone; an empty
# list without them still cannot.
! grep -qF "or an empty scenario list cannot satisfy verification" "$SKILL" || fail "an empty scenario list can never pass"
has "$SKILL" "Nor can an empty scenario list, unless"
has "$SKILL" "every checklist there has a \`user-run\` pass"
has "$TEMPLATE" "Zero scenarios can mean passed only when"
has "$TEMPLATE" "every row is \`pass (user-run)\`"
# #29 addendum 1: the local-only limits are for what the agent runs, not for a user-run API scenario.
has "$SKILL" "These limits are for what you run"
# #29 N12: found and described for the user-run path.
grep -q '^description:.*user-run' "$SKILL" || fail "description must mention user-run"
grep -F '| `core` |' "$ROOT/README.md" | grep -F "cannot run" | grep -qF "user-run" || fail "README core row must mention steps that cannot run and user-run"
echo PASS
