#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../../_fixtures/repos.sh"
init_repo
cart_cli
commit "Add the cart report"
git checkout -qb feature/item-count
add_item_count
commit "Show the item count in the report"
