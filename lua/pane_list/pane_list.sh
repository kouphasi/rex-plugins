#!/usr/bin/env bash

export REX_PANE_FOLDS="${TMPDIR:-/tmp/}rex-pane-list-$$.folds"
: >"$REX_PANE_FOLDS"
# shellcheck disable=SC2016
list='rex do pane_list_lines collapsed="$(tr "\n" " " <"$REX_PANE_FOLDS")" | jq -r .'
sock="${TMPDIR:-/tmp/}rex-pane-list-$$.sock"

filter='select(
  (.type | IN("session_created", "session_destroyed"))
  or (.type == "session_event" and (
    (.payload.event.type | IN("session_view_changed", "window_created", "window_closed", "block_created", "block_closed"))
    or (.payload.event.type == "block_event"
      and .payload.event.payload.block_id != env.REX_BLOCK
      and (.payload.event.payload.name
        | IN("title_changed", "process_changed", "pwd_changed", "program_status_changed", "program_status_removed")))
  ))
) | 1'

rex events --all --json | jq --unbuffered "$filter" | while read -r _; do
  while read -r -t 0.3 _; do :; done
  curl -sf --unix-socket "$sock" -XPOST http://fzf -d "reload:$list" >/dev/null 2>&1 || :
done &
watcher=$!
trap 'kill "$watcher" 2>/dev/null; rm -f "$REX_PANE_FOLDS" "$REX_PANE_FOLDS.tmp"' EXIT

read -ra bindings <<<"${REX_PANE_KEYS:-}"

# shellcheck disable=SC2016
toggle='if grep -qxF {5} "$REX_PANE_FOLDS"; then grep -vxF {5} "$REX_PANE_FOLDS" >"$REX_PANE_FOLDS.tmp"; mv "$REX_PANE_FOLDS.tmp" "$REX_PANE_FOLDS"; else echo {5} >>"$REX_PANE_FOLDS"; fi'

keys=''
for b in "${bindings[@]}"; do
  case "${b%%=*}" in enter | esc) ;; *) keys="${keys:+$keys,}${b%%=*}" ;; esac
done

fzf_action() {
  case "$1" in
  down | up) echo "$1" ;;
  select) echo accept ;;
  toggle) echo "execute-silent($toggle)+reload:$list" ;;
  filter) echo "show-input+unbind($keys)" ;;
  quit) echo abort ;;
  *) return 1 ;;
  esac
}

export PANE_LIST_ENTER=ignore PANE_LIST_ESC=ignore
binds=()
for b in "${bindings[@]}"; do
  key=${b%%=*} name=${b#*=}
  if ! action=$(fzf_action "$name"); then
    echo "pane_list: unknown action '$name' in keys. Press Enter to close." >&2
    read -r
    rex block close "$REX_BLOCK"
    exit 1
  fi
  case "$key" in
  enter) PANE_LIST_ENTER=$action ;;
  esc) PANE_LIST_ESC=$action ;;
  *) binds+=(--bind "$key:$action") ;;
  esac
done
back="[ \"\$FZF_INPUT_STATE\" = enabled ] && echo 'hide-input+rebind($keys)' ||"
binds+=(
  --bind "enter:transform:$back printf %s \"\$PANE_LIST_ENTER\""
  --bind "esc:transform:$back printf %s \"\$PANE_LIST_ESC\""
)

footer=''
for name in select toggle filter quit; do
  ks=''
  for b in "${bindings[@]}"; do
    if [ "${b#*=}" = "$name" ]; then
      ks="${ks:+$ks/}${b%%=*}"
    fi
  done
  [ -z "$ks" ] && continue
  footer="${footer:+$footer | }${name^}: $ks"
done

selected=$(
  FZF_DEFAULT_COMMAND="$list" fzf --ansi --no-sort --track --id-nth=1,3 --delimiter='\t' --with-nth=6 --accept-nth=2,3,4 \
    --layout=reverse --info=inline-right --prompt='❯ ' --pointer='▶' --highlight-line \
    --footer="$footer" --footer-border=top \
    --listen-unsafe="$sock" --no-input "${binds[@]}"
)

if [ -n "$selected" ]; then
  session=$(printf '%s' "$selected" | cut -f1)
  block=$(printf '%s' "$selected" | cut -f2)
  window=$(printf '%s' "$selected" | cut -f3)
  rex focus -s "$session" "$block" &&
    rex -C "$REX_PANE_CLIENT" "do" session.select session_id="$session" window_id="$window" >/dev/null
fi

rex block close "$REX_BLOCK"
