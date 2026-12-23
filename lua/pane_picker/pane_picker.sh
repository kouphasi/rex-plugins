#!/usr/bin/env bash

fzf_version=$(fzf --version 2>/dev/null)
fzf_version=${fzf_version%% *}
IFS=. read -r major minor _ <<<"$fzf_version"
binds=${PANE_PICKER_REFRESH_BINDS:-}
PANE_PICKER_NOTICE=
if [[ "$major" =~ ^[0-9]+$ && "$minor" =~ ^[0-9]+$ ]] && ((major == 0 && minor < 73)); then
  binds=${PANE_PICKER_OLD_FZF_BINDS:-}
  for key in ENTER ESC; do
    var=PANE_PICKER_$key
    if [ -n "${PANE_PICKER_REFRESH_ACTION:-}" ] && [ "${!var:-}" = "$PANE_PICKER_REFRESH_ACTION" ]; then
      export "$var=ignore"
    fi
  done
  PANE_PICKER_REFRESH_ACTION=${PANE_PICKER_BASIC_REFRESH_ACTION:-}
  PANE_PICKER_NOTICE="fzf $fzf_version drops reloads from bg-transform (fixed in 0.73.0). Refresh is off."
  PANE_PICKER_FOOTER=${PANE_PICKER_BASIC_FOOTER:-}
  PANE_PICKER_HELP=${PANE_PICKER_BASIC_HELP:-}
fi
export PANE_PICKER_NOTICE PANE_PICKER_FOOTER PANE_PICKER_HELP PANE_PICKER_REFRESH_ACTION
initial_footer=${PANE_PICKER_FOOTER:-}
if [ -n "$PANE_PICKER_NOTICE" ]; then
  initial_footer=$PANE_PICKER_NOTICE${initial_footer:+$'\n'"$initial_footer"}
fi
fzf_binds=()
while IFS= read -r bind; do
  [ -n "$bind" ] && fzf_binds+=("$bind")
done <<<"$binds"

state=$(mktemp -d "${TMPDIR:-/tmp/}rex-pane-picker.XXXXXX") || exit 1
export REX_PANE_PICKER_STATE="$state"
export REX_PANE_FOLDS="$state/folds"
: >"$REX_PANE_FOLDS"
export REX_PANE_PICKER_DIR="${BASH_SOURCE[0]%/*}"
trap 'rm -rf "$state"' EXIT

selected=$(
  FZF_DEFAULT_COMMAND=: fzf --ansi --no-sort --track --id-nth=1,2,6 --delimiter='\t' --with-nth=7 --accept-nth=2,3,4 \
    --layout=reverse --info=inline-right --prompt='❯ ' --pointer='▶' --highlight-line \
    --footer="$initial_footer" --footer-border=top \
    --no-border --margin=0 --padding=0 --no-input "$@" "${fzf_binds[@]}"
)

if [ -n "$selected" ]; then
  IFS=$'\t' read -r session block window <<<"$selected"
  rex focus -s "$session" "$block" &&
    rex -C "$REX_PANE_CLIENT" "do" session.select session_id="$session" window_id="$window" >/dev/null
fi

if [ -n "${REX_BLOCK:-}" ]; then
  rex block close "$REX_BLOCK"
fi
