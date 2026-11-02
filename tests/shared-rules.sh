#!/usr/bin/env bash
# Checks the rules the always-on instructions and the skills share: concise, human-readable,
# plain-words freshness, subagents only where the harness has them, and one required-rules text.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SKILLS="$ROOT/plugins/core/skills"
GENERAL="$ROOT/instructions/base/general.md"
GUIDE="$SKILLS/maintain-context/agents-md.md"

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

# The rules maintain-context puts into a new AGENTS.md are the same words as general.md's.
for rule in "Minimal responses — Fewest words needed. No fluff." \
            "Update context in same session as code changes." \
            "Never assume — If unsure, ask. Decide only what the approved plan or existing codebase conventions settle; ask about everything else." \
            "Human-readable artifacts — All generated files (code, docs, reports, plans, handoffs) must be clear, well-structured, and comprehensible to humans. No machine-optimized or opaque formats."; do
  has "$GUIDE" "$rule"
  has "$GENERAL" "$rule"
done

# Freshness is stated in plain words: the commit a result covers and whether files changed since.
# No hashes and no scripts in any report.
! grep -rniE 'sha-?256|fingerprint|node - ' "$SKILLS" || fail "a skill still asks for a hash, fingerprint or script"
for skill in implement-change verify-change review-change; do
  has "$SKILLS/$skill/completion-evidence.md" "out of date"
  has "$SKILLS/$skill/completion-evidence.md" "git status"
done

# Subagents are optional: the always-on rule and the one skill that can use one say so.
has "$GENERAL" "only where the harness has one"
has "$GENERAL" "main agent"
has "$SKILLS/review-change/SKILL.md" "where the harness has one"
has "$SKILLS/review-change/SKILL.md" "main agent (not independent)"
! grep -rqF "Team-of-Subagents Model" "$GENERAL" || fail "general.md still requires a team of subagents"

# Review fixes in the shared completion-evidence copies: freshness ignores ai-workspace, a plan that is
# done is still approved, non-web repos have a not-applicable route, and failures are accepted in Decisions.
for skill in implement-change verify-change review-change; do
  f="$SKILLS/$skill/completion-evidence.md"
  has "$f" "':!ai-workspace'"
  has "$f" "or \`done on <date>\`"
  has "$f" "not a web app"
  has "$f" "recorded in the plan's \`## Decisions\`"
done

echo PASS
