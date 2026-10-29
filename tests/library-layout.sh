#!/usr/bin/env bash
# Checks the library ships instructions, skills, workflows and hooks: no subagent prompts or conventions.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

fail() { echo "FAIL: $1"; exit 1; }

! ls -d "$ROOT"/plugins/*/agents >/dev/null 2>&1 || fail "a pack still has an agents/ folder"
[ ! -e "$ROOT/templates/agent.md" ] || fail "templates/agent.md must be removed"
! grep -qF "agents/" "$ROOT/README.md" "$ROOT/CONTRIBUTING.md" \
  || fail "README.md or CONTRIBUTING.md still documents agents/"
! grep -qiF "skills and subagents" "$ROOT/README.md" "$ROOT/.claude-plugin/marketplace.json" \
  || fail "descriptions still say the library ships subagents"

# The delivery loop is listed for users, and contributors know where workflows and hooks go.
grep -qF "deliver-change" "$ROOT/README.md" || fail "README.md does not list deliver-change"
grep -qF "workflows/" "$ROOT/CONTRIBUTING.md" || fail "CONTRIBUTING.md does not say where workflows go"
grep -qF "hooks/" "$ROOT/CONTRIBUTING.md" || fail "CONTRIBUTING.md does not say where hooks go"

# A skill folder holds only its own files. Files several skills need live once in skills/_shared/,
# and a skill links outside its folder only to _shared/. deliver-change, which runs other skills, is
# the one exception and says so.
for shared in "$ROOT"/plugins/*/skills/_shared; do
  [ ! -e "$shared/SKILL.md" ] || fail "$shared must not be a skill"
  for file in "$shared"/*; do
    for copy in "$ROOT"/plugins/*/skills/*/"$(basename "$file")"; do
      [ "$copy" = "$file" ] || fail "$copy duplicates $file; link to it instead"
    done
  done
done
for dir in "$ROOT"/plugins/*/skills/*/; do
  [ "$(basename "$dir")" = deliver-change ] && continue
  ! grep -o '](\.\./[^)]*)' "$dir"*.md | grep -vF '](../_shared/' || fail "$dir links outside its folder and _shared/"
  # Links with a <placeholder> point into the user's repo, not the skill folder.
  for link in $(grep -ho '](\.\{0,2\}[^)#:<]*\.md)' "$dir"*.md | sed 's/^](//; s/)$//'); do
    [ -f "$dir$link" ] || fail "$dir links to missing $link"
  done
done
grep -qF "must be installed" "$ROOT/plugins/core/skills/deliver-change/SKILL.md" \
  || fail "deliver-change must say which skills it needs"
# Everything the skills write lives under ai-workspace/, with one folder per change and no dates.
WS="$ROOT/plugins/core/skills/_shared/workspace.md"
for text in "ai-workspace/context/" "ai-workspace/changes/<change>/" "<TICKET>-<slug>" "no date" \
            "ticket ID first" "ask which" "round-<N>/" "newest"; do
  grep -qF -- "$text" "$WS" || fail "$WS does not contain: $text"
done
for skill in map-codebase update-codebase-docs plan-change implement-change verify-change review-change deliver-change; do
  grep -qF "(../_shared/workspace.md)" "$ROOT/plugins/core/skills/$skill/SKILL.md" || fail "$skill must link the workspace layout"
done
# One decision rule says what an agent asks the user and what it decides itself. The lifecycle skills
# link it, none says the agent may decide anything or asks only when unsure, and the always-on rules
# and the README agree with it. These are string checks: they pin the wording, and the evals under
# plugins/core/evals/ show an agent follows it.
DECISIONS="$ROOT/plugins/core/skills/_shared/decisions.md"
for text in "## Ask the user" "## Decide yourself" "## When both apply" "even when there is only one option" \
            "an API, a schema" "A new dependency, a deletion" "shared, external or production" \
            "leaves this session" "commit, push, pull request" "Plan approval never covers" \
            "the plan or an existing convention" "small local edit" "so the user can overrule you" \
            "If a choice fits both lists, or you cannot tell which it fits, ask"; do
  grep -qF -- "$text" "$DECISIONS" || fail "$DECISIONS does not contain: $text"
done
for skill in plan-change implement-change verify-change review-change deliver-change; do
  grep -qF "(../_shared/decisions.md)" "$ROOT/plugins/core/skills/$skill/SKILL.md" || fail "$skill must link the decision rules"
  grep -qF "decide only what they say is yours; ask about" "$ROOT/plugins/core/skills/$skill/SKILL.md" || fail "$skill must use the one-sentence decision rule"
done
for text in "Never make a decision yourself" "every decision" "asks before any decision"; do
  ! grep -rqF "$text" "$ROOT/plugins/core/skills" "$ROOT/README.md" || fail "a skill or the README still says: $text"
done
! grep -rnEi 'decide (anything|yourself)|only if you (feel )?unsure' "$ROOT/plugins/core/skills" "$ROOT/README.md" \
  --include=SKILL.md --include=README.md \
  || fail "a skill or the README lets the agent decide by feel instead of linking the decision rules"
grep -qF "requirements, scope or acceptance" "$ROOT/instructions/base/general.md" \
  || fail "general.md must put requirements, scope and acceptance on the ask-first list"
# general.md is copied into other repos, so it carries the rules itself instead of linking a path.
! grep -qF "_shared/decisions.md" "$ROOT/instructions/base/general.md" || fail "general.md must not link a path that dangles in other repos"
for text in "the plan or an existing convention settles it" "undoing it is a small local edit" "name the plan line or file you followed" \
            "which approach" "leaves this session"; do
  grep -qF -- "$text" "$ROOT/instructions/base/general.md" || fail "general.md does not contain: $text"
done
# An approved plan decides a deletion, a dependency or a state change only when it names that specific one.
for f in "$DECISIONS" "$ROOT/instructions/base/general.md"; do
  grep -qF "names the specific deletion, dependency or state change" "$f" || fail "$f must require the plan to name the specific deletion, dependency or state change"
  ! grep -qF "order of independent steps" "$f" && ! grep -qF "ordering of independent steps" "$f" || fail "$f still lists step order as the agent's choice"
done
# The multi-agent team line is an explicit exception to the ask-first rule.
grep -qF "exception to the ask-first rule in section 1" "$ROOT/instructions/base/general.md" || fail "general.md must name standing up a team as an exception to section 1"
# general.md and decisions.md carry the same rule: shared phrases appear in both, and decisions.md says so.
for text in "the plan or an existing convention" "small local edit" "the plan line or file you followed" \
            "even when there is only one option" "names the specific deletion, dependency or state change" "Plan approval never covers"; do
  for f in "$DECISIONS" "$ROOT/instructions/base/general.md"; do
    grep -qF -- "$text" "$f" || fail "$f does not contain the shared phrase: $text"
  done
done
grep -qF "general.md section 1 is the same rule" "$DECISIONS" || fail "decisions.md must say general.md section 1 is the same rule"
grep -qF "left to your judgment" "$DECISIONS" || fail "decisions.md must say what counts as a convention and a small edit is left to judgment"
# The result of a delivery names the choices the agent took from a convention.
grep -qF "choice you took from a convention" "$ROOT/plugins/core/skills/deliver-change/SKILL.md" \
  || fail "deliver-change's delivery log must record choices taken from a convention"
! grep -rnE '(^|[ `(])(docs|plans)/' "$ROOT/plugins/core/skills" "$ROOT/plugins/core/workflows" "$ROOT/plugins/core/hooks" \
  || fail "a skill, workflow or hook still names docs/ or plans/"
grep -qF "ai-workspace/context/README.md" "$ROOT/instructions/base/general.md" || fail "general.md must name ai-workspace/context/"
grep -qF "ai-workspace/" "$ROOT/README.md" || fail "README.md must describe ai-workspace/"
grep -qF "skills/_shared/" "$ROOT/CONTRIBUTING.md" || fail "CONTRIBUTING.md does not say where shared files go"
# Claude Code is the only supported runtime: no Copilot copy instructions or Copilot-only tool names.
! grep -qF "GitHub Copilot" "$ROOT/README.md" "$ROOT/.claude-plugin/marketplace.json" || fail "README.md or marketplace.json still has Copilot instructions"
! grep -rqiF "copilot" "$ROOT/README.md" "$ROOT/plugins/ai-dlc" || fail "README.md or the ai-dlc pack still mentions Copilot"
[ ! -e "$ROOT/plugins/core/skills/generate-copilot-instructions" ] && [ ! -e "$ROOT/plugins/core/evals/generate-copilot-instructions" ] || fail "the Copilot-only generate-copilot-instructions skill or eval is back"
! grep -qiF "Copilot surface" "$ROOT/CONTRIBUTING.md" || fail "CONTRIBUTING.md still says skills work in Copilot"
! grep -qiF "required by Copilot" "$ROOT/templates/skill/SKILL.md" || fail "the skill template still says Copilot requires fields"
! grep -rqF "askQuestions" "$ROOT/plugins/core/skills" || fail "a skill still names the Copilot question tool"

echo PASS
