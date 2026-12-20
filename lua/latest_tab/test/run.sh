#!/usr/bin/env bash
set -euo pipefail

test_dir=$(cd "$(dirname "$0")" && pwd)
rex do "$test_dir/latest_tab_test.lua" dir="$test_dir/.."
printf 'latest_tab tests passed\n'
