#!/usr/bin/env bash
set -euo pipefail

test_dir=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT

rex do "$test_dir/keys_test.lua" dir="$test_dir/.." out="$out"

fail() {
  printf 'FAIL: %s\nExpected:\n%s\nActual:\n%s\n' "$1" "$2" "$3" >&2
  exit 1
}

load_env() {
  local name
  while IFS= read -r name; do
    unset "$name"
  done < <(compgen -e PANE_PICKER_ || true)
  while IFS=$'\t' read -r kind name value; do
    if [ "$kind" = env ]; then
      export "$name=$(printf '%b' "$value")"
    fi
  done <"$out/$1"
}

bind_of() {
  local kind name value
  while IFS=$'\t' read -r kind name value; do
    value=$(printf '%b' "$value")
    if [ "$kind" = arg ] && [[ "$value" == "--bind=$2:"* ]]; then
      printf '%s' "${value#"--bind=$2:"}"
    fi
  done <"$out/$1"
}

assert_equal() {
  [ "$2" = "$3" ] || fail "$1" "$3" "$2"
}

env_of() {
  (
    load_env "$1"
    printf '%s' "${!2:-}"
  )
}

assert_equal 'Jump to the next session with l' "$(bind_of default l)" 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" jump next'
assert_equal 'Jump to the previous session with h' "$(bind_of default h)" 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" jump prev'
assert_equal 'Unbind session jumps while the filter input is shown' "$(bind_of default /)" 'toggle-track+show-input+unbind(/,M,R,h,j,k,l,q,r,space)'
assert_equal 'Split the footer into moves and actions' "$(env_of default PANE_PICKER_FOOTER)" \
  $'Move: j/k | Session: l/h | Toggle: space | Open/Close all: R/M\nSelect: enter | Filter: / | Refresh: r | Quit: q'
assert_equal 'Leave refresh out of the footer for old fzf' "$(env_of default PANE_PICKER_BASIC_FOOTER)" \
  $'Move: j/k | Session: l/h | Toggle: space | Open/Close all: R/M\nSelect: enter | Filter: / | Quit: q'
assert_equal 'Drop the moves line when every move key is turned off' "$(env_of no_moves PANE_PICKER_FOOTER)" \
  'Select: enter | Filter: / | Refresh: r | Quit: q'
