#!/usr/bin/env bash
# Checks the maintain-context skill meets its agreed requirements.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIR="$ROOT/plugins/core/skills/maintain-context"
SKILL="$DIR/SKILL.md"
AGENTS_GUIDE="$DIR/agents-md.md"
# The AGENTS.md token budget; agents-md.md "Size" is its only home in the skill.
BUDGET="2,000"

fail() { echo "FAIL: $1"; exit 1; }
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }
# Like has, but a phrase may wrap across lines.
flat_has() { tr '\n' ' ' < "$1" | tr -s ' ' | grep -qF -- "$2" || fail "$1 does not contain: $2"; }
# The text of SKILL.md step N, as one line.
step_has() {
  awk -v n="$1" '$0 ~ "^"n"\\. " {p=1; print; next} /^[0-9]+\. / {p=0} p' "$SKILL" | tr '\n' ' ' | tr -s ' ' \
    | grep -qF -- "$2" || fail "SKILL.md step $1 does not contain: $2"
}

[ -f "$SKILL" ] || fail "missing $SKILL"
has "$SKILL" "name: maintain-context"
has "$SKILL" "description: "
for link in "(structure.md)" "(agents-md.md)"; do
  has "$SKILL" "$link"
done
# Every relative markdown link must resolve.
for link in $(grep -o '](\.\{0,2\}[^)#:]*\.md)' "$SKILL" | sed 's/^](//; s/)$//'); do
  [ -f "$DIR/$link" ] || fail "$SKILL links to missing $link"
done
! grep -qF "disable-model-invocation" "$SKILL" || fail "skill must be model-invocable"
! grep -qiF "open question" "$SKILL" "$DIR"/*.md || fail "questions must be asked, not listed"

# One skill makes the context correct: it creates or edits files, as the facts need. It never asks
# which flows to cover and needs no subagent.
has "$SKILL" "new file or an existing one"
! grep -qiE 'which flows|never create a file|Delegate' "$SKILL" || fail "maintain-context neither asks which flows, nor forbids new files, nor delegates"
# Certain facts only, from the code, not from the plan or the reports. The doc-writing guidance that
# only this skill needs lives in the skill itself.
has "$SKILL" "Only write facts you verified in this session"
has "$SKILL" "someone new to the repo would get it wrong"
has "$SKILL" "One fact, one home"
has "$SKILL" "Never a line number"
has "$SKILL" "Verify every fact against the code"
# After a change, start from the change folder's reports.
has "$SKILL" "plan.md"
has "$SKILL" "addendum-<N>.md"
has "$SKILL" "Start from the change folder"
# Checks: cited paths exist, every link resolves, the README index lists every doc.
has "$SKILL" "every path and symbol you cited exists"
has "$SKILL" "every link"
has "$SKILL" "README index"
# Closes out the change folder.
has "$SKILL" "done on"
has "$SKILL" "plan and addenda"
# plan-change and verify-change name step 6 as the Check step.
has "$SKILL" "6. **Check.**"
# #29 protect: the step numbers other skills name stay.
has "$SKILL" "8. **Report:**"

# The agreed ai-workspace/context/ structure.
for path in README.md modules/ flows/ reuse.md change-maps.md glossary.md decisions/ environments.md; do
  has "$DIR/structure.md" "ai-workspace/context/$path"
done

# #29 N11: where things run has a standard place, with a template and no secret.
has "$DIR/structure.md" "## ai-workspace/context/environments.md"
has "$DIR/structure.md" "| Environment |"
has "$DIR/structure.md" "Never a secret"
# #29 addendum 1: the description lists it with the other context files.
grep -q '^description:.*decisions, environments)' "$SKILL" || fail "description must list environments"

# AGENTS.md: created when missing, kept short, the four rules present, Claude Code pointed at it.
[ -f "$AGENTS_GUIDE" ] || fail "missing $AGENTS_GUIDE"
has "$SKILL" "AGENTS.md"
has "$SKILL" "@AGENTS.md"
for rule in "Minimal responses — Fewest words needed. No fluff." \
            "Update context in same session as code changes." \
            "Never assume — If unsure, ask. Decide only what the approved plan or existing codebase conventions settle; ask about everything else." \
            "Human-readable artifacts — All generated files (code, docs, reports, plans, handoffs) must be clear, well-structured, and comprehensible to humans. No machine-optimized or opaque formats."; do
  has "$DIR/general.md" "$rule"
done
has "$AGENTS_GUIDE" "concrete enough to verify"
has "$AGENTS_GUIDE" "Move detail"
has "$AGENTS_GUIDE" "directly only when no"
# The skill never creates CLAUDE.md: it only points an existing one at AGENTS.md.
flat_has "$AGENTS_GUIDE" "If it has none, create nothing"

# The shared rules block: maintain-context writes its copy of general.md into AGENTS.md between
# versioned markers, rewrites only inside them, and lets the newer version win.
has "$AGENTS_GUIDE" "<!-- prompt-library core <version>: start -->"
has "$AGENTS_GUIDE" "<!-- prompt-library core: end -->"
flat_has "$AGENTS_GUIDE" "\`<version>\` is the skill's \`metadata.version\`"
has "$AGENTS_GUIDE" "(general.md)"
for link in $(grep -o '](\.\{0,2\}[^)#:<]*\.md)' "$AGENTS_GUIDE" | sed 's/^](//; s/)$//'); do
  [ -f "$DIR/$link" ] || fail "$AGENTS_GUIDE links to missing $link"
done
flat_has "$AGENTS_GUIDE" "Writing or refreshing the block changes nothing outside the markers"
flat_has "$AGENTS_GUIDE" "never move a repo rule inside them"
flat_has "$AGENTS_GUIDE" "If the skill's version is newer, replace the block"
flat_has "$AGENTS_GUIDE" "If the block's version is newer, leave it and tell the user to update their skills"
flat_has "$AGENTS_GUIDE" "If the versions match but the text differs, show the user the diff and ask"
flat_has "$AGENTS_GUIDE" "without the markers"
flat_has "$AGENTS_GUIDE" "replace it with the block only after the user approves"
# A repo maintained by 1.0.0 holds required rules outside the markers that the block now repeats.
flat_has "$AGENTS_GUIDE" "outside the markers repeats a rule in the block word for word"
flat_has "$AGENTS_GUIDE" "remove them only after the user approves"
has "$AGENTS_GUIDE" "CLAUDE.local.md"
flat_has "$AGENTS_GUIDE" "stops Claude Code reading \`AGENTS.md\`"
step_has 5 "shared rules block"

# Path-blocking settings: Claude Code and OpenCode only, built from the repo's .gitignore, approved
# by the user first; never lockfiles or the agent's credentials folder; other harnesses are listed.
for text in "permissions.deny" ".claude/settings.json" "opencode.json" ".gitignore" "lockfiles" \
            "ai-workspace/local/" "Show the user the deny list" ".env" "key and certificate files"; do
  has "$AGENTS_GUIDE" "$text"
done
has "$SKILL" "Other harnesses"


# Review fixes (PR #25): done is the user's call, and the size rule has no stray capital.
has "$SKILL" "Ask the user whether the change is done"
! grep -qF "longer, Move" "$AGENTS_GUIDE" || fail "agents-md.md has a stray capital in the size rule"

# PR #25 review: deny entries have no negation, so .env files are listed by exact path.
has "$AGENTS_GUIDE" "exact path"

# #27: AGENTS.md is measured in tokens against one budget and holds only every-session facts.
! grep -qF "200 lines" "$SKILL" "$AGENTS_GUIDE" || fail "size is measured in tokens, not lines"
! grep -qF "Claude Code's documentation says" "$AGENTS_GUIDE" || fail "the size reason names no tool"
flat_has "$AGENTS_GUIDE" "under $BUDGET tokens, estimated as characters / 4"
! grep -qF "wc " "$AGENTS_GUIDE" || fail "the size measure names no tool and counts characters, not bytes"
[ "$(grep -oF -- "$BUDGET" "$AGENTS_GUIDE" | wc -l)" -eq 1 ] || fail "agents-md.md states the budget exactly once"
! grep -qF -- "$BUDGET" "$SKILL" || fail "SKILL.md names the token budget, not its number"
step_has 5 "the token budget"
step_has 6 "the token budget"
step_has 6 "report the estimate"
step_has 6 "holds no history"
flat_has "$AGENTS_GUIDE" "Never put history in it: dates, per-change notes, version or install narratives, branch names of past work, decision records or evidence."
flat_has "$AGENTS_GUIDE" "Per-change notes go in the change folder, decision records in \`ai-workspace/context/decisions/\`"
step_has 5 "add to it or edit its facts only when an every-session fact changed"
step_has 5 "never add history"
flat_has "$AGENTS_GUIDE" "show the user, and move only what they approve"
flat_has "$AGENTS_GUIDE" "leave a one-line pointer"
flat_has "$AGENTS_GUIDE" "Never move a required rule"
flat_has "$AGENTS_GUIDE" "only when the user approves"
has "$SKILL" "grow past the token budget, or turning it into a changelog"
has "$ROOT/ai-workspace/context/change-maps.md" "## AGENTS.md token budget"
echo PASS
