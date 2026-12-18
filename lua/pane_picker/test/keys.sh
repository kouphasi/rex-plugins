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

assert_equal 'Unbind g, G, l, h, M and R while the filter input is shown' "$(bind_of default /)" 'toggle-track+show-input+unbind(/,G,M,R,g,h,j,k,l,q,r,space)'
assert_equal 'Rebind g, G, l, h, M and R when the filter input is hidden' "$(bind_of default esc)" \
  'transform:[ "$FZF_INPUT_STATE" = enabled ] && printf %s '\''hide-input+toggle-track+rebind(/,G,M,R,g,h,j,k,l,q,r,space)'\'' || printf %s "$PANE_PICKER_ESC"'

assert_press 'Wait for a second g after the first g' deselect-all default g
assert_press 'Move to the top on gg' first default g g
assert_press 'Wait again after gg' deselect-all default g g g
assert_press 'Start over when another key comes between the two g presses' deselect-all default g j g
assert_press 'Start over when a fold comes between' deselect-all default g space g
assert_press 'Start over when a session jump that does not move comes between' deselect-all default g l g
assert_press 'Start over when unfolding everything comes between' deselect-all default g R g
assert_press 'Start over when folding everything comes between' deselect-all default g M g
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
  'bg-cancel+change-footer(Refreshing...)+bg-transform:bash "$REX_PANE_PICKER_DIR/refresh.sh"' rebound_refresh r r
assert_press 'Wait for a second r after the first r' deselect-all rebound_refresh r
assert_equal 'Bind g alone when gg is set to false' "$(bind_of single_g g)" first
assert_equal 'Bind nothing to g when gg is set to false' "$(bind_of no_gg g)" ''
assert_equal 'Drop the default gg when g is set' "$(bind_of user_g g)" down
assert_press 'Refresh on rr in place of the default r' \
  'bg-cancel+change-footer(Refreshing...)+bg-transform:bash "$REX_PANE_PICKER_DIR/refresh.sh"' user_rr r r
assert_equal 'Refuse g and gg both set in keys' "$(cat "$out/conflict.error")" "pane_picker: keys 'g' and 'gg' both use g"
assert_equal 'Jump to the next session with l' "$(bind_of default l)" 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" jump next'
assert_equal 'Jump to the previous session with h' "$(bind_of default h)" 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" jump prev'
assert_equal 'Split the footer into moves and actions' "$(env_of default PANE_PICKER_FOOTER)" \
  $'Move: j/k | Session: l/h | Toggle: space | Open/Close all: R/M\nSelect: enter | Filter: / | Refresh: r | Quit: q'
assert_equal 'Leave refresh out of the footer for old fzf' "$(env_of default PANE_PICKER_BASIC_FOOTER)" \
  $'Move: j/k | Session: l/h | Toggle: space | Open/Close all: R/M\nSelect: enter | Filter: / | Quit: q'
assert_equal 'Drop the moves line when every move key is turned off' "$(env_of no_moves PANE_PICKER_FOOTER)" \
  'Select: enter | Filter: / | Refresh: r | Quit: q'
