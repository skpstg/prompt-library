#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../.."

for plugin in . plugins/*/; do
  claude plugin validate "$plugin"
done

for check in tests/*.sh; do
  printf '\n== %s ==\n' "$check"
  bash "$check"
done
