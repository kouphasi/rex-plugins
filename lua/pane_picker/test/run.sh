#!/usr/bin/env bash
set -euo pipefail

export REX_PANE_PICKER_DIR
REX_PANE_PICKER_DIR=$(cd "$(dirname "$0")/.." && pwd)
export REX_PANE_PICKER_STATE
REX_PANE_PICKER_STATE=$(mktemp -d)
trap 'rm -rf "$REX_PANE_PICKER_STATE"' EXIT
export REX_PANE_FOLDS="$REX_PANE_PICKER_STATE/folds"
: >"$REX_PANE_FOLDS"

snapshot="$REX_PANE_PICKER_STATE/list"
{
  printf '%s\n' $'session\ts1\tp1\tw1\ts1\ts1\t▸ First session (2 tabs)\t▾ First session'
  printf '%s\n' $'tab\ts1\tp1\tw1\tw1\tw1\t  ▸ First tab%09%2509 (2 panes)\t  ▾ First tab\t%09'
  printf '%s\n' $'pane\ts1\tp1\tw1\tw1\tp1\t\t      • First pane'
  printf '%s\n' $'pane\ts1\tp2\tw1\tw1\tp2\t\t      • Second pane'
  printf '%s\n' $'tab\ts1\tp3\tw2\tw2\tw2\t  ▸ Second tab (1 panes)\t  ▾ Second tab'
  printf '%s\n' $'pane\ts1\tp3\tw2\tw2\tp3\t\t      • Third pane'
} >"$snapshot"

render() {
  bash "$REX_PANE_PICKER_DIR/refresh.sh" render
}

toggle() {
  bash "$REX_PANE_PICKER_DIR/refresh.sh" toggle "$@" >/dev/null
}

assert_render() {
  local actual
  actual=$(render | cut -f7-)
  if [ "$actual" != "$2" ]; then
    printf 'FAIL: %s\nExpected:\n%s\nActual:\n%s\n' "$1" "$2" "$actual" >&2
    exit 1
  fi
}

toggle tab w1
assert_render 'Show the pane count for a folded tab' $'▾ First session\n  ▸ First tab\t%09 (2 panes)\n  ▾ Second tab\n      • Third pane'
toggle session s1
assert_render 'Show the tab count for a folded session' '▸ First session (2 tabs)'
toggle session s1
actual=$(bash "$REX_PANE_PICKER_DIR/refresh.sh" toggle tab w2)
toggle tab w2
if [[ "$actual" != ignore+reload-sync\(* ]]; then
  printf 'FAIL: %s\nExpected: ignore+reload-sync(...)\nActual: %s\n' 'Report a fold so gg starts over, because reload-sync leaves FZF_ACTION as it was' "$actual" >&2
  exit 1
fi
actual=$(bash "$REX_PANE_PICKER_DIR/refresh.sh" toggle pane w1)
if [ "$actual" != ignore ]; then
  printf 'FAIL: %s\nExpected: ignore\nActual: %s\n' 'Report an action on a pane row so gg starts over' "$actual" >&2
  exit 1
fi
assert_render 'Preserve tab folds and ignore toggles on pane rows' $'▾ First session\n  ▸ First tab\t%09 (2 panes)\n  ▾ Second tab\n      • Third pane'
toggle tab w1
toggle tab w1
toggle tab w1
assert_render 'Apply every toggle to the same row' "$(cut -f8- "$snapshot")"

bash "$REX_PANE_PICKER_DIR/test/old_fzf.sh"

bash "$REX_PANE_PICKER_DIR/test/keys.sh"

bash "$REX_PANE_PICKER_DIR/test/jump.sh"
