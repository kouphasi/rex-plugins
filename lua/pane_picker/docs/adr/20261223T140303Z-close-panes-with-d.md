# Close panes with `d`

## Status

Accepted

## Context

A pane found in the picker could only be jumped to. Closing it meant jumping to it, closing it, and opening the picker again. [Issue #49](https://github.com/rin2yh/rex-plugins/issues/49) discusses whether closing panes fits a plugin named `pane_picker`, and which key to use.

## Decision

The `close` action closes the pane on the current row with `rex block close` and keeps the picker open. It does nothing on session and tab rows, so one key press never closes more than one pane.

The default key is `d`, which is also the delete key in lazygit. These were considered and not chosen:

- `dd`, as in Vim. The picker's other actions, apart from `gg`, take one key press.
- `x`, as in Vim. `d` leaves `y` for a duplicate action later.

After a successful close, the script removes the pane from the last list, along with a tab or session that has no panes left, and reloads fzf from it. It also starts the same refresh as `r`. Waiting for the refresh alone would leave the closed row on screen for at least 0.2 seconds, and a second `d` pressed meanwhile could act on either the closed pane or the next one. A header row that jumped to the closed pane is pointed at the first remaining pane of its tab, or of the next tab when its own is gone. Otherwise `enter` on it before the refresh finishes, or after the refresh fails, would close the picker without jumping. The refresh is still needed: the tab numbers and names, the counts in folded headers, and the focused pane that a header row jumps to are written when the list is built ([Render pane picker folds from the last successful refresh](20261215T055715Z-render-folds-without-querying-rex.md)).

The script prints the refresh before the reload. With `--track` and `--id-nth`, fzf drops every action after a `reload-sync` until the tracked row is found again, except those from a `bg-transform` that has finished. A refresh printed after the reload never ran. The `bg-cancel` at the start of the refresh was dropped too, so a refresh already in flight could bring the closed row back. The refresh actions use the parenthesized form, because the colon form would take the reload as part of its command.

When the close fails, for example because the pane is already gone, the row stays and only the refresh runs, so the list shows the panes that exist.

On fzf before 0.73.0, `bg-transform` drops reloads ([Turn off refresh on fzf before 0.73.0](20261215T153132Z-turn-off-refresh-on-old-fzf.md)). The picker replaces the refresh action there with the `transform` load that runs on start, so `d` works, but controls wait for the load. The 0.2 second minimum of a refresh is there to show `Refreshing...` ([Show refresh progress in the footer](20261214T144528Z-refresh-status-indicator.md)). This load does not show it, so it skips the minimum.

There is no confirmation, also when a program or an AI agent is running in the pane. The issue left this question open. `block.close` can hold a closed pane for `session.undo_close` through its `undoable` option, but only for a client attached to the session. The picker closes panes through the CLI, which is not attached, so the option has no effect.

## Consequences

- Several panes can be closed in a row.
- A pane closed with `d` cannot be restored. Users who do not want this can set `d = false`.
- `close` closes a pane, while `close_all` folds every row. The help drawer labels them `Close pane` and `Open/Close all`.
- The filter unbinds `d` like the other keys, so it can be typed.
