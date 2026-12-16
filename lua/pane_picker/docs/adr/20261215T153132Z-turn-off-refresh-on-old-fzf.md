# Turn off refresh on fzf before 0.73.0

## Status

Accepted

## Context

The picker loads the list on open and on `r` with `bg-transform`, which prints a `reload-sync` action ([Refresh the picker on demand](20261214T141308Z-keep-controls-responsive-during-reloads.md), [Show refresh progress in the footer](20261214T144528Z-refresh-status-indicator.md)). fzf 0.72 and earlier drop `reload` payloads printed by `bg-transform`; fzf 0.73.0 fixed this. On those versions the list stays empty, and `r` stops the picker from responding to keys until it is closed.

`transform` does not have this bug. Folding uses `transform` ([Render pane picker folds from the last successful refresh](20261215T055715Z-render-folds-without-querying-rex.md)) and works on those versions, and so do moving, filtering, selecting and closing.

Refusing to start on an older fzf would take away the features that still work. Refreshing with `transform` on `r` would block controls during the query, which [Refresh the picker on demand](20261214T141308Z-keep-controls-responsive-during-reloads.md) set out to avoid.

## Decision

The Lua side passes the bindings that use `bg-transform` (the load on start and `r`) in one environment variable, and a load on start with `transform` in another. It also passes a footer without the refresh key hint, and the refresh action itself. `enter` and `esc` are not plain bindings: they pick their action at run time from `PANE_PICKER_ENTER` and `PANE_PICKER_ESC`, so the picker compares those with the refresh action instead of leaving them out. Before starting fzf, the picker reads `fzf --version`. On fzf 0.73.0 or later, or when the version cannot be read, it uses the `bg-transform` bindings and the full footer. On older fzf it loads the list with `transform`, leaves out `r`, makes `enter` and `esc` do nothing outside filter mode when they are bound to refresh, and shows a footer that names the fzf bug and says refresh is off. The picker exports that footer, so the refresh script restores it after a load.

## Consequences

- Users on an old fzf can still pick panes and fold rows, and see why `r` does nothing.
- On an old fzf, the list reflects the panes at open time, and the open blocks controls until the first load finishes.
- The README states that refresh needs fzf 0.73.0.
