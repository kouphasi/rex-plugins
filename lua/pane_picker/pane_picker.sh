#!/usr/bin/env bash

export REX_PANE_FOLDS="${TMPDIR:-/tmp/}rex-pane-picker-$$.folds"
: >"$REX_PANE_FOLDS"
export REX_PANE_PICKER_DIR="${BASH_SOURCE[0]%/*}"
list='rex do "$REX_PANE_PICKER_DIR/list.lua"'
sock="${TMPDIR:-/tmp/}rex-pane-picker-$$.sock"

rex do --all "$REX_PANE_PICKER_DIR/watch.lua" socket="$sock" command="$list" >/dev/null &
watcher=$!
trap 'kill "$watcher" 2>/dev/null; rm -f "$REX_PANE_FOLDS" "$REX_PANE_FOLDS.tmp" "$sock"' EXIT

selected=$(
  FZF_DEFAULT_COMMAND="$list" fzf --ansi --no-sort --track --id-nth=1,3 --delimiter='\t' --with-nth=6 --accept-nth=2,3,4 \
    --layout=reverse --info=inline-right --prompt='❯ ' --pointer='▶' --highlight-line \
    --footer-border=top \
    --listen-unsafe="$sock" --no-input "$@"
)

if [ -n "$selected" ]; then
  IFS=$'\t' read -r session block window <<<"$selected"
  rex focus -s "$session" "$block" &&
    rex -C "$REX_PANE_CLIENT" "do" session.select session_id="$session" window_id="$window" >/dev/null
fi

rex block close "$REX_BLOCK"
