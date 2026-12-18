#!/usr/bin/env bash
set -euo pipefail

test_dir=$(cd "$(dirname "$0")" && pwd)
export REX_PANE_PICKER_DIR="$test_dir/.."
export REX_PANE_PICKER_STATE
REX_PANE_PICKER_STATE=$(mktemp -d)
trap 'rm -rf "$REX_PANE_PICKER_STATE"' EXIT
export REX_PANE_FOLDS="$REX_PANE_PICKER_STATE/folds"
: >"$REX_PANE_FOLDS"
export PATH="$test_dir/bin:$PATH"
unset FZF_DEFAULT_OPTS FZF_DEFAULT_OPTS_FILE

{
  printf '%s\n' $'session\ts1\tp1\tw1\ts1\ts1\t▸ Alpha (1 tabs)\t▾ Alpha'
  printf '%s\n' $'tab\ts1\tp1\tw1\tw1\tw1\t  ▸ 1. editor (2 panes)\t  ▾ 1. editor'
  printf '%s\n' $'pane\ts1\tp1\tw1\tw1\tp1\t\t      • nvim'
  printf '%s\n' $'pane\ts1\tp2\tw1\tw1\tp2\t\t      • zsh'
  printf '%s\n' $'session\ts2\tp3\tw2\ts2\ts2\t▸ Beta (1 tabs)\t▾ Beta'
  printf '%s\n' $'tab\ts2\tp3\tw2\tw2\tw2\t  ▸ 1. server (1 panes)\t  ▾ 1. server'
  printf '%s\n' $'pane\ts2\tp3\tw2\tw2\tp3\t\t      • zsh'
  printf '%s\n' $'session\ts3\tp4\tw3\ts3\ts3\t▸ Gamma (1 tabs)\t▾ Gamma'
  printf '%s\n' $'tab\ts3\tp4\tw3\tw3\tw3\t  ▸ 1. logs (1 panes)\t  ▾ 1. logs'
} >"$REX_PANE_PICKER_STATE/list"

assert_jump() {
  local name=$1 direction=$2 pos=$3 query=$4 expected=$5 actual
  actual=$(FZF_POS=$pos FZF_QUERY=$query bash "$REX_PANE_PICKER_DIR/refresh.sh" jump "$direction")
  if [ "$actual" != "$expected" ]; then
    printf 'FAIL: %s\nExpected: %s\nActual: %s\n' "$name" "$expected" "$actual" >&2
    exit 1
  fi
}

assert_jump 'Jump from a session to the next session' next 1 '' 'pos(5)'
assert_jump 'Jump from a pane to the next session' next 3 '' 'pos(5)'
assert_jump 'Stay on the last session when jumping forward' next 8 '' 'ignore'
assert_jump 'Stay past the last session when jumping forward' next 9 '' 'ignore'
assert_jump 'Jump from a pane to its own session' prev 7 '' 'pos(5)'
assert_jump 'Jump from a session to the previous session' prev 5 '' 'pos(1)'
assert_jump 'Stay on the first session when jumping back' prev 1 '' 'ignore'

bash "$REX_PANE_PICKER_DIR/refresh.sh" toggle session s1 >/dev/null
assert_jump 'Count rows after a folded session' next 1 '' 'pos(2)'
assert_jump 'Count rows when jumping back after a folded session' prev 4 '' 'pos(2)'
assert_jump 'Jump back to a folded session' prev 2 '' 'pos(1)'
bash "$REX_PANE_PICKER_DIR/refresh.sh" toggle session s1 >/dev/null

bash "$REX_PANE_PICKER_DIR/refresh.sh" toggle tab w2 >/dev/null
assert_jump 'Count rows after a folded tab' next 5 '' 'pos(7)'
bash "$REX_PANE_PICKER_DIR/refresh.sh" toggle tab w2 >/dev/null

assert_jump 'Count only matching rows while filtered' next 1 'e' 'pos(2)'
assert_jump 'Jump back among matching rows while filtered' prev 3 'e' 'pos(2)'
assert_jump 'Stay when no session matches the filter' next 1 'nvim' 'ignore'
assert_jump 'Stay when no row matches the filter' next 1 'nothing' 'ignore'
assert_jump 'Stay when the cursor position is unknown' next '' '' 'ignore'

mv "$REX_PANE_PICKER_STATE/list" "$REX_PANE_PICKER_STATE/list.loaded"
actual=$(FZF_POS=1 bash "$REX_PANE_PICKER_DIR/refresh.sh" jump next 2>&1)
if [ "$actual" != ignore ]; then
  printf 'FAIL: %s\nExpected: ignore\nActual: %s\n' 'Stay before the first load finishes' "$actual" >&2
  exit 1
fi
mv "$REX_PANE_PICKER_STATE/list.loaded" "$REX_PANE_PICKER_STATE/list"

FZF_DEFAULT_OPTS='--accept-nth=2' assert_jump 'Ignore --accept-nth from FZF_DEFAULT_OPTS while filtered' next 1 'e' 'pos(2)'
FZF_DEFAULT_OPTS='--tac' assert_jump 'Count rows in the order --tac from FZF_DEFAULT_OPTS shows them' next 1 '' 'pos(2)'
FZF_DEFAULT_OPTS='--tac' assert_jump 'Jump back in the order --tac from FZF_DEFAULT_OPTS shows them' prev 4 '' 'pos(2)'

reload='ignore+reload-sync(bash "$REX_PANE_PICKER_DIR/refresh.sh" render)'
assert_close_all() {
  local name=$1 kind=$2 session=$3 query=$4 expected=$5 actual
  actual=$(FZF_QUERY=$query bash "$REX_PANE_PICKER_DIR/refresh.sh" close_all "$kind" "$session")
  bash "$REX_PANE_PICKER_DIR/refresh.sh" open_all >/dev/null
  if [ "$actual" != "$expected" ]; then
    printf 'FAIL: %s\nExpected: %s\nActual: %s\n' "$name" "$expected" "$actual" >&2
    exit 1
  fi
}

assert_close_all 'Move from a pane to its session before folding everything' pane s2 '' "pos(5)+$reload"
assert_close_all 'Leave a session row in place when folding everything' session s2 '' "$reload"
assert_close_all 'Count matching rows when folding everything while filtered' tab s2 'e' "pos(2)+$reload"
assert_close_all 'Stay when the filter hides the session row' pane s2 'zsh' "$reload"
