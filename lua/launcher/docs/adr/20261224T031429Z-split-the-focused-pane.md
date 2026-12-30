# Split the focused pane with a separate action

Status: Accepted. The plugin name, action names, and options are now decided in [Launch any registered app](20261224T155511Z-launch-any-registered-app.md), and the default direction in [Split along the longer side by default](20261225T002827Z-split-along-the-longer-side.md).

## Context

`claude_tab` opens Claude Code in a new tab. To see it next to the current work, it has to open in a split of the focused pane.

`session.new_split` takes the pane to split, a direction (`horizontal` or `vertical`), a side (`before` or `after`), and a focus flag.

## Decision

Add a `claude_split` action with its own `split_key`, so that the tab and the split are both available at the same time. Both actions build the new block in the same way.

Take the direction as an argument of the action, as Rex's `pane.split` does, and default to `right`, like `cmd+d` in Rex. The `split_direction` option only sets the argument that `split_key` passes. One action for each direction was not chosen, because it would add four actions and four key options. A direction stored in the plugin was not chosen, because only one direction could then be used at a time. Name the values `right`, `left`, `down`, and `up`, as `pane.split` does. Rex 1.0.1 does not enforce an `enum` in the argument schema, so the action rejects any other value itself. `setup` also checks `split_direction`, so that a typing mistake shows up when the configuration loads and not on the first key press.

Pass the focused block of the action as the anchor. Leave it out when there is none, and Rex splits the focused block of the active window.

Do not run `session.select` as `claude_tab` does. That command makes the app show another tab, and it does not accept a pane. The split is in the tab that is already shown, and `session.new_split` moves the focus.

Suggest `cmd+shift+i` in the README, next to `cmd+i` for the tab. It is not in Rex's [default shortcuts](https://www.superlogical.com/rex/docs/reference/mac-actions.md). Rex uses `ctrl+cmd+i` for Insert Path.

## Consequences

- To use a second direction, bind another key to `claude_split` with a `direction` argument.
- Splitting a zoomed pane ends the zoom, because the new pane takes the focus.
