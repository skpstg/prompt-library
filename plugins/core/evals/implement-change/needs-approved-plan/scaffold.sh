#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../../_fixtures/repos.sh"
init_repo
cart_cli
item_count_plan "draft"
commit "Add the cart report and a draft plan"
