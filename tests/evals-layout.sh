#!/usr/bin/env bash
# Checks every skill has behavioural eval cases that claude plugin eval can run.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"

fail() { echo "FAIL: $1"; exit 1; }

for skill in "$ROOT"/plugins/*/skills/*/; do
  name="$(basename "$skill")"
  [ "$name" = _shared ] && continue
  evals="$(dirname "$(dirname "$skill")")/evals/$name"
  cases=$( (find "$evals" -name prompt.md 2>/dev/null || true) | wc -l)
  [ "$cases" -gt 0 ] || fail "$name has no eval case under $evals"
done

for prompt in $(find "$ROOT"/plugins/*/evals -name prompt.md -not -path '*/results/*'); do
  dir="$(dirname "$prompt")"
  ls "$dir"/graders/*.md >/dev/null 2>&1 || fail "$dir has no grader"
  # /usr/bin/git is blocked in the macOS eval sandbox; the Command Line Tools binary runs.
  grep -qF "/Library/Developer/CommandLineTools/usr/bin/git" "$prompt" || fail "$prompt must say where git is"
done

grep -qF "evals/results/" "$ROOT/.gitignore" || fail ".gitignore must ignore eval results"
grep -qF "claude plugin eval" "$ROOT/CONTRIBUTING.md" || fail "CONTRIBUTING.md must say how to run the evals"

echo PASS
