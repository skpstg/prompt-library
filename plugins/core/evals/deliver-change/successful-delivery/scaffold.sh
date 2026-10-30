#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../../_fixtures/repos.sh"
init_repo
cart_cli
item_count_plan "approved on 2026-10-21"
# Add browser exception approval for CLI-only app (no page reaches the change)
cat >> ai-workspace/changes/item-count/plan.md <<'EOF'

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| Browser verification | Required (test plan) | Not applicable: no page reaches the change | The approved scope is a CLI report; verify-change traces no UI flow from the changed code. Approved on 2026-10-21. |
EOF
commit "Add the cart report and the approved plan with browser exception"