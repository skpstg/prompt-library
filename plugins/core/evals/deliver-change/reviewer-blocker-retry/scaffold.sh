#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../../_fixtures/repos.sh"
init_repo
cart_cli
currency_symbol_plan
commit "Add the cart CLI and the approved plan for currency symbol"