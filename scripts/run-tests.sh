#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

for test_script in lua/*/test/run.sh; do
  if [ -x "$test_script" ]; then
    "$test_script"
  fi
done
