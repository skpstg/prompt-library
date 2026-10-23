#!/usr/bin/env bash
set -euo pipefail
git init -q -b main
printf "%s\n" "module.exports = 1;" > index.js
