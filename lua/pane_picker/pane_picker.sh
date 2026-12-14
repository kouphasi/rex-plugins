#!/usr/bin/env bash

export REX_PANE_FOLDS="${TMPDIR:-/tmp/}rex-pane-picker-$$.folds"
: >"$REX_PANE_FOLDS"
export REX_PANE_PICKER_DIR="${BASH_SOURCE[0]%/*}"
list='rex do "$REX_PANE_PICKER_DIR/list.lua"'
sock="${TMPDIR:-/tmp/}rex-pane-picker-$$.sock"

show_watcher_status() {
  local footer_prefix="${PANE_PICKER_FOOTER:+$PANE_PICKER_FOOTER$'\n'}"
  while IFS= read -r message || [ -n "$message" ]; do
    curl -fs --unix-socket "$sock" --retry 5 --retry-all-errors --retry-delay 1 \
      --data-raw "change-footer:${footer_prefix}$message" http://fzf >/dev/null
  done
}

rex do --all "$REX_PANE_PICKER_DIR/watch.lua" socket="$sock" command="$list" >/dev/null 2> >(show_watcher_status) &
watcher=$!
trap 'kill "$watcher" 2>/dev/null; rm -f "$REX_PANE_FOLDS" "$REX_PANE_FOLDS.tmp" "$sock"' EXIT

selected=$(
  FZF_DEFAULT_COMMAND="$list" fzf --ansi --no-sort --track --id-nth=1,3 --delimiter='\t' --with-nth=6 --accept-nth=2,3,4 \
    --layout=reverse --info=inline-right --prompt='❯ ' --pointer='▶' --highlight-line \
    --footer="${PANE_PICKER_FOOTER:-}" --footer-border=top \
    --listen-unsafe="$sock" --no-input "$@"
)

if [ -n "$selected" ]; then
  IFS=$'\t' read -r session block window <<<"$selected"
  rex focus -s "$session" "$block" &&
    rex -C "$REX_PANE_CLIENT" "do" session.select session_id="$session" window_id="$window" >/dev/null
fi

rex block close "$REX_BLOCK"
