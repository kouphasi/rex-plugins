#!/usr/bin/env bash
set -euo pipefail

test_dir=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp)
trap 'rm -f "$out"' EXIT

refresh='bg-cancel+change-footer(Refreshing...)+bg-transform:bash "$REX_PANE_PICKER_DIR/refresh.sh"'

filter_bind() {
  printf -- '--bind=%s:transform:[ "$FZF_INPUT_STATE" = enabled ] && printf %%s %s || printf %%s "$PANE_PICKER_%s"' "$1" "$2" "$3"
}

env -u REX_BLOCK -u FZF_DEFAULT_OPTS -u FZF_DEFAULT_OPTS_FILE PATH="$test_dir/bin:$PATH" FZF_STUB_OUT="$out" \
  PANE_PICKER_REFRESH_ACTION="$refresh" PANE_PICKER_ENTER="$refresh" PANE_PICKER_ESC="$refresh" \
  PANE_PICKER_HELP=full PANE_PICKER_BASIC_HELP=basic \
  bash "$test_dir/../pane_picker.sh" \
  "$(filter_bind enter accept-non-empty ENTER)" \
  "$(filter_bind esc hide-input+toggle-track ESC)" \
  "--preview=printf '%s\n' \"\$PANE_PICKER_HELP\""

expected=$'enter disabled: ignore\nenter enabled: accept-non-empty\nesc disabled: ignore\nesc enabled: hide-input+toggle-track\npreview: basic'
actual=$(cat "$out")
if [ "$actual" != "$expected" ]; then
  printf 'FAIL: %s\nExpected:\n%s\nActual:\n%s\n' 'Turn off refresh on enter, esc and in the help on fzf 0.72' "$expected" "$actual" >&2
  exit 1
fi
