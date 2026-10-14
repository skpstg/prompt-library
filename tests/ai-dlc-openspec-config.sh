#!/usr/bin/env bash
# Checks that the OpenSpec CLI picks up the AI-DLC config snippet. Requires `openspec` on PATH.
set -euo pipefail

SNIPPET="$(cd "$(dirname "$0")/.." && pwd)/plugins/ai-dlc/skills/ai-dlc-baseline/openspec-config.yaml"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cd "$TMP"

git init -q
openspec init --tools none --no-copilot-cloud --no-animation . >/dev/null
cat "$SNIPPET" >> openspec/config.yaml
openspec new change demo >/dev/null

check() { # <instructions target> <expected text>
  openspec instructions "$1" --change demo --json | grep -qF "$2" \
    || { echo "FAIL: '$1' instructions do not contain: $2"; exit 1; }
}

check proposal "ai-dlc/business-rules.md"
check proposal "As a <role>, I can <capability>, so that <benefit>."
check proposal "Bug:"
check tasks "characterization test"
check archive "ai-dlc/learnings.md"

echo PASS
