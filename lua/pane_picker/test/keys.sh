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
assert_equal 'Unbind session jumps and help while the filter input is shown' "$(bind_of default /)" 'toggle-track+show-input+unbind(/,?,G,[,],g,j,k,q,r,space)'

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
