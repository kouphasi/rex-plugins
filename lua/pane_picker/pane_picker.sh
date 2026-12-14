#!/usr/bin/env bash

state=$(mktemp -d "${TMPDIR:-/tmp/}rex-pane-picker.XXXXXX") || exit 1
export REX_PANE_PICKER_STATE="$state"
export REX_PANE_FOLDS="$state/folds"
: >"$REX_PANE_FOLDS"
export REX_PANE_PICKER_DIR="${BASH_SOURCE[0]%/*}"
list='rex do "$REX_PANE_PICKER_DIR/list.lua"'
trap 'rm -rf "$state"' EXIT

selected=$(
  FZF_DEFAULT_COMMAND="$list" fzf --ansi --no-sort --track --id-nth=1,2,6 --delimiter='\t' --with-nth=7 --accept-nth=2,3,4 \
    --layout=reverse --info=inline-right --prompt='❯ ' --pointer='▶' --highlight-line \
    --footer="${PANE_PICKER_FOOTER:-}" --footer-border=top \
    --no-input "$@"
)

if [ -n "$selected" ]; then
  IFS=$'\t' read -r session block window <<<"$selected"
  rex focus -s "$session" "$block" &&
    rex -C "$REX_PANE_CLIENT" "do" session.select session_id="$session" window_id="$window" >/dev/null
fi

rex block close "$REX_BLOCK"
