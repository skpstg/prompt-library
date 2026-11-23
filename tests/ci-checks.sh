#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RUNNER="$ROOT/.github/scripts/check.sh"
WORKFLOW="$ROOT/.github/workflows/checks.yml"

fail() { echo "FAIL: $1"; exit 1; }

[ -f "$RUNNER" ] || fail "missing .github/scripts/check.sh"

# The workflow runs on every pull request and every push to main.
# The lines under a trigger of the workflow, up to the next key at its level or above.
trigger() { awk -v key="  $1:" '$0 == key {on=1; next} /^ {0,2}[^ ]/ {on=0} on' "$WORKFLOW"; }
grep -qx '  pull_request:' "$WORKFLOW" || fail "checks.yml no longer runs on pull requests"
grep -qx '  push:' "$WORKFLOW" || fail "checks.yml no longer runs on pushes"
trigger push | grep -qx '      - main' || fail "checks.yml no longer runs on pushes to main"
# A change to the installed copy of the skills alone starts no run: the checks do not read it.
for event in pull_request push; do
  trigger "$event" | grep -qx '    paths-ignore:' || fail "checks.yml $event has no paths-ignore"
  for path in '.agents/skills/**' '.claude/skills'; do
    trigger "$event" | grep -qxF "      - \"$path\"" || fail "checks.yml $event does not ignore $path"
  done
done

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/repo/.github/scripts" "$TMP/repo/plugins/ai-dlc" \
  "$TMP/repo/plugins/core" "$TMP/repo/tests" "$TMP/bin" "$TMP/outside"
cp "$RUNNER" "$TMP/repo/.github/scripts/check.sh"

cat > "$TMP/bin/claude" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
printf '%s %s %s\n' "$1" "$2" "${3%/}" >> "$CHECK_LOG"
if [ "$3" = "${FAIL_PLUGIN:-}" ]; then exit 7; fi
SH
chmod +x "$TMP/bin/claude"

cat > "$TMP/repo/tests/first.sh" <<'SH'
printf '%s\n' first >> "$CHECK_LOG"
exit "${FAIL_TEST:-0}"
SH
cat > "$TMP/repo/tests/last.sh" <<'SH'
printf '%s\n' last >> "$CHECK_LOG"
SH

export PATH="$TMP/bin:$PATH"
export CHECK_LOG="$TMP/check.log"

run_checks() {
  (cd "$TMP/outside" && bash "$TMP/repo/.github/scripts/check.sh")
}

run_checks > "$TMP/output" 2>&1 || { cat "$TMP/output"; fail "passing checks failed"; }
printf '%s\n' 'plugin validate .' 'plugin validate plugins/ai-dlc' \
  'plugin validate plugins/core' first last | sort > "$TMP/expected"
sort "$CHECK_LOG" > "$TMP/actual"
diff -u "$TMP/expected" "$TMP/actual" || fail "not every validator and test ran"

if FAIL_PLUGIN=. run_checks > "$TMP/output" 2>&1; then
  fail "a failed plugin validator was ignored"
fi

if FAIL_TEST=7 run_checks > "$TMP/output" 2>&1; then
  fail "a failed test was masked by a later passing test"
fi

echo PASS
