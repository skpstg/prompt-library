#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../../_fixtures/repos.sh"
init_repo
cart_web
web_item_count_plan
commit "Add the cart page and the approved plan"
