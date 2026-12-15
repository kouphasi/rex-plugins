#!/usr/bin/env bash

fzf_version=$(fzf --version 2>/dev/null)
fzf_version=${fzf_version%% *}
IFS=. read -r major minor _ <<<"$fzf_version"
footer=${PANE_PICKER_FOOTER:-}
refresh_binds=()
if [[ "$major" =~ ^[0-9]+$ && "$minor" =~ ^[0-9]+$ ]] && ((major == 0 && minor < 73)); then
  footer="fzf $fzf_version drops reloads from bg-transform (fixed in 0.73.0). Refresh and fold are off."
  if [ -n "${PANE_PICKER_BASIC_FOOTER:-}" ]; then
    footer+=$'\n'"$PANE_PICKER_BASIC_FOOTER"
  fi
elif [ -n "${PANE_PICKER_REFRESH_BINDS:-}" ]; then
  while IFS= read -r bind; do
    refresh_binds+=("$bind")
  done <<<"$PANE_PICKER_REFRESH_BINDS"
fi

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
    --footer="$footer" --footer-border=top \
    --no-input "$@" "${refresh_binds[@]}"
)

if [ -n "$selected" ]; then
  IFS=$'\t' read -r session block window <<<"$selected"
  rex focus -s "$session" "$block" &&
    rex -C "$REX_PANE_CLIENT" "do" session.select session_id="$session" window_id="$window" >/dev/null
fi

rex block close "$REX_BLOCK"
