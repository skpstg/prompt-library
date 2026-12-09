#!/usr/bin/env bash
# Checks this repo's own AI-DLC context: AGENTS.md keeps its core directives, stays small and points
# to ai-workspace/context/, and every path, link and doc the context names exists.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
AGENTS="$ROOT/AGENTS.md"
CONTEXT="$ROOT/ai-workspace/context"

fail() { echo "FAIL: $1"; exit 1; }

# The core directives keep their exact words.
while IFS= read -r line; do
  grep -qxF -- "$line" "$AGENTS" || fail "AGENTS.md lost or changed: ${line:0:40}"
done <<'EOF'
1. **NO ASSUMPTIONS:** You MUST NOT guess. Find concrete evidence in existing code, documentation, requirements, or other reliable sources for *every* decision. If evidence is missing, you MUST halt and ask the user for clarification.
2. **AVOID COMPLEXITY (KISS, YAGNI, DRY):** Implement the absolute minimum code required. Your code must be simple, clean, maintainable, testable, and debuggable. Every line changed must have a clear justification. Think: "How can I make this simpler with fewer lines?"
3. **COMPREHENSION BEFORE ACTION:** You MUST fully understand the workflow, the intent of the requirement, and the existing code context before making *any* changes.
4. **TEST FIRST, ALWAYS:** Before making ANY functional code or CSS changes (whether fixing a bug or adding a feature), you MUST write a failing test and execute it to prove it fails.
5. **VERIFY FAILURE:** Do NOT write the fix until the failing test has been confirmed in the terminal output. No exceptions.
6. **VERIFY SUCCESS:** Loop until the test passes, ensuring clear, verifiable success criteria are met before considering the task finished.
7. **MODULARITY:** Write modular code. Avoid monolithic functions and classes. Each function should do one thing and do it well.
8. **MINIMAL RESPONSES:** Fewest words needed. No fluff.
9. **HUMAN-READABLE ARTIFACTS:** All generated files (code, docs, reports, plans, handoffs) must be clear, well-structured, and comprehensible to humans. No machine-optimized or opaque formats.
EOF

# The required rules maintain-context adds that the directives do not already state, in general.md's words.
for rule in "Update context in same session as code changes." \
            "Never assume — If unsure, ask. Decide only what the approved plan or existing codebase conventions settle; ask about everything else."; do
  grep -qF -- "$rule" "$AGENTS" || fail "AGENTS.md does not contain: $rule"
done

# AGENTS.md is loaded into every session: under 2,000 tokens, estimated as characters / 4 (the budget in maintain-context's agents-md.md "Size").
tokens=$(( $(wc -c < "$AGENTS") / 4 ))
[ "$tokens" -lt 2000 ] || fail "AGENTS.md is about $tokens tokens (limit 2000)"

[ -f "$CONTEXT/README.md" ] || fail "ai-workspace/context/README.md missing"
grep -qF "ai-workspace/context/README.md" "$AGENTS" || fail "AGENTS.md does not point to ai-workspace/context/README.md"
grep -F '| Instructions |' "$CONTEXT/README.md" | grep -qF "Written into a repo's \`AGENTS.md\` by maintain-context" \
  || fail "ai-workspace/context/README.md Instructions row does not say maintain-context writes the shared rules block"

# Every doc is in the index, and every relative link and backticked repo path resolves.
# A backticked token counts as a path when it has a slash and no spaces; <placeholders> and URLs are skipped.
for doc in $(cd "$CONTEXT" && find . -name '*.md' | sed 's|^\./||'); do
  [ "$doc" = README.md ] || grep -qF "$doc" "$CONTEXT/README.md" || fail "README.md index does not list $doc"
  dir=$(dirname "$CONTEXT/$doc")
  for link in $(grep -oE '\]\([^)#]+' "$CONTEXT/$doc" | sed 's/^](//' | grep -v '://' || true); do
    [ -e "$dir/$link" ] || fail "$doc links to missing $link"
  done
  for path in $(grep -oE '`[A-Za-z0-9._/*-]+`' "$CONTEXT/$doc" | tr -d '`' | grep / || true); do
    compgen -G "$ROOT/${path%/}" > /dev/null || fail "$doc names missing path $path"
  done
done

echo PASS
