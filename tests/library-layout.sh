#!/usr/bin/env bash
# Checks the library ships instructions and five self-contained lifecycle skills: no subagent prompts,
# workflows, hooks or evals, and no skill that needs a file outside its own folder.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SKILLS="$ROOT/plugins/core/skills"
GENERAL="$ROOT/instructions/base/general.md"

fail() { echo "FAIL: $1"; exit 1; }

! ls -d "$ROOT"/plugins/*/agents >/dev/null 2>&1 || fail "a pack still has an agents/ folder"
[ ! -e "$ROOT/templates/agent.md" ] || fail "templates/agent.md must be removed"
# `.agents/skills` is where install.sh puts the skills in a target repo (#8), not a pack's agents/ folder.
! grep -qE '(^|[^.])agents/' "$ROOT/README.md" "$ROOT/CONTRIBUTING.md" \
  || fail "README.md or CONTRIBUTING.md still documents agents/"
! grep -qiF "skills and subagents" "$ROOT/README.md" "$ROOT/.claude-plugin/marketplace.json" \
  || fail "descriptions still say the library ships subagents"

# core ships exactly the five lifecycle skills. Workflows and hooks work in one harness only, and evals
# need paid agent runs, so none ship.
ACTUAL="$(cd "$SKILLS" && ls -d */ | tr -d / | sort | tr '\n' ' ')"
[ "$ACTUAL" = "implement-change maintain-context plan-change review-change verify-change " ] \
  || fail "core must hold exactly the five lifecycle skills and nothing else, found: $ACTUAL"
[ ! -e "$ROOT/plugins/core/workflows" ] || fail "plugins/core/workflows must not exist"
[ ! -e "$ROOT/plugins/core/hooks" ] || fail "plugins/core/hooks must not exist"
! grep -qF "workflows/" "$ROOT/CONTRIBUTING.md" || fail "CONTRIBUTING.md still documents workflows/"
! grep -qF "hooks/" "$ROOT/CONTRIBUTING.md" || fail "CONTRIBUTING.md still documents hooks/"
[ -z "$(find "$ROOT/plugins" -type d -name evals)" ] || fail "an evals/ folder still exists under plugins/"
[ ! -e "$ROOT/tests/evals-layout.sh" ] || fail "tests/evals-layout.sh must be removed"
! grep -rqiE 'plugin eval|behavioural eval|evals/' --exclude=library-layout.sh \
  "$ROOT/README.md" "$ROOT/CONTRIBUTING.md" "$ROOT/.github" "$ROOT/tests" \
  || fail "something still mentions evals"
! grep -rqF "deliver-change" "$ROOT/README.md" "$ROOT/CONTRIBUTING.md" "$ROOT/.claude-plugin" "$ROOT/plugins/core/.claude-plugin" "$SKILLS" \
  || fail "something still names deliver-change"
! grep -rqE 'map-codebase|update-codebase-docs' "$ROOT/README.md" "$ROOT/CONTRIBUTING.md" "$ROOT/instructions" "$SKILLS" \
  || fail "something still names map-codebase or update-codebase-docs"
for skill in plan-change implement-change verify-change review-change maintain-context; do
  grep -qF "$skill" "$ROOT/README.md" || fail "README.md does not list $skill"
done

# Each skill is self-contained: it works when its folder is copied alone. No link leaves the folder,
# every link resolves inside it, and nothing points at a shared folder.
for dir in "$SKILLS"/*/; do
  ! grep -q '](\.\./' "$dir"*.md || fail "$dir links outside its own folder"
  ! grep -rqF "_shared" "$dir" || fail "$dir still mentions _shared"
  # Links with a <placeholder> point into the user's repo, not the skill folder.
  for link in $(grep -ho '](\.\{0,2\}[^)#:<]*\.md)' "$dir"*.md | sed 's/^](//; s/)$//'); do
    [ -f "$dir$link" ] || fail "$dir links to missing $link"
  done
done
# A file two skills both need is an identical copy in each; only these files may be copied.
for name in code-rules.md completion-evidence.md; do
  first=""
  for copy in "$SKILLS"/*/"$name"; do
    [ -f "$copy" ] || continue
    if [ -z "$first" ]; then first="$copy"; else cmp -s "$first" "$copy" || fail "$copy differs from $first; copies must be identical"; fi
  done
done
for pair in implement-change:code-rules.md review-change:code-rules.md implement-change:completion-evidence.md \
            verify-change:completion-evidence.md review-change:completion-evidence.md; do
  [ -f "$SKILLS/${pair%%:*}/${pair#*:}" ] || fail "${pair%%:*} needs its own copy of ${pair#*:}"
done
for dir in "$SKILLS"/*/; do
  for file in "$dir"*.md; do
    case "$(basename "$file")" in
      SKILL.md|code-rules.md|completion-evidence.md) ;;
      *) [ "$(ls "$SKILLS"/*/"$(basename "$file")" | wc -l)" -eq 1 ] || fail "$file is copied into more than one skill" ;;
    esac
  done
done

# Rules every skill follows live in AGENTS.md content (general.md), not in files copied into skills.
for text in "Only write facts you verified in this session" "Cite the evidence: file path plus function" \
            "needs a source" "Question block" "before any commit"; do
  grep -qF -- "$text" "$GENERAL" || fail "general.md does not contain: $text"
done
# The ai-workspace/ layout is stated once there, with one folder per change and no dates.
for text in "ai-workspace/context/" "ai-workspace/changes/<change>/" "<TICKET>-<slug>" "no date" \
            "ticket ID first" "ask which" "addendum-<N>.md" "ai-workspace/local/"; do
  grep -qF -- "$text" "$GENERAL" || fail "general.md does not contain: $text"
done
# Every skill carries the essentials itself, so it works without any other file.
for skill in plan-change implement-change verify-change review-change maintain-context; do
  file="$SKILLS/$skill/SKILL.md"
  for text in "Never assume" \
              "decide only what the approved plan or an existing codebase convention settles; ask about everything else" \
              "list every option you found, mark the one you recommend" "AskUserQuestion" \
              "anything that leaves this session" "Keep responses minimal and every file you write human-readable" \
              "Match the ticket ID first"; do
    grep -qF -- "$text" "$file" || fail "$file does not contain: $text"
  done
done

# The decision rule: general.md carries the full ask list, and no skill lets the agent decide by feel.
for text in "the approved plan or an existing codebase convention" "even when there is only one option" \
            "schema/API/contract changes" "names the specific deletion, dependency or state change" "Plan approval never covers" \
            "leaves this session" "list every option you found" "requirements, scope or acceptance"; do
  grep -qF -- "$text" "$GENERAL" || fail "general.md does not contain: $text"
done
! grep -qF "_shared" "$GENERAL" || fail "general.md must not link a path that dangles in other repos"
for text in "Never make a decision yourself" "every decision" "asks before any decision"; do
  ! grep -rqF "$text" "$SKILLS" "$ROOT/README.md" || fail "a skill or the README still says: $text"
done
! grep -rqF "small local edit" "$SKILLS" "$ROOT/README.md" "$ROOT/instructions" \
  || fail "something still limits convention-settled choices to a small local edit"
! grep -rnEi 'decide (anything|yourself) (if|when|by)|only if you (feel )?unsure' "$SKILLS" "$ROOT/README.md" \
  --include=SKILL.md --include=README.md \
  || fail "a skill or the README lets the agent decide by feel"
! grep -rnE '(^|[ `(])(docs|plans)/' "$SKILLS" || fail "a skill still names docs/ or plans/"
grep -qF "ai-workspace/" "$ROOT/README.md" || fail "README.md must describe ai-workspace/"
grep -qF "ai-workspace/context/README.md" "$GENERAL" || fail "general.md must name ai-workspace/context/"
grep -qF "maintain-context" "$GENERAL" || fail "general.md must name the maintain-context skill"
grep -qF "self-contained" "$ROOT/CONTRIBUTING.md" || fail "CONTRIBUTING.md must say skills are self-contained"
! grep -qF "skills/_shared/" "$ROOT/CONTRIBUTING.md" || fail "CONTRIBUTING.md still points at _shared/"
grep -qF "tests/general-md.sh" "$ROOT/CONTRIBUTING.md" || fail "CONTRIBUTING.md must name tests/general-md.sh (general.md token budget)"

# Claude Code is the only supported runtime: no Copilot copy instructions or Copilot-only tool names.
! grep -qF "GitHub Copilot" "$ROOT/README.md" "$ROOT/.claude-plugin/marketplace.json" || fail "README.md or marketplace.json still has Copilot instructions"
! grep -rqiF "copilot" "$ROOT/README.md" "$ROOT/plugins/ai-dlc" || fail "README.md or the ai-dlc pack still mentions Copilot"
! grep -qiF "Copilot surface" "$ROOT/CONTRIBUTING.md" || fail "CONTRIBUTING.md still says skills work in Copilot"
! grep -qiF "required by Copilot" "$ROOT/templates/skill/SKILL.md" || fail "the skill template still says Copilot requires fields"
! grep -rqF "askQuestions" "$SKILLS" || fail "a skill still names the Copilot question tool"

# The number is pinned so a bump is deliberate: a release changes this line in the same commit (CONTRIBUTING.md "Releases").
has_version() { grep -qF '"version": "1.0.0"' "$ROOT/plugins/core/.claude-plugin/plugin.json"; }
has_version || fail "core plugin version must be 1.0.0"


# The four shared Rules bullets are an identical copy in every skill, and CONTRIBUTING says so.
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }
has "$ROOT/CONTRIBUTING.md" "shared Rules block"
for start in "- Never assume" "- Ask with your" "- Ask first, decide little" "- Keep responses minimal"; do
  first=""
  for skill in "$SKILLS"/*/SKILL.md; do
    text=$(grep -F -- "$start" "$skill" | head -1)
    [ -n "$text" ] || fail "$skill lacks the shared rule: $start"
    if [ -z "$first" ]; then first="$text"; else [ "$text" = "$first" ] || fail "$skill differs on the shared rule: $start"; fi
  done
done
# Every skill writes at the git root, found the same way in each, and stops outside a git repo.
first=""
for skill in "$SKILLS"/*/SKILL.md; do
  text=$(grep -F -- "- Repo root:" "$skill" | head -1 || true)
  [ -n "$text" ] || fail "$skill lacks the rule: Repo root"
  for part in "\`git rev-parse --show-toplevel\`" "Outside a git repo, stop and ask" "suggest starting the session at the repo root"; do
    grep -qF -- "$part" <<< "$text" || fail "$skill Repo root rule does not contain: $part"
  done
  if [ -z "$first" ]; then first="$text"; else [ "$text" = "$first" ] || fail "$skill differs on the rule: Repo root"; fi
done
# #28: README says plan-change proposes a size.
grep -qF "proposes a quick or full size" "$ROOT/README.md" || fail "README.md does not say plan-change proposes a quick or full size"
echo PASS
