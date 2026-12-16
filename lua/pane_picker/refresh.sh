#!/usr/bin/env bash

case "${1:-}" in
  toggle)
    case "$2" in
      session|tab)
        awk -v id="$3" '
          $0 == id { found = 1; next }
          { print }
          END { if (!found) print id }
        ' "$REX_PANE_FOLDS" >"$REX_PANE_FOLDS.tmp" &&
          mv "$REX_PANE_FOLDS.tmp" "$REX_PANE_FOLDS" &&
          printf '%s\n' 'ignore+reload-sync(bash "$REX_PANE_PICKER_DIR/refresh.sh" render)' ||
          printf ignore
        ;;
      *) printf ignore ;;
    esac
    exit
    ;;
  jump)
    [ -n "${FZF_POS:-}" ] && [ -f "$REX_PANE_PICKER_STATE/list" ] || { printf ignore; exit; }
    rows=$(bash "$0" render) || { printf ignore; exit; }
    if [ -n "${FZF_QUERY:-}" ]; then
      rows=$(fzf --filter="$FZF_QUERY" --ansi --no-sort --delimiter='\t' --with-nth=7 --accept-nth=1 <<<"$rows") || { printf ignore; exit; }
    fi
    awk -F '\t' -v pos="$FZF_POS" -v dir="$2" '
      $1 == "session" { if (dir == "next" && NR > pos && !target) target = NR; if (dir == "prev" && NR < pos) target = NR }
      END { if (target) printf "pos(%d)", target; else printf "ignore" }
    ' <<<"$rows"
    exit
    ;;
  render)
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
    exit
    ;;
esac

restore_footer() {
  printf 'change-footer:%s\n' "$PANE_PICKER_FOOTER"
}

snapshot=$(mktemp "$REX_PANE_PICKER_STATE/list.XXXXXX") || {
  restore_footer
  exit 1
}

rex do "$REX_PANE_PICKER_DIR/list.lua" >"$snapshot" &
worker=$!
trap 'kill "$worker" 2>/dev/null; rm -f "$snapshot"; exit 143' TERM INT HUP
sleep "${REX_PANE_PICKER_REFRESH_DELAY:-0.2}"
wait "$worker"
worker_status=$?
trap - TERM INT HUP

if [ "$worker_status" -eq 0 ]; then
  printf 'execute-silent(mv "$REX_PANE_PICKER_STATE/%s" "$REX_PANE_PICKER_STATE/list")+reload-sync(bash "$REX_PANE_PICKER_DIR/refresh.sh" render)+change-footer:%s\n' \
    "${snapshot##*/}" "$PANE_PICKER_FOOTER"
else
  rm -f "$snapshot"
  restore_footer
fi
