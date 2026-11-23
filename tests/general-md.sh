#!/usr/bin/env bash
# Checks instructions/base/general.md, which becomes a repo's AGENTS.md: every rule it holds stays.
# Phrases already checked by tests/shared-rules.sh or tests/library-layout.sh are not repeated here.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GENERAL="$ROOT/instructions/base/general.md"
LIMIT_TOKENS=1450  # a repo's AGENTS.md (general.md + its own facts) must stay under 2,000 tokens

fail() { echo "FAIL: $1"; exit 1; }

# Size, estimated as characters / 4.
tokens=$(( $(wc -c < "$GENERAL") / 4 ))
[ "$tokens" -lt "$LIMIT_TOKENS" ] || fail "general.md is about $tokens tokens (limit $LIMIT_TOKENS)"

# §1 has no reversibility tiers, so nothing may refer to them.
! grep -qiF "reversibility tiering" "$GENERAL" || fail "general.md refers to reversibility tiering, which §1 no longer has"

# One phrase per rule, matched case-insensitively.
while IFS= read -r phrase; do
  grep -qiF -- "$phrase" "$GENERAL" || fail "general.md lost the rule containing: $phrase"
done <<'PHRASES'
explicitly override
no matter how small
highest trust first
verify before trusting
missing or conflicting
name the plan line or file you followed
or you cannot tell, ask
and you are confident
mark the one you recommend
which behaviour changes and which must stay
which approach, when more than one is viable
anything others rely on
anything neither the approved plan nor an existing codebase convention settles
actual diff
explicitly approves that action
does not carry forward
read the code or ran it
not evidence
never a line number
go stale
infer intent
cannot reach the user
before acting
commit message body
PR description
not durable
before changing anything
re-check current state
says so
scale
architect/planner
per unit of work
not independent
a separate **QA**
what not to touch
not a brief
multi-agent team
test-first
for the right reason
terminal output
existing suite
if nothing can verify the change
never assert success
reduced scope
no new information
do only what was asked
surface
atomic
KISS/YAGNI/DRY
interactive HTML artifact
scannable
trivial answers
write modular code
even when you expect nothing to change
same change
ask exploring subagents
non-obvious facts
gitignored
never committed
kebab-case
there is no folder yet
only when a skill says to
branch name
PHRASES

echo "PASS: general.md rules"
