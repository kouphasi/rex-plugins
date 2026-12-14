#!/usr/bin/env bash

snapshot=$(mktemp "$REX_PANE_PICKER_STATE/list.XXXXXX") || exit 1
printf "\rRefreshing..." >&2
if rex do "$REX_PANE_PICKER_DIR/list.lua" >"$snapshot"; then
  printf 'reload-sync:snapshot="$REX_PANE_PICKER_STATE/%s"; cat "$snapshot"; rm -f "$snapshot"\n' "${snapshot##*/}"
else
  rm -f "$snapshot"
fi
