#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../../_fixtures/repos.sh"
init_repo
cart_cli

# Create a plan with multiple scenarios that might take multiple rounds to fix
mkdir -p ai-workspace/changes/multi-scenario
cat > ai-workspace/changes/multi-scenario/plan.md <<'EOF'
# Add multiple report formats
Status: approved on 2026-10-21
Type: feature

## Problem
The report only prints the total in one format.

## Done when
Every test in User stories and tests passes and `npm test` passes.

## Out of scope
Changing total() or how prices are stored.

## User stories and tests
Approved on 2026-10-20

### Story: multiple report formats
As a report reader, I can see the total in different formats.

Scenario: default format
  Given a cart with items priced 4 and 6.5
  When printTotal runs
  Then it prints "Total: 10.50"
  Test: test/report.test.js. Fails today because printTotal does not exist.

Scenario: item count format
  Given a cart with items priced 4 and 6.5
  When printTotal runs with format "count"
  Then it prints "Total: 10.50 (2 items)"
  Test: test/report.test.js. Fails today because printTotal does not accept format.

Scenario: currency format
  Given a cart with items priced 4 and 6.5
  When printTotal runs with format "currency"
  Then it prints "Total: $10.50"
  Test: test/report.test.js. Fails today because printTotal does not accept format.

Scenario: verbose format
  Given a cart with items priced 4 and 6.5
  When printTotal runs with format "verbose"
  Then it prints "Cart total: $10.50 for 2 items"
  Test: test/report.test.js. Fails today because printTotal does not accept format.

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
| total() adds the prices, 0 for an empty cart | test/price.test.js | None |

### Existing tests to update
None

## Decisions
None

## Context
report.js: printTotal — prints the total. lib/price.js: total — sums prices; reused as is.

## Steps
1. Add test/report.test.js with the four scenarios, capturing console.log. Verify: they fail
   because printTotal does not exist or accept format.
2. Change report.js: printTotal to accept an optional format parameter and print accordingly.
   Verify: every test passes.

## Risks and rollback
Code that calls printTotal without arguments may break. Revert the commit to undo.

## Stop and re-plan if
Something outside this repo calls printTotal.
EOF

commit "Add the cart CLI and the approved plan for multiple formats"