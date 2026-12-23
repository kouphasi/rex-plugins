#!/usr/bin/env bash
set -euo pipefail

test_dir=$(cd "$(dirname "$0")" && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT

rex do "$test_dir/keys_test.lua" dir="$test_dir/.." out="$out"

fail() {
  printf 'FAIL: %s\nExpected:\n%s\nActual:\n%s\n' "$1" "$2" "$3" >&2
  exit 1
}

load_env() {
  local name
  while IFS= read -r name; do
    unset "$name"
  done < <(compgen -e PANE_PICKER_ || true)
  while IFS=$'\t' read -r kind name value; do
    if [ "$kind" = env ]; then
      export "$name=$(printf '%b' "$value")"
    fi
  done <"$out/$1"
}

bind_of() {
  local kind name value
  while IFS=$'\t' read -r kind name value; do
    value=$(printf '%b' "$value")
    if [ "$kind" = arg ] && [[ "$value" == "--bind=$2:"* ]]; then
      printf '%s' "${value#"--bind=$2:"}"
    fi
  done <"$out/$1"
}

assert_equal() {
  [ "$2" = "$3" ] || fail "$1" "$3" "$2"
}

env_of() {
  (
    load_env "$1"
    printf '%s' "${!2:-}"
  )
}

binding_of() {
  local bind
  bind=$(bind_of "$1" "$2")
  if [ -z "$bind" ]; then
    bind=$(
      load_env "$1"
      while IFS= read -r line; do
        if [[ "$line" == "--bind=$2:"* ]]; then
          printf '%s' "${line#"--bind=$2:"}"
        fi
      done <<<"${PANE_PICKER_REFRESH_BINDS:-}"
    )
  fi
  printf '%s' "$bind"
}

recorded_action() {
  local rest=$1 last=$2 name depth i
  while [[ "$rest" =~ ^([a-z-]+)(.*)$ ]]; do
    name=${BASH_REMATCH[1]} rest=${BASH_REMATCH[2]}
    case "$name" in
      reload | reload-sync) ;;
      *) last=$name ;;
    esac
    case "$rest" in
      :*) break ;;
      \(*)
        depth=0
        for ((i = 0; i < ${#rest}; i++)); do
          case "${rest:i:1}" in
            \() depth=$((depth + 1)) ;;
            \)) depth=$((depth - 1)) ;;
          esac
          if ((depth == 0)); then
            break
          fi
        done
        rest=${rest:i+1}
        ;;
    esac
    rest=${rest#+}
  done
  printf '%s' "$last"
}

press() {
  local case_name=$1 row=$2
  shift 2
  (
    load_env "$case_name"
    export REX_PANE_PICKER_DIR="$test_dir/.." REX_PANE_PICKER_STATE="$out/state"
    export REX_PANE_FOLDS="$REX_PANE_PICKER_STATE/folds"
    rm -rf "$REX_PANE_PICKER_STATE"
    mkdir "$REX_PANE_PICKER_STATE"
    : >"$REX_PANE_FOLDS"
    local action=start output key bind
    for key in "$@"; do
      bind=$(binding_of "$case_name" "$key")
      case "$bind" in
        transform:*)
          bind=${bind#transform:}
          bind=${bind//\{1\}/"'$row'"}
          bind=${bind//\{2\}/"'s1'"}
          bind=${bind//\{3\}/"'p1'"}
          bind=${bind//\{5\}/"'w 1'"}
          output=$(FZF_ACTION=$action FZF_KEY=$key bash -c "$bind")
          ;;
        *) output=$bind ;;
      esac
      action=$(recorded_action "$output" "$action")
    done
    printf '%s' "$output"
  )
}

assert_press() {
  local name=$1 expected=$2 case_name=$3 actual
  shift 3
  actual=$(press "$case_name" tab "$@")
  [ "$actual" = "$expected" ] || fail "$name" "$expected" "$actual"
}

assert_equal 'Unbind d, g, G, l, h, M, R and ? while the filter input is shown' "$(bind_of default /)" 'toggle-track+show-input+unbind(/,?,G,M,R,d,g,h,j,k,l,q,r,space)'
assert_equal 'Rebind d, g, G, l, h, M, R and ? when the filter input is hidden' "$(bind_of default esc)" \
  'transform:[ "$FZF_INPUT_STATE" = enabled ] && printf %s '\''hide-input+toggle-track+rebind(/,?,G,M,R,d,g,h,j,k,l,q,r,space)'\'' || printf %s "$PANE_PICKER_ESC"'

assert_press 'Wait for a second g after the first g' deselect-all default g
assert_press 'Move to the top on gg' first default g g
assert_press 'Wait again after gg' deselect-all default g g g
assert_press 'Start over when another key comes between the two g presses' deselect-all default g j g
assert_press 'Start over when a fold comes between' deselect-all default g space g
assert_press 'Start over when a session jump that does not move comes between' deselect-all default g l g
assert_press 'Start over when unfolding everything comes between' deselect-all default g R g
assert_press 'Start over when folding everything comes between' deselect-all default g M g
assert_press 'Start over when a d on a tab row comes between' deselect-all default g d g
actual=$(press default pane g space g)
assert_equal 'Start over when a toggle on a pane row comes between' "$actual" deselect-all
assert_equal 'Move to the bottom with G' "$(bind_of default G)" last
assert_press 'Run the action on dd' down rebound_twice d d
assert_press 'Keep gg working next to dd' first rebound_twice g g
assert_press 'Ignore g followed by d' deselect-all rebound_twice g d
assert_press 'Ignore d followed by g' deselect-all rebound_twice d g
assert_press 'Run dd after a g' down rebound_twice g d d
assert_press 'Fold the row on tt with its fields quoted' \
  'ignore+reload-sync(bash "$REX_PANE_PICKER_DIR/refresh.sh" render)' twice_toggle t t
assert_equal 'Fold the tab under the cursor on tt, with a space in its ID kept' "$(cat "$out/state/folds")" 'w 1'
assert_press 'Keep the mark through a key with no binding' first default g x g
assert_press 'Refresh on rr' \
  'bg-cancel+transform(bash "$REX_PANE_PICKER_DIR/refresh.sh" refreshing)+bg-transform(bash "$REX_PANE_PICKER_DIR/refresh.sh" bg)' rebound_refresh r r
assert_press 'Wait for a second r after the first r' deselect-all rebound_refresh r
assert_equal 'Bind g alone when gg is set to false' "$(bind_of single_g g)" first
assert_equal 'Bind nothing to g when gg is set to false' "$(bind_of no_gg g)" ''
assert_equal 'Drop the default gg when g is set' "$(bind_of user_g g)" down
assert_press 'Refresh on rr in place of the default r' \
  'bg-cancel+transform(bash "$REX_PANE_PICKER_DIR/refresh.sh" refreshing)+bg-transform(bash "$REX_PANE_PICKER_DIR/refresh.sh" bg)' user_rr r r
assert_equal 'Refuse g and gg both set in keys' "$(cat "$out/conflict.error")" "pane_picker: keys 'g' and 'gg' both use g"
assert_equal 'Close the pane on the current row with d' "$(bind_of default d)" 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" close {1} {2} {3}'
assert_equal 'Pass the refresh action that a close runs' "$(env_of default PANE_PICKER_REFRESH_ACTION)" \
  'bg-cancel+transform(bash "$REX_PANE_PICKER_DIR/refresh.sh" refreshing)+bg-transform(bash "$REX_PANE_PICKER_DIR/refresh.sh" bg)'
assert_equal 'Pass the load action that a close runs on old fzf' "$(env_of default PANE_PICKER_BASIC_REFRESH_ACTION)" \
  'transform(bash "$REX_PANE_PICKER_DIR/refresh.sh")'
assert_equal 'Bind nothing to d when it is set to false' "$(bind_of no_drawer d)" ''
assert_equal 'Jump to the next session with l' "$(bind_of default l)" 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" jump next'
assert_equal 'Jump to the previous session with h' "$(bind_of default h)" 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" jump prev'
footer_at() {
  (
    load_env "$1"
    [ -z "${notice:-}" ] || export PANE_PICKER_NOTICE="$notice"
    export REX_PANE_PICKER_STATE="$out/help_state"
    rm -rf "$REX_PANE_PICKER_STATE"
    mkdir "$REX_PANE_PICKER_STATE"
    shift
    local columns command
    for command in "$@"; do
      case "$command" in
        [0-9]* | '') columns=$command ;;
        *) FZF_COLUMNS=$columns bash "$test_dir/../refresh.sh" "$command" >"$out/help_output" ;;
      esac
    done
    cat "$out/help_output"
  )
}

main='Select: enter | Session: l/h | Filter: / | Quit: q | Help: ?'
drawer=$'Move: j/k | Top/Bottom: gg/G | Toggle: space\nOpen/Close all: R/M | Close pane: d | Refresh: r'
assert_equal 'Keep select, session jumps, filter, quit and help in the footer' "$(env_of default PANE_PICKER_FOOTER)" "$main"
assert_equal 'Keep the same footer for old fzf' "$(env_of default PANE_PICKER_BASIC_FOOTER)" "$main"
assert_equal 'List the other keys in the help drawer' "$(env_of default PANE_PICKER_HELP)" "$drawer"
assert_equal 'Leave refresh out of the help drawer for old fzf' "$(env_of default PANE_PICKER_BASIC_HELP)" \
  $'Move: j/k | Top/Bottom: gg/G | Toggle: space\nOpen/Close all: R/M | Close pane: d'
assert_equal 'Toggle the help drawer with ?' "$(bind_of default '?')" 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" help'
assert_equal 'Open the help drawer below the footer line' "$(footer_at default 80 help)" "change-footer:$main"$'\n'"$drawer"
assert_equal 'Close the help drawer on the second press' "$(footer_at default 80 help help)" "change-footer:$main"
assert_equal 'Keep the help drawer open when the footer is restored' "$(footer_at default 80 help footer)" "change-footer:$main"$'\n'"$drawer"
assert_equal 'Keep the help drawer open while refreshing' "$(footer_at default 80 help refreshing)" $'change-footer:Refreshing...\n'"$drawer"
assert_equal 'Show only Refreshing... while refreshing with the help drawer closed' "$(footer_at default 80 refreshing)" 'change-footer:Refreshing...'
assert_equal 'List the footer keys in the drawer and move hints that do not fit to the next line' "$(footer_at default 40 help)" \
  $'change-footer:Help: ?\nSelect: enter | Session: l/h\nFilter: / | Quit: q\nMove: j/k | Top/Bottom: gg/G\nToggle: space\nOpen/Close all: R/M | Close pane: d\nRefresh: r'
assert_equal 'Keep the footer keys in the drawer while refreshing at a narrow width' "$(footer_at default 40 help refreshing)" \
  $'change-footer:Refreshing...\nSelect: enter | Session: l/h\nFilter: / | Quit: q\nMove: j/k | Top/Bottom: gg/G\nToggle: space\nOpen/Close all: R/M | Close pane: d\nRefresh: r'
assert_equal 'Show the full footer keys in the drawer at 62 columns without the help hint' "$(footer_at default 62 help)" \
  $'change-footer:Help: ?\nSelect: enter | Session: l/h | Filter: / | Quit: q\n'"$drawer"
assert_equal 'Keep the footer keys in the drawer below the help key when the footer falls back' "$(footer_at default 50 help)" \
  $'change-footer:Help: ?\nSelect: enter | Session: l/h | Filter: /\nQuit: q\nMove: j/k | Top/Bottom: gg/G | Toggle: space\nOpen/Close all: R/M | Close pane: d\nRefresh: r'
assert_equal 'Fit the footer again when the picker is resized' "$(bind_of default resize)" \
  'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" footer'

assert_equal 'Show the footer when it fits the picker' "$(footer_at default $((${#main} + 3)) footer)" "change-footer:$main"
assert_equal 'Show only the help key when the footer is wider than the picker' "$(footer_at default $((${#main} + 2)) footer)" 'change-footer:Help: ?'
assert_equal 'Show the notice above the footer without counting it for the fallback' \
  "$(notice="$(printf '%080d' 0)" footer_at default $((${#main} + 3)) help)" \
  "change-footer:$(printf '%080d' 0)"$'\n'"$main"$'\n'"$drawer"
assert_equal 'Show the footer when the width is unknown' "$(footer_at default '' footer)" "change-footer:$main"

assert_equal 'Leave refresh, close and fold-all out of the help drawer when they are turned off' "$(env_of no_fold_all PANE_PICKER_HELP)" \
  'Move: j/k | Top/Bottom: gg/G | Toggle: space'
assert_equal 'Leave help out of the footer when the drawer has nothing to list' "$(env_of no_drawer PANE_PICKER_FOOTER)" \
  'Select: enter | Session: l/h | Filter: / | Quit: q'
assert_equal 'Leave out the help drawer when it has nothing to list' "$(env_of no_drawer PANE_PICKER_HELP)" ''
assert_equal 'Fall back to the help key when the drawer has nothing else to list' "$(footer_at no_drawer 10 footer)" 'change-footer:Help: ?'
assert_equal 'List the footer keys in the drawer when the drawer has nothing else to list' "$(footer_at no_drawer 30 help)" \
  $'change-footer:Help: ?\nSelect: enter\nSession: l/h | Filter: /\nQuit: q'
assert_equal 'Keep the drawer closed when ? is pressed while it has nothing to list' "$(footer_at no_drawer 80 help 30 footer)" \
  'change-footer:Help: ?'
assert_equal 'Close the drawer when ? is pressed while it shows nothing' "$(footer_at no_drawer 30 help 80 help 30 footer)" \
  'change-footer:Help: ?'
assert_equal 'Show the help key only once when every footer key but help is turned off' "$(footer_at no_main 9 help)" \
  $'change-footer:Help: ?\nMove: j/k\nTop/Bottom: gg/G\nToggle: space\nOpen/Close all: R/M\nClose pane: d\nRefresh: r'
assert_equal 'Show the help key in the footer when the drawer lists only refresh' "$(env_of only_refresh PANE_PICKER_FOOTER)" "$main"
assert_equal 'Leave the help key out of the footer for old fzf when the drawer lists only refresh' \
  "$(env_of only_refresh PANE_PICKER_BASIC_FOOTER)" 'Select: enter | Session: l/h | Filter: / | Quit: q'

mkdir "$out/bin"
printf '#!/usr/bin/env bash\n' >"$out/bin/rex"
chmod +x "$out/bin/rex"
refresh_end() {
  (
    load_env default
    export PATH="$out/bin:$PATH" REX_PANE_PICKER_STATE="$out/refresh_state" REX_PANE_PICKER_REFRESH_DELAY=0
    rm -rf "$REX_PANE_PICKER_STATE"
    mkdir "$REX_PANE_PICKER_STATE"
    FZF_COLUMNS=80 bash "$test_dir/../refresh.sh" "$@" | sed 's/list\.[A-Za-z0-9]*/list.X/'
  )
}
assert_equal 'Ask fzf for the footer after a background refresh, so a resize during it is not undone' "$(refresh_end bg)" \
  'execute-silent(mv "$REX_PANE_PICKER_STATE/list.X" "$REX_PANE_PICKER_STATE/list")+ignore+reload-sync(bash "$REX_PANE_PICKER_DIR/refresh.sh" render)+transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" footer'
assert_equal 'Restore the footer directly after a load on old fzf' "$(refresh_end)" \
  'execute-silent(mv "$REX_PANE_PICKER_STATE/list.X" "$REX_PANE_PICKER_STATE/list")+ignore+reload-sync(bash "$REX_PANE_PICKER_DIR/refresh.sh" render)+change-footer:'"$main"

assert_equal 'Show every key in the footer when help is turned off' "$(env_of no_help PANE_PICKER_FOOTER)" \
  $'Select: enter | Session: l/h | Filter: / | Quit: q\nMove: j/k | Top/Bottom: gg/G | Toggle: space\nOpen/Close all: R/M | Close pane: d | Refresh: r'
assert_equal 'Leave refresh out of the footer for old fzf when help is turned off' "$(env_of no_help PANE_PICKER_BASIC_FOOTER)" \
  $'Select: enter | Session: l/h | Filter: / | Quit: q\nMove: j/k | Top/Bottom: gg/G | Toggle: space\nOpen/Close all: R/M | Close pane: d'
assert_equal 'Leave out the help drawer when help is turned off' "$(env_of no_help PANE_PICKER_HELP)" ''
assert_equal 'Do not rebuild the footer on resize when help is turned off' "$(bind_of no_help resize)" ''

assert_equal 'Toggle the help drawer with a rebound key' "$(bind_of rebound_help H)" 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" help'
assert_equal 'Show the rebound help key in the footer' "$(env_of rebound_help PANE_PICKER_FOOTER)" \
  'Select: enter | Session: l/h | Filter: / | Quit: q | Help: H'
assert_equal 'Fall back to the rebound help key' "$(footer_at rebound_help 10 footer)" 'change-footer:Help: H'
