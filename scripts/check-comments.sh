#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

comments=$(
  {
    git ls-files '*.lua' | while read -r f; do
      sed -E 's/"([^"\\]|\\.)*"//g; s/'"'"'([^'"'"'\\]|\\.)*'"'"'//g' "$f" | grep -n -e '--' | sed "s|^|$f:|" || true
    done
    git ls-files '*.sh' '.githooks/*' | xargs grep -n -E '^[[:space:]]*#' /dev/null | grep -v -E ':1:#!|# shellcheck ' || true
  }
)
if [ -n "$comments" ]; then
  echo "Comments are not allowed. Record the reason in an ADR instead:" >&2
  echo "$comments" >&2
  exit 1
fi
