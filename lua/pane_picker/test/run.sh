#!/usr/bin/env bash
set -euo pipefail

export REX_PANE_PICKER_DIR
REX_PANE_PICKER_DIR=$(cd "$(dirname "$0")/.." && pwd)
export REX_PANE_PICKER_STATE
REX_PANE_PICKER_STATE=$(mktemp -d)
trap 'rm -rf "$REX_PANE_PICKER_STATE"' EXIT
export REX_PANE_FOLDS="$REX_PANE_PICKER_STATE/folds"
: >"$REX_PANE_FOLDS"

snapshot="$REX_PANE_PICKER_STATE/list"
{
  printf '%s\n' $'session\ts1\tp1\tw1\ts1\ts1\t▸ First session (2 tabs)\t▾ First session'
  printf '%s\n' $'tab\ts1\tp1\tw1\tw1\tw1\t  ▸ First tab%09%2509 (2 panes)\t  ▾ First tab\t%09'
  printf '%s\n' $'pane\ts1\tp1\tw1\tw1\tp1\t\t      • First pane'
  printf '%s\n' $'pane\ts1\tp2\tw1\tw1\tp2\t\t      • Second pane'
  printf '%s\n' $'tab\ts1\tp3\tw2\tw2\tw2\t  ▸ Second tab (1 panes)\t  ▾ Second tab'
  printf '%s\n' $'pane\ts1\tp3\tw2\tw2\tp3\t\t      • Third pane'
} >"$snapshot"

render() {
  bash "$REX_PANE_PICKER_DIR/refresh.sh" render
}

toggle() {
  bash "$REX_PANE_PICKER_DIR/refresh.sh" toggle "$@" >/dev/null
}

assert_render() {
  local actual
  actual=$(render | cut -f7-)
  if [ "$actual" != "$2" ]; then
    printf 'FAIL: %s\nExpected:\n%s\nActual:\n%s\n' "$1" "$2" "$actual" >&2
    exit 1
  fi
}

toggle tab w1
assert_render 'Show the pane count for a folded tab' $'▾ First session\n  ▸ First tab\t%09 (2 panes)\n  ▾ Second tab\n      • Third pane'
toggle session s1
assert_render 'Show the tab count for a folded session' '▸ First session (2 tabs)'
toggle session s1
toggle pane w1
assert_render 'Preserve tab folds and ignore toggles on pane rows' $'▾ First session\n  ▸ First tab\t%09 (2 panes)\n  ▾ Second tab\n      • Third pane'
toggle tab w1
toggle tab w1
toggle tab w1
assert_render 'Apply every toggle to the same row' "$(cut -f8- "$snapshot")"

stubs="$REX_PANE_PICKER_STATE/bin"
mkdir -p "$stubs"
{
  echo '#!/usr/bin/env bash'
  cat <<'STUB'
if [ "${1:-}" = --version ]; then
  echo '0.72.0 (stub)'
  exit
fi
for arg in "$@"; do
  case "$arg" in
    --bind=*bg-transform*)
      printf 'bg-transform: %s\n' "$arg" >>"$PANE_PICKER_TEST_OUT"
      ;;
    --bind=enter:transform:* | --bind=esc:transform:*)
      key=${arg#--bind=}
      key=${key%%:*}
      for input in disabled enabled; do
        printf '%s %s: %s\n' "$key" "$input" "$(FZF_INPUT_STATE=$input bash -c "${arg#--bind=*:transform:}")" >>"$PANE_PICKER_TEST_OUT"
      done
      ;;
  esac
done
STUB
} >"$stubs/fzf"
printf '%s\n' '#!/usr/bin/env bash' >"$stubs/rex"
chmod +x "$stubs/fzf" "$stubs/rex"

sed "s|@DIR@|$REX_PANE_PICKER_DIR|g; s|@OUT@|$REX_PANE_PICKER_STATE/picker.sh|g" \
  "$REX_PANE_PICKER_DIR/test/picker_command.lua" >"$REX_PANE_PICKER_STATE/picker_command.lua"
rex do "$REX_PANE_PICKER_STATE/picker_command.lua"

export PANE_PICKER_TEST_OUT="$REX_PANE_PICKER_STATE/old_fzf.out"
: >"$PANE_PICKER_TEST_OUT"
env -u REX_BLOCK PATH="$stubs:$PATH" bash "$REX_PANE_PICKER_STATE/picker.sh"

expected=$'enter disabled: ignore\nenter enabled: accept-non-empty\nesc disabled: ignore\nesc enabled: hide-input+toggle-track+rebind(/,j,k,q,r,space)'
actual=$(cat "$PANE_PICKER_TEST_OUT")
if [ "$actual" != "$expected" ]; then
  printf 'FAIL: %s\nExpected:\n%s\nActual:\n%s\n' 'Turn off refresh on enter and esc outside filter mode on fzf 0.72' "$expected" "$actual" >&2
  exit 1
fi
