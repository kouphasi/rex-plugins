# Jump between sessions with `]` and `[`

## Status

Accepted

## Context

`j` and `k` move one row at a time. With many tabs and panes, reaching another session takes many presses. fzf has no action that moves to the next row of a given kind. `pos(N)` moves the cursor to the Nth row of the current match list, and `transform` can print it. `$FZF_POS` gives the cursor's position in that list, and `$FZF_QUERY` gives the query, which stays after the filter input is hidden.

## Decision

`]` and `[` run `refresh.sh jump next` and `refresh.sh jump prev` through `transform`. The script renders the rows the same way the list does ([Render pane picker folds from the last successful refresh](20261215T055715Z-render-folds-without-querying-rex.md)), so folded rows are skipped. When the query is not empty, it passes the rows through `fzf --filter` with the picker's matching options, so positions match what fzf shows. It sets `--accept-nth=1`, because a value in `FZF_DEFAULT_OPTS` would drop the column that marks session rows. It does nothing when `$FZF_POS` is empty or before the first load writes the list. It prints `pos(N)` for the first session row after the cursor, or the last one before it. It prints nothing when there is no such row, so the cursor stays and the list does not wrap. Like Vim's `]]` and `[[`, `[` on a tab or pane goes to the start of its own session.

The default keys put Vim's feel first. `]` and `[` follow Vim's section motions (`]]` and `[[`), which move by larger blocks of text, as a session is a larger block of rows. The cost is that the hand leaves `j` and `k`. Users can rebind the actions with `keys`. These keys were considered and not chosen:

- `J` and `K`, a bigger `j` and `k`. They keep the hand in place, but need Shift, and in Vim they join lines and open help rather than move.
- `h` and `l`. They need no Shift, but they are the natural keys for folding and unfolding a row, so taking them for jumps would block that later.
- `ctrl-f` and `ctrl-b`, one page down and up. They move by a screen, not by session, so the cursor lands in the middle of a session.
- `ctrl-d` and `ctrl-u`, half a page down and up. Same as above, by half a screen.

The filter unbinds `]` and `[` like the other keys, so they can be typed ([Pause selection tracking while filtering](20261214T114452Z-pause-selection-tracking-while-filtering.md)).

## Consequences

- One key press moves between sessions, folded or not, and while a filter is applied.
- A filter that matches no session row makes `]` and `[` do nothing.
- Each jump renders the list once, and once more through `fzf --filter` when filtered. The list is small, so this is quick.
- The footer would not fit in the default width on one line, so it has two: moves (`j/k`, `]/[`, toggle) and actions (select, filter, refresh, quit). [Show keys in a help panel on `?`](20261216T142652Z-show-keys-in-a-help-panel.md) moves this list into a help panel.
- The test stub for fzf implements `--filter` as a substring match, with `--accept-nth` and the exit status of fzf, because CI has no fzf.
