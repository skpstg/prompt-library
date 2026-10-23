#!/usr/bin/env bash
set -euo pipefail
git init -q -b main
mkdir -p openspec ai-dlc
printf "%s\n" "schema: spec-driven" > openspec/config.yaml
printf "%s\n" "Baseline accepted as ground truth on 2026-10-01." > ai-dlc/ACCEPTED.md
printf "%s\n" "module.exports = 1;" > index.js
