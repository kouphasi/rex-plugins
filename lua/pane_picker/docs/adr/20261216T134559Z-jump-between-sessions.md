# Jump between sessions with `l` and `h`

## Status

Accepted

## Context

`j` and `k` move one row at a time. With many tabs and panes, reaching another session takes many presses. fzf has no action that moves to the next row of a given kind. `pos(N)` moves the cursor to the Nth row of the current match list, and `transform` can print it. `$FZF_POS` gives the cursor's position in that list, and `$FZF_QUERY` gives the query, which stays after the filter input is hidden.

## Decision

`l` and `h` run `refresh.sh jump next` and `refresh.sh jump prev` through `transform`. The script renders the rows the same way the list does ([Render pane picker folds from the last successful refresh](20261215T055715Z-render-folds-without-querying-rex.md)), so folded rows are skipped. It always passes the rows through `fzf --filter` with the picker's matching options, even when the query is empty, so positions follow the order fzf shows, including options from `FZF_DEFAULT_OPTS` such as `--tac` and `--header-lines`. Counting the rendered rows directly when the query is empty was not chosen, because those options would make `pos(N)` point at another row. It sets `--accept-nth=1`, because a value in `FZF_DEFAULT_OPTS` would drop the column that marks session rows. It does nothing when `$FZF_POS` is empty or before the first load writes the list. It prints `pos(N)` for the first session row after the cursor, or the last one before it. It prints nothing when there is no such row, so the cursor stays and the list does not wrap. Like Vim's `]]` and `[[`, `h` on a tab or pane goes to the start of its own session.

The default keys are `l` for next and `h` for previous. They sit next to `j` and `k` on the home row and need no Shift, so the hand stays in place while moving by row and by session. The cost is that `h` and `l` can no longer fold and unfold a row later, as they do in file trees; `space` already toggles folds. Users can rebind the actions with `keys`. These keys were considered and not chosen:

- `]` and `[`, after Vim's section motions (`]]` and `[[`). They match Vim's meaning, but the hand leaves `j` and `k`.
- `J` and `K`, a bigger `j` and `k`. They keep the hand in place, but need Shift, and in Vim they join lines and open help rather than move.
- `ctrl-f` and `ctrl-b`, one page down and up. They move by a screen, not by session, so the cursor lands in the middle of a session.
- `ctrl-d` and `ctrl-u`, half a page down and up. Same as above, by half a screen.

The filter unbinds `l` and `h` like the other keys, so they can be typed ([Pause selection tracking while filtering](20261214T114452Z-pause-selection-tracking-while-filtering.md)).

## Consequences

- One key press moves between sessions, folded or not, and while a filter is applied.
- A filter that matches no session row makes `l` and `h` do nothing.
- When a filter hides the session row of the current tab or pane, `h` cannot go to the start of its own session. It jumps to the last visible session row before the cursor, which belongs to an earlier session, or does nothing when there is none.
- Each jump renders the list and runs `fzf --filter` once. The list is small, so this is quick.
- The footer would not fit in the default width on one line, so it has two: moves (`j/k`, `l/h`, toggle) and actions (select, filter, refresh, quit). [Keep the main keys in the footer and the rest in a help drawer on `?`](20261218T134042Z-keep-main-keys-in-the-footer.md) keeps only `l/h`, select, filter and quit in the footer.
- The test stub for fzf implements `--filter` as a substring match, with `--accept-nth`, `--tac` and the exit status of fzf, because CI has no fzf.
