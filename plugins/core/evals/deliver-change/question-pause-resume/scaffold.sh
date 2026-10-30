#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../../_fixtures/repos.sh"
init_repo
cart_cli
format_helper_plan
commit "Add the cart CLI and the approved plan for format helper"