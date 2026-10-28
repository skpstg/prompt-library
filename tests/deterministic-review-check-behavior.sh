#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$ROOT/plugins/core/skills/review-change/scripts/check-rules.py"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
REPO="$TMP/repo"
mkdir -p "$REPO"
cd "$REPO"
git init -q
git config user.email t@t.com
git config user.name t
echo "base" > README.md
git add README.md
git commit -q -m base

mkdir -p src
printf 'x = 1\nconsole.log("hi")\n' > src/a.py

printf 'y = 2  # except: pass\n' > src/b.py

printf 'def f():\n    if True:\n        if True:\n            if True:\n                x=1\n' > src/c.py

printf '{\n  "name": "x",\n  "dependencies": {\n    "foo": "1.0"\n  }\n}\n' > package.json

git add -A

out=$(python3 "$SCRIPT" --repo "$REPO" 2>&1) || true
echo "$out"
echo "$out" | grep -q "debug leftover" || { echo "FAIL debug not detected"; exit 1; }
echo "$out" | grep -q "nesting depth" || { echo "FAIL nesting not detected"; exit 1; }
# manifest new dep detection
echo "$out" | grep -qi "dependenc" || { echo "FAIL dep not detected"; exit 1; }
echo PASS
