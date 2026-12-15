#!/usr/bin/env bash
set -euo pipefail

pane() {
  printf 'printf "\\033]0;%s\\007"; exec sleep 3600' "$1"
}

sid=$(rex new demo --cwd "$HOME" --window demo-api --shell=none -- bash -c "$(pane 'demo-api: npm run dev')")
rex window new demo-web -s "$sid" --cwd "$HOME" --focus=false --shell=none -- bash -c "$(pane 'demo-web: vite')" >/dev/null
rex window new demo-db -s "$sid" --cwd "$HOME" --focus=false --shell=none -- bash -c "$(pane 'demo-db: psql')" >/dev/null
printf '%s\n' "$sid"
