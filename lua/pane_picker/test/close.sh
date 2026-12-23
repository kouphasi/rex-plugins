#!/usr/bin/env bash
set -euo pipefail

test_dir=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
export REX_PANE_PICKER_DIR="$test_dir/.."
export REX_PANE_PICKER_STATE="$out/state"
export REX_PANE_FOLDS="$REX_PANE_PICKER_STATE/folds"
export PANE_PICKER_REFRESH_ACTION=refresh
export REX_STUB_CALLS="$out/calls"
mkdir "$out/bin" "$REX_PANE_PICKER_STATE"
: >"$REX_PANE_FOLDS"

printf '#!/usr/bin/env bash\n' >"$out/bin/rex"
cat >>"$out/bin/rex" <<'STUB'
printf '%s\n' "$*" >>"$REX_STUB_CALLS"
exit "${REX_STUB_STATUS:-0}"
STUB
chmod +x "$out/bin/rex"
export PATH="$out/bin:$PATH"

reload='ignore+reload-sync(bash "$REX_PANE_PICKER_DIR/refresh.sh" render)'

reset_list() {
  : >"$REX_STUB_CALLS"
  {
    printf '%s\n' $'session\ts1\tp1\tw1\ts1\ts1\t▸ Alpha (2 tabs)\t▾ Alpha'
    printf '%s\n' $'tab\ts1\tp1\tw1\tw1\tw1\t  ▸ 1. editor (2 panes)\t  ▾ 1. editor'
    printf '%s\n' $'pane\ts1\tp1\tw1\tw1\tp1\t\tnvim'
    printf '%s\n' $'pane\ts1\tp2\tw1\tw1\tp2\t\tzsh'
    printf '%s\n' $'tab\ts1\tp3\tw2\tw2\tw2\t  ▸ 2. logs (1 panes)\t  ▾ 2. logs'
    printf '%s\n' $'pane\ts1\tp3\tw2\tw2\tp3\t\ttail'
    printf '%s\n' $'session\ts2\tp4\tw3\ts2\ts2\t▸ Beta (1 tabs)\t▾ Beta'
    printf '%s\n' $'tab\ts2\tp4\tw3\tw3\tw3\t  ▸ 1. server (1 panes)\t  ▾ 1. server'
    printf '%s\n' $'pane\ts2\tp4\tw3\tw3\tp4\t\tnode'
  } >"$REX_PANE_PICKER_STATE/list"
}

assert_equal() {
  if [ "$2" != "$3" ]; then
    printf 'FAIL: %s\nExpected:\n%s\nActual:\n%s\n' "$1" "$3" "$2" >&2
    exit 1
  fi
}

close_row() {
  bash "$REX_PANE_PICKER_DIR/refresh.sh" close "$@"
}

rows() {
  cut -f6 "$REX_PANE_PICKER_STATE/list" | paste -sd ' ' -
}

targets() {
  awk -F '\t' '$1 != "pane" { printf "%s%s:%s/%s", sep, $6, $3, $4; sep = " " }' "$REX_PANE_PICKER_STATE/list"
}

reset_list
assert_equal 'Start the refresh before the reload, because fzf drops actions after a tracked reload' "$(close_row pane s1 p1)" "refresh+$reload"
assert_equal 'Close the pane in its own session' "$(cat "$REX_STUB_CALLS")" 'block close -s s1 p1'
assert_equal 'Drop only the closed pane when its tab has others' "$(rows)" 's1 w1 p2 w2 p3 s2 w3 p4'
close_row pane s1 p3 >/dev/null
assert_equal 'Drop the tab when its last pane is closed' "$(rows)" 's1 w1 p2 s2 w3 p4'
close_row pane s2 p4 >/dev/null
assert_equal 'Drop the session when its last pane is closed' "$(rows)" 's1 w1 p2'
close_row pane s1 p2 >/dev/null
assert_equal 'Leave an empty list when the last pane is closed' "$(rows)" ''

reset_list
close_row pane s1 p1 >/dev/null
close_row pane s1 p2 >/dev/null
assert_equal 'Keep the session when its first tab is gone but another remains' "$(rows)" 's1 w2 p3 s2 w3 p4'

reset_list
before=$(cut -f5- "$REX_PANE_PICKER_STATE/list" | sed 3d)
close_row pane s1 p1 >/dev/null
assert_equal 'Point the headers at a remaining pane when theirs is closed' "$(targets)" 's1:p2/w1 w1:p2/w1 w2:p3/w2 s2:p4/w3 w3:p4/w3'
assert_equal 'Keep the text of the remaining rows' "$(cut -f5- "$REX_PANE_PICKER_STATE/list")" "$before"
close_row pane s1 p2 >/dev/null
assert_equal 'Point the session at its next tab when its first tab is gone' "$(targets)" 's1:p3/w2 w2:p3/w2 s2:p4/w3 w3:p4/w3'

reset_list
close_row pane s1 p2 >/dev/null
assert_equal 'Keep the header targets when another pane is closed' "$(targets)" 's1:p1/w1 w1:p1/w1 w2:p3/w2 s2:p4/w3 w3:p4/w3'

reset_list
assert_equal 'Still reload when there is no refresh action' "$(PANE_PICKER_REFRESH_ACTION='' close_row pane s1 p1)" "ignore+$reload"

reset_list
for kind in session tab; do
  assert_equal "Do nothing on a $kind row" "$(close_row "$kind" s1 p1)" ignore
done
assert_equal 'Do not call rex on session and tab rows' "$(cat "$REX_STUB_CALLS")" ''
assert_equal 'Do nothing when the list is empty' "$(close_row '' '' '')" ignore
assert_equal 'Only refresh when the pane could not be closed' "$(REX_STUB_STATUS=3 close_row pane s1 p1)" refresh
assert_equal 'Keep the row when the pane could not be closed' "$(rows)" 's1 w1 p1 p2 w2 p3 s2 w3 p4'
