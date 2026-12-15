#!/usr/bin/env bash
set -euo pipefail

plugin_dir=$1
refresh_action=$2
export PANE_PICKER_FOOTER=${PANE_PICKER_FOOTER:-'Select: enter | Toggle: space | Filter: / | Refresh: r | Quit: q'}
export REX_PANE_PICKER_REFRESH_DELAY=${REX_PANE_PICKER_REFRESH_DELAY:-30}
exec bash "$plugin_dir/pane_picker.sh" --exact --query=demo \
  --bind=j:down --bind=k:up --bind=q:abort --bind="r:$refresh_action"
