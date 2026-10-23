#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../../_fixtures/repos.sh"
init_repo
cart_cli
commit "Add the cart report"
git checkout -qb feature/empty-cart
empty_cart_plan
return_null_for_empty_cart
commit "Return null total for an empty cart"
