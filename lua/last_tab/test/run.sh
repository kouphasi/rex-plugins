#!/usr/bin/env bash
set -euo pipefail

test_dir=$(cd "$(dirname "$0")" && pwd)
rex do "$test_dir/last_tab_test.lua" dir="$test_dir/.."
printf 'last_tab tests passed\n'
