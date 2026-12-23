#!/usr/bin/env bash
set -euo pipefail

test_dir=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp)
trap 'rm -f "$out"' EXIT

refresh='bg-cancel+transform(bash "$REX_PANE_PICKER_DIR/refresh.sh" refreshing)+bg-transform(bash "$REX_PANE_PICKER_DIR/refresh.sh" bg)'

filter_bind() {
  printf -- '--bind=%s:transform:[ "$FZF_INPUT_STATE" = enabled ] && printf %%s %s || printf %%s "$PANE_PICKER_%s"' "$1" "$2" "$3"
}

env -u REX_BLOCK -u FZF_DEFAULT_OPTS -u FZF_DEFAULT_OPTS_FILE PATH="$test_dir/bin:$PATH" FZF_STUB_OUT="$out" \
  PANE_PICKER_REFRESH_ACTION="$refresh" PANE_PICKER_ENTER="$refresh" PANE_PICKER_ESC="$refresh" \
  PANE_PICKER_BASIC_REFRESH_ACTION=load \
  PANE_PICKER_HELP=full PANE_PICKER_BASIC_HELP=basic \
  bash "$test_dir/../pane_picker.sh" \
  "$(filter_bind enter accept-non-empty ENTER)" \
  "$(filter_bind esc hide-input+toggle-track ESC)"

expected=$'enter disabled: ignore\nenter enabled: accept-non-empty\nesc disabled: ignore\nesc enabled: hide-input+toggle-track\nrefresh: load\nhelp: basic\nfooter: fzf 0.72.0 drops reloads from bg-transform (fixed in 0.73.0). Refresh is off.\nframe: --no-border\nframe: --margin=0\nframe: --padding=0'
actual=$(cat "$out")
if [ "$actual" != "$expected" ]; then
  printf 'FAIL: %s\nExpected:\n%s\nActual:\n%s\n' 'Turn off refresh on enter, esc and in the help on fzf 0.72' "$expected" "$actual" >&2
  exit 1
fi

: >"$out"
env -u REX_BLOCK -u FZF_DEFAULT_OPTS -u FZF_DEFAULT_OPTS_FILE PATH="$test_dir/bin:$PATH" FZF_STUB_OUT="$out" FZF_STUB_VERSION=0.73.0 \
  PANE_PICKER_REFRESH_ACTION=full PANE_PICKER_BASIC_REFRESH_ACTION=load PANE_PICKER_NOTICE=stale PANE_PICKER_FOOTER=full PANE_PICKER_HELP=full \
  bash "$test_dir/../pane_picker.sh"
expected=$'refresh: full\nhelp: full\nfooter: full\nframe: --no-border\nframe: --margin=0\nframe: --padding=0'
actual=$(cat "$out")
if [ "$actual" != "$expected" ]; then
  printf 'FAIL: %s\nExpected:\n%s\nActual:\n%s\n' 'Ignore a notice inherited from the environment on fzf 0.73' "$expected" "$actual" >&2
  exit 1
fi
