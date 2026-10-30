#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../../_fixtures/repos.sh"
init_repo
cart_web
web_item_count_plan
# Create approved test plan for the web item count change
mkdir -p ai-workspace/changes/item-count
cat > ai-workspace/changes/item-count/test-plan.md <<'EOF'
# Test plan: Show the item count next to the cart total
Status: approved on 2026-10-21
Plan: ../plan.md

## Scope
Consumer: browser: The cart page at http://localhost:4173 shows the total; the change modifies public/index.html #total.
Base: main. Head: main plus uncommitted changes.

| Changed file: symbol | Reaches the user through | Scenario |
|---|---|---|
| public/index.html: #total | Cart page | several items |

## Scenarios

### 1. several items
Source: plan story "item count on the cart page"
Setup outside the UI: None

  Given a cart with Tea, Cake and Jam
  When the shopper opens the cart page
  Then the page shows "Total: 12.50 (3 items)"
EOF
commit "Add the cart page, approved plan, and approved test plan"