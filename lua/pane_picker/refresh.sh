#!/usr/bin/env bash

FOOTER_MARGIN=3
FOOTER_ACTION='transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" footer'
RELOAD='ignore+reload-sync(bash "$REX_PANE_PICKER_DIR/refresh.sh" render)'

render() {
  awk -F '\t' '
    FILENAME == ARGV[1] { folded[$0] = 1; next }
    NF < 8 || ($1 != "session" && $2 in folded) || ($1 == "pane" && $4 in folded) { next }
    {
      prefix = $1 FS $2 FS $3 FS $4 FS $5 FS $6 FS
      if ($1 != "pane" && $5 in folded) {
        text = $7
        gsub(/%09/, FS, text)
        gsub(/%25/, "%", text)
      } else {
        text = substr($0, length(prefix) + length($7) + 2)
      }
      print prefix text
    }
  ' "$REX_PANE_FOLDS" "$REX_PANE_PICKER_STATE/list"
}

fits() {
  [[ ! "${FZF_COLUMNS:-}" =~ ^[0-9]+$ ]] || ((${#1} + FOOTER_MARGIN <= FZF_COLUMNS))
}

wrap_hints() {
  local line hint rest current
  while IFS= read -r line; do
    if fits "$line"; then
      printf '%s\n' "$line"
      continue
    fi
    current= rest=$line
    while [ -n "$rest" ]; do
      hint=${rest%% | *}
      if [ "$hint" = "$rest" ]; then
        rest=
      else
        rest=${rest#* | }
      fi
      if [ -n "$current" ] && fits "$current | $hint"; then
        current+=" | $hint"
      else
        [ -n "$current" ] && printf '%s\n' "$current"
        current=$hint
      fi
    done
    printf '%s\n' "$current"
  done <<<"$1"
}

fit_footer() {
  local narrow=${PANE_PICKER_NARROW_FOOTER:-} line
  text=${PANE_PICKER_FOOTER:-} help=${PANE_PICKER_HELP:-}
  [ -n "$narrow" ] || return 0
  while IFS= read -r line; do
    if ! fits "$line"; then
      if [ "$text" = "$narrow" ]; then
        text=
      else
        text=${text%" | $narrow"}
      fi
      help=${text:+$text${help:+$'\n'}}$help
      text=$narrow
      return
    fi
  done <<<"$text"
}

footer() {
  local text help
  fit_footer
  text=${1-$text}
  if [ -f "$REX_PANE_PICKER_STATE/help" ] && [ -n "$help" ]; then
    text+=${text:+$'\n'}$(wrap_hints "$help")
  fi
  if [ -n "${PANE_PICKER_NOTICE:-}" ]; then
    text="$PANE_PICKER_NOTICE"${text:+$'\n'"$text"}
  fi
  printf '%s' "$text"
}

shown() {
  [ -f "$REX_PANE_PICKER_STATE/list" ] || return 1
  render | fzf --filter="${FZF_QUERY:-}" --ansi --no-sort --delimiter='\t' --with-nth=7 --accept-nth="$1"
}

drop_pane() {
  local list="$REX_PANE_PICKER_STATE/list"
  awk -F '\t' -v OFS='\t' -v id="$1" '
    $1 == "pane" && $3 == id { next }
    NR == FNR {
      if ($1 == "pane") {
        if (!($2 in first_window)) first_window[$2] = $4
        if (!($4 in first_pane)) first_pane[$4] = $3
      }
      next
    }
    $1 == "session" && !($2 in first_window) { next }
    $1 == "tab" && !($4 in first_pane) { next }
    $1 != "pane" && $3 == id {
      if (!($4 in first_pane)) $4 = first_window[$2]
      $3 = first_pane[$4]
    }
    { print }
  ' "$list" "$list" >"$list.tmp" && mv "$list.tmp" "$list"
}

case "${1:-}" in
  close)
    if [ "$2" != pane ]; then
      printf ignore
      exit
    fi
    printf '%s' "${PANE_PICKER_REFRESH_ACTION:-ignore}"
    if rex block close -s "$3" "$4" >/dev/null 2>&1 && drop_pane "$4"; then
      printf '+%s' "$RELOAD"
    fi
    exit
    ;;
  toggle)
    case "$2" in
      session|tab)
        awk -v id="$3" '
          $0 == id { found = 1; next }
          { print }
          END { if (!found) print id }
        ' "$REX_PANE_FOLDS" >"$REX_PANE_FOLDS.tmp" &&
          mv "$REX_PANE_FOLDS.tmp" "$REX_PANE_FOLDS" &&
          printf '%s\n' "$RELOAD" ||
          printf ignore
        ;;
      *) printf ignore ;;
    esac
    exit
    ;;
  open_all)
    : >"$REX_PANE_FOLDS"
    printf '%s\n' "$RELOAD"
    exit
    ;;
  close_all)
    move=
    if [ "${2:-}" != session ]; then
      move=$(shown 6 | awk -v id="${3:-}" '$0 == id { printf "pos(%d)+", NR; exit }')
    fi
    awk -F '\t' '$1 != "pane" && !seen[$5]++ { print $5 }' "$REX_PANE_PICKER_STATE/list" 2>/dev/null >"$REX_PANE_FOLDS.tmp" &&
      mv "$REX_PANE_FOLDS.tmp" "$REX_PANE_FOLDS" &&
      printf '%s%s\n' "$move" "$RELOAD" ||
      printf ignore
    exit
    ;;
  jump)
    target=$(
      [ -n "${FZF_POS:-}" ] && rows=$(shown 1) || exit 0
      awk -F '\t' -v pos="$FZF_POS" -v dir="$2" '
        $1 == "session" { if (dir == "next" && NR > pos && !target) target = NR; if (dir == "prev" && NR < pos) target = NR }
        END { if (target) printf "pos(%d)", target }
      ' <<<"$rows"
    )
    printf '%s' "${target:-ignore}"
    exit
    ;;
  render)
    render
    exit
    ;;
  help)
    fit_footer
    if [ -f "$REX_PANE_PICKER_STATE/help" ] || [ -z "$help" ]; then
      rm -f "$REX_PANE_PICKER_STATE/help"
    else
      : >"$REX_PANE_PICKER_STATE/help"
    fi
    printf 'change-footer:%s\n' "$(footer)"
    exit
    ;;
  refreshing)
    printf 'change-footer:%s\n' "$(footer Refreshing...)"
    exit
    ;;
  footer)
    printf 'change-footer:%s\n' "$(footer)"
    exit
    ;;
esac

restore_footer() {
  if [ "${1:-}" = bg ]; then
    printf '%s\n' "$FOOTER_ACTION"
  else
    printf 'change-footer:%s\n' "$(footer)"
  fi
}

snapshot=$(mktemp "$REX_PANE_PICKER_STATE/list.XXXXXX") || {
  restore_footer "${1:-}"
  exit 1
}

rex do "$REX_PANE_PICKER_DIR/list.lua" >"$snapshot" &
worker=$!
trap 'kill "$worker" 2>/dev/null; rm -f "$snapshot"; exit 143' TERM INT HUP
if [ "${1:-}" = bg ]; then
  sleep "${REX_PANE_PICKER_REFRESH_DELAY:-0.2}"
fi
wait "$worker"
worker_status=$?
trap - TERM INT HUP

if [ "$worker_status" -eq 0 ]; then
  printf 'execute-silent(mv "$REX_PANE_PICKER_STATE/%s" "$REX_PANE_PICKER_STATE/list")+%s+%s\n' \
    "${snapshot##*/}" "$RELOAD" "$(restore_footer "${1:-}")"
else
  rm -f "$snapshot"
  restore_footer "${1:-}"
fi
