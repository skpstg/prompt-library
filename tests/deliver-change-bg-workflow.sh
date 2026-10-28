#!/usr/bin/env bash
# Checks the deliver-change-bg workflow meets its agreed requirements.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WF="$ROOT/plugins/core/workflows/deliver-change-bg.js"

fail() { echo "FAIL: $1"; exit 1; }
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }

[ -f "$WF" ] || fail "missing $WF"
# meta comes first, as a literal, and names the command /core:deliver-change-bg.
[ "$(head -1 "$WF")" = "export const meta = {" ] || fail "$WF must start with: export const meta = {"
has "$WF" "name: 'deliver-change-bg'"
has "$WF" "description: '"
# The body parses as the async script body the runtime runs.
node -e '
const src = require("fs").readFileSync(process.argv[1], "utf8").replace(/^export /m, "");
new (Object.getPrototypeOf(async function () {}).constructor)(src);
' "$WF" || fail "$WF does not parse"
# Resumable: no clock or randomness in the script.
! grep -qE "Date\.now|Math\.random|new Date\(\)" "$WF" || fail "$WF must not read the clock or randomness"

# Stage agents run the same skills as the foreground loop.
for skill in core:implement-change core:verify-change core:review-change core:update-codebase-docs; do
  has "$WF" "$skill"
done

# The script starts the code-blind testers and the independent reviewer itself.
has "$WF" "tester.md"
has "$WF" "reviewer.md"
has "$WF" "_shared/code-rules.md"
# Paths follow the workspace layout.
has "$WF" 'ai-workspace/changes/${change}'
has "$WF" "round-<N>/verification.md"

# Each round carries the choices the implementer took from a convention, so the user can overrule them.
has "$WF" "log.conventionChoices = implemented.conventionChoices"
has "$WF" "['conventionChoices']"

# Same loop rules: 3 shared rounds, Blockers only, whole test plan after a fix.
has "$WF" "MAX_ROUNDS = 3"
has "$WF" "[Blocker]"
has "$WF" "whole approved test plan"

# Stops with the question when an agent cannot decide, so the session asks and relaunches.
has "$WF" "status: 'question'"
has "$WF" "Question block"

echo PASS
