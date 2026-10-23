#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../../_fixtures/repos.sh"
init_repo
cart_cli
item_count_plan "approved on 2026-10-21"
commit "Add the cart report and the approved plan"
