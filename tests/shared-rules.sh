#!/usr/bin/env bash
# Checks the rules the always-on instructions and the skills share: concise, human-readable,
# subagents only where the harness has them, and one required-rules text.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SKILLS="$ROOT/plugins/core/skills"
GENERAL="$ROOT/instructions/base/general.md"
COPY="$SKILLS/maintain-context/general.md"

fail() { echo "FAIL: $1"; exit 1; }
has() { [ -f "$1" ] && grep -qF -- "$2" "$1" || fail "$1 does not contain: $2"; }

# Concise and human-readable: in the always-on instructions of this repo and of the repos that copy
# general.md, and as one line in every skill.
for file in "$GENERAL" "$ROOT/AGENTS.md"; do
  grep -qiF "Minimal responses" "$file" || fail "$file does not contain: Minimal responses"
  grep -qiF "Human-readable artifacts" "$file" || fail "$file does not contain: Human-readable artifacts"
done
for skill in plan-change implement-change verify-change review-change maintain-context; do
  has "$SKILLS/$skill/SKILL.md" "Keep responses minimal and every file you write human-readable"
done

# maintain-context carries general.md in its own folder, so it works installed alone at user level.
[ -f "$COPY" ] || fail "maintain-context has no copy of general.md"
cmp -s "$GENERAL" "$COPY" || fail "$COPY differs from $GENERAL"

# The rules maintain-context puts into a new AGENTS.md are the same words as general.md's.
for rule in "Minimal responses — Fewest words needed. No fluff." \
            "Update context in same session as code changes." \
            "Never assume — If unsure, ask. Decide only what the approved plan or existing codebase conventions settle; ask about everything else." \
            "Human-readable artifacts — All generated files (code, docs, reports, plans, handoffs) must be clear, well-structured, and comprehensible to humans. No machine-optimized or opaque formats."; do
  has "$COPY" "$rule"
  has "$GENERAL" "$rule"
done

# Results live in the chat, so there is no freshness machinery: no timestamps, hashes or file scans.
! grep -rniE 'sha-?256|fingerprint|node - |newermt|Freshness|Ran: <time>' "$SKILLS" || fail "a skill still has a freshness check"
for skill in implement-change verify-change review-change; do
  has "$SKILLS/$skill/completion-evidence.md" "run it again"
done

# Subagents are optional: the always-on rule and the one skill that can use one say so.
has "$GENERAL" "only where the harness has one"
has "$GENERAL" "main agent"
has "$SKILLS/review-change/SKILL.md" "where the harness has one"
has "$SKILLS/review-change/SKILL.md" "main agent (not independent)"
! grep -rqF "Team-of-Subagents Model" "$GENERAL" || fail "general.md still requires a team of subagents"

# Review fixes in the shared completion-evidence copies: a plan that is
# done is still approved, and failures are accepted in Decisions.
for skill in implement-change verify-change review-change; do
  f="$SKILLS/$skill/completion-evidence.md"
  has "$f" "or \`done on <date>\`"
  has "$f" "recorded in the plan's \`## Decisions\`"
done


# PR #25 review 4: not-applicable approval has a home when there is no plan.md.
for skill in implement-change verify-change review-change; do
  has "$SKILLS/$skill/completion-evidence.md" "in the chat when there is no \`plan.md\`"
done

# #16 N10: unsupported consumers are blocked until the user has run their checks (#29); not-applicable
# only for a change with no consumer; passed needs every browser and API scenario.
for skill in implement-change verify-change review-change; do
  f="$SKILLS/$skill/completion-evidence.md"
  ! grep -qF "not a web app" "$f" || fail "$f still makes a non-web repo not-applicable"
  has "$f" "is \`blocked\`, not verified"
  has "$f" "only for a change with no consumer"
  has "$f" "every browser and API scenario ran and passed"
done

# #16 protect: implementation alone is never done.
for skill in implement-change verify-change review-change; do
  has "$SKILLS/$skill/completion-evidence.md" "implemented, awaiting verification"
done

# #29: a step that runs code and cannot run here is never skipped silently. The three skills that run
# code carry one Rules bullet with the same words.
first=""
for skill in plan-change implement-change verify-change; do
  f="$SKILLS/$skill/SKILL.md"
  for text in "- Before a step that runs code (a reproduction, a test, a check, the app), check it can run here." \
              "never skip it silently" "say what is missing" "pastes the output" "or stop" \
              "\`ai-workspace/context/environments.md\`" "ask every time" "never production" \
              "a short result" "never the full output" "<redacted>" "What nobody ran is not verified"; do
    has "$f" "$text"
  done
  text=$(grep -F -- "- Before a step that runs code" "$f" | head -1)
  if [ -z "$first" ]; then first="$text"; else [ "$text" = "$first" ] || fail "$f differs on the rule: Before a step that runs code"; fi
done
# #29: where it ran is recorded; user-run evidence counts only with the pasted output of the exact
# commands; what nobody ran is not verified; no secret and no full output reaches a file.
for skill in implement-change verify-change review-change; do
  f="$SKILLS/$skill/completion-evidence.md"
  for text in "**Where it ran:**" "exact commands" "\`user-run\`" "What nobody ran is not verified" \
              "A statement with no output is not evidence" "A browser scenario is never \`user-run\`" \
              "recorded \`user-run\` or other-environment evidence" "until the user has run them" \
              "<redacted>" "a short result" "never the full output"; do
    has "$f" "$text"
  done
  # #29 addendum 1: an empty scenario list passes only for a change whose every listed check has a
  # recorded user-run pass; the passed line says the listed checks passed and where evidence may come from.
  ! grep -qF "empty list, a blocked scenario" "$f" || fail "$f still lets no empty scenario list pass"
  has "$f" "An empty list cannot pass either"
  has "$f" "can pass once every listed check has a recorded \`user-run\` pass"
  has "$f" "supports passed, each where its skill allows"
done

# PR #25 review 4: general.md yields to a skill that gives a plan in the chat or writes a file.
has "$GENERAL" "unless a skill says to give it in the chat"
has "$GENERAL" "unless the user asks for one or a skill creates it"

# #32 protect: code rule 8 keeps its shared-copy option and example, and names no search tool.
for skill in implement-change review-change; do
  f="$SKILLS/$skill/code-rules.md"
  has "$f" "or reuse one shared copy"
  has "$f" "Good: form and API both use one \`MAX_NAME_LENGTH\`."
  ! grep -F '| 8 |' "$f" | grep -qE 'grep|\brg\b|ripgrep|\bag ' || fail "$f rule 8 names a search tool"
done

# #32: code rule 8 searches the repo, starting from the plan's Context instead of stopping there.
for skill in implement-change review-change; do
  f="$SKILLS/$skill/code-rules.md"
  has "$f" "search the repo for the value or condition the diff changes"
  has "$f" "Starting from the places the plan's Context lists"
  ! grep -qF "every place the plan's Context says" "$f" || fail "$f rule 8 still limits the scope to the plan's Context"
done
echo PASS
