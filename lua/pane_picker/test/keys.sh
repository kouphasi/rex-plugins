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

action_for() {
  (
    load_env "$1"
    local matches=() kind name value
    while IFS=$'\t' read -r kind name value; do
      value=$(printf '%b' "$value")
      if [ "$kind" = arg ] && [[ "$value" == "--bind=$2:"* ]]; then
        matches+=("${value#"--bind=$2:"}")
      fi
    done <"$out/$1"
    if [ "${#matches[@]}" -ne 1 ]; then
      printf 'FAIL: expected 1 binding for %s in case %s, got %d\n' "$2" "$1" "${#matches[@]}" >&2
      exit 1
    fi
    case "${matches[0]}" in
      transform:*) FZF_INPUT_STATE=$3 bash -c "${matches[0]#transform:}" ;;
      *) printf '%s' "${matches[0]}" ;;
    esac
  )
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

assert_action() {
  local actual
  actual=$(action_for "$2" "$3" "$4")
  [ "$actual" = "$5" ] || fail "$1" "$5" "$actual"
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
  local case_name=$1
  shift
  (
    load_env "$case_name"
    export REX_PANE_PICKER_DIR="$test_dir/.." REX_PANE_PICKER_STATE="$out/state"
    export REX_PANE_FOLDS="$REX_PANE_PICKER_STATE/folds" FZF_POS=1 FZF_QUERY=
    rm -rf "$REX_PANE_PICKER_STATE"
    mkdir "$REX_PANE_PICKER_STATE"
    : >"$REX_PANE_FOLDS"
    {
      printf '%s\n' $'session\ts1\tp1\tw1\ts1\ts1\t▸ Alpha (1 tabs)\t▾ Alpha'
      printf '%s\n' $'tab\ts1\tp1\tw1\tw1\tw1\t  ▸ 1. editor (1 panes)\t  ▾ 1. editor'
      printf '%s\n' $'pane\ts1\tp1\tw1\tw1\tp1\t\t      • nvim'
      printf '%s\n' $'session\ts2\tp2\tw2\ts2\ts2\t▸ Beta (1 tabs)\t▾ Beta'
    } >"$REX_PANE_PICKER_STATE/list"
    local action=start output key bind
    for key in "$@"; do
      bind=$(binding_of "$case_name" "$key")
      case "$bind" in
        transform:*)
          bind=${bind#transform:}
          bind=${bind//\{1\}/"'tab'"}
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
  actual=$(press "$case_name" "$@")
  [ "$actual" = "$expected" ] || fail "$name" "$expected" "$actual"
}

env_of() {
  (
    load_env "$1"
    printf '%s' "${!2:-}"
  )
}

arg_of() {
  local kind name value
  while IFS=$'\t' read -r kind name value; do
    value=$(printf '%b' "$value")
    if [ "$kind" = arg ] && [[ "$value" == "--$2="* ]]; then
      printf '%s' "${value#"--$2="}"
    fi
  done <"$out/$1"
}

hide='hide-input+toggle-track+rebind(/,?,G,[,],g,j,k,q,r,space)'
assert_action 'Close the picker with q by default' default q disabled abort
assert_action 'Ignore esc outside filter mode by default' default esc disabled ignore
assert_action 'Hide the filter input with esc while filtering' default esc enabled "$hide"
assert_action 'Close the picker with esc when esc is set to quit' esc_quit esc disabled abort
assert_action 'Hide the filter input with esc when esc is set to quit' esc_quit esc enabled "$hide"

help=$(env_of default PANE_PICKER_HELP)
[[ "$help" == *'Quit: q |'* ]] || fail 'List only q for Quit in the help by default' '*Quit: q |*' "$help"
help=$(env_of esc_quit PANE_PICKER_HELP)
[[ "$help" == *'Quit: esc/q |'* ]] || fail 'List esc and q for Quit in the help when esc is set to quit' '*Quit: esc/q |*' "$help"

assert_equal 'Jump to the next session with ]' "$(bind_of default ']')" 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" jump next'
assert_equal 'Jump to the previous session with [' "$(bind_of default '[')" 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" jump prev'
assert_equal 'Unbind gg, G, session jumps and help while the filter input is shown' "$(bind_of default /)" 'toggle-track+show-input+unbind(/,?,G,[,],g,j,k,q,r,space)'

assert_press 'Wait for a second g after the first g' deselect-all default g
assert_press 'Move to the top on gg' first default g g
assert_press 'Wait again after gg' deselect-all default g g g
assert_press 'Start over when another key comes between the two g presses' deselect-all default g j g
assert_press 'Start over when a session jump with nowhere to go comes between' deselect-all default g '[' g
assert_press 'Start over when a fold comes between' deselect-all default g space g
assert_equal 'Move to the bottom with G' "$(bind_of default G)" last
assert_press 'Run a session jump on dd' 'pos(4)' rebound_twice d d
assert_press 'Keep gg working next to dd' first rebound_twice g g
assert_press 'Ignore g followed by d' deselect-all rebound_twice g d
assert_press 'Ignore d followed by g' deselect-all rebound_twice d g
assert_press 'Run dd after a g' 'pos(4)' rebound_twice g d d
assert_press 'Fold the row on tt with its fields quoted' \
  'ignore+reload-sync(bash "$REX_PANE_PICKER_DIR/refresh.sh" render)' twice_toggle t t
assert_equal 'Fold the tab under the cursor on tt, with a space in its ID kept' "$(cat "$out/state/folds")" 'w 1'
assert_press 'Keep the mark through a key with no binding' first default g x g
assert_press 'Refresh on rr' \
  'bg-cancel+change-footer(Refreshing...)+bg-transform:bash "$REX_PANE_PICKER_DIR/refresh.sh"' rebound_refresh r r
assert_press 'Wait for a second r after the first r' deselect-all rebound_refresh r
assert_equal 'Bind g alone when gg is set to false' "$(bind_of single_g g)" first
assert_equal 'Bind nothing to g when gg is set to false' "$(bind_of no_moves g)" ''
assert_equal 'List doubled keys in the help' "$(env_of rebound_twice PANE_PICKER_HELP)" \
  $'Move: j/k | Top/Bottom: gg/G | Session: dd/[ | Toggle: space\nSelect: enter | Filter: / | Refresh: r | Quit: q | Help: ?'
assert_equal 'Refuse g and gg bound at once' "$(cat "$out/conflict.error")" "pane_picker: keys 'g' and 'gg' both use g"

assert_equal 'Toggle the help with ?' "$(bind_of default '?')" toggle-preview
assert_equal 'Show only the help key in the footer' "$(env_of default PANE_PICKER_FOOTER)" 'Help: ?'
assert_equal 'Show only the help key in the footer for old fzf' "$(env_of default PANE_PICKER_BASIC_FOOTER)" 'Help: ?'
assert_equal 'List every key in the help' "$(env_of default PANE_PICKER_HELP)" \
  $'Move: j/k | Top/Bottom: gg/G | Session: ]/[ | Toggle: space\nSelect: enter | Filter: / | Refresh: r | Quit: q | Help: ?'
assert_equal 'Leave refresh out of the help for old fzf' "$(env_of default PANE_PICKER_BASIC_HELP)" \
  $'Move: j/k | Top/Bottom: gg/G | Session: ]/[ | Toggle: space\nSelect: enter | Filter: / | Quit: q | Help: ?'
assert_equal 'Print the help in the preview' "$(arg_of default preview)" "printf '%s\\n' \"\$PANE_PICKER_HELP\""
assert_equal 'Open the help at the bottom, as tall as its lines, hidden at start' "$(arg_of default preview-window)" \
  'down,2,hidden,border-top,noinfo,nowrap'

assert_equal 'Drop the moves line when every move key is turned off' "$(env_of no_moves PANE_PICKER_HELP)" \
  'Select: enter | Filter: / | Refresh: r | Quit: q | Help: ?'
assert_equal 'Shrink the help to one line when the moves line is dropped' "$(arg_of no_moves preview-window)" \
  'down,1,hidden,border-top,noinfo,nowrap'

assert_equal 'Show every key in the footer when help is turned off' "$(env_of no_help PANE_PICKER_FOOTER)" \
  $'Move: j/k | Top/Bottom: gg/G | Session: ]/[ | Toggle: space\nSelect: enter | Filter: / | Refresh: r | Quit: q'
assert_equal 'Leave refresh out of the footer for old fzf when help is turned off' "$(env_of no_help PANE_PICKER_BASIC_FOOTER)" \
  $'Move: j/k | Top/Bottom: gg/G | Session: ]/[ | Toggle: space\nSelect: enter | Filter: / | Quit: q'
assert_equal 'Leave out the help preview when help is turned off' "$(arg_of no_help preview)" ''
assert_equal 'Leave out the help window when help is turned off' "$(arg_of no_help preview-window)" ''

assert_equal 'Toggle the help with a rebound key' "$(bind_of rebound_help h)" toggle-preview
assert_equal 'Show the rebound help key in the footer' "$(env_of rebound_help PANE_PICKER_FOOTER)" 'Help: h'
assert_equal 'Keep the help preview when help is rebound' "$(arg_of rebound_help preview-window)" \
  'down,2,hidden,border-top,noinfo,nowrap'
