# Split along the longer side by default

Status: Accepted

## Context

`<name>_split` split to the right unless told otherwise, like `cmd+d` in Rex. Rex also has Split Pane Best Fit (`pane.split.auto`) on `cmd+enter`, which picks the direction itself. That suits a launcher better, because a narrow pane split to the right leaves little room for the app.

`pane.split.auto` is an action of the Rex app. It opens a plain shell, and the server API has no equivalent: `session.new_split` requires a direction.

Rex's documentation does not say how `pane.split.auto` picks the direction. For `session.open_items`, which also splits a pane by itself, it says that the longer side in pixels is divided, with the new block on the right or below.

## Decision

Add the direction `auto` and make it the default. Read the `size` of the focused terminal and multiply its columns and rows by the cell size in pixels. Split down when the pane is taller than it is wide, and to the right otherwise. This is the rule of `session.open_items`, and `pane.split.auto` is assumed to use it too.

Compare pixels and not cells, because a cell is about twice as tall as it is wide.

A zoomed terminal reports the size of the whole window, but the split ends the zoom and divides the pane at its place in the layout. When the pane is zoomed, scale the size by the share of the window that `session.view` gives for the pane.

Split to the right when there is no size to compare: no focused pane, a pane that is not a terminal, or a client that does not report the cell size.

Queueing `pane.split.auto` and then typing the command into the new pane was not chosen. The app performs it after the action returns, so the action does not know the new pane.

## Consequences

- `<name>_split` without a direction can now split down. Users who want the old behavior set `split_direction` to `right`.
- If Rex changes how `cmd+enter` picks the direction, the launcher does not follow.
