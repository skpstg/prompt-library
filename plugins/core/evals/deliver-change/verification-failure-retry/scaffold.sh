#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../../_fixtures/repos.sh"
init_repo
cart_cli
empty_cart_plan
commit "Add the cart CLI and the approved plan for empty cart null"