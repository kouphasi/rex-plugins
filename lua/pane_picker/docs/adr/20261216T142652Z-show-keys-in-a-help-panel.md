# Show keys in a help panel on `?`

## Status

Accepted

## Context

The footer listed every key. With `]` and `[` ([Jump between sessions with `]` and `[`](20261216T134559Z-jump-between-sessions.md)), it took two lines and still overflowed the picker at the default width. Each new key would make it longer. The footer also takes rows from the list all the time, while the key list is needed only now and then.

## Decision

The footer shows only `Help: ?`. `?` runs `toggle-preview`. The preview window sits at the bottom, below the footer, and starts hidden. Its height is the number of lines in the key list, counted when the picker opens, so a new line or a turned-off key changes it without editing a number. It hides its scroll position, because the whole list fits, and sets `nowrap`, because `--preview-window` only overrides the options it names and a `wrap` in `FZF_DEFAULT_OPTS` would push the second line out of the fixed height. Its command prints `PANE_PICKER_HELP`, which holds the key list in two lines: moves, then actions. The list includes `?` itself, so the way to close it is on screen.

On fzf before 0.73.0, the picker replaces `PANE_PICKER_HELP` with a list without refresh, like the footer in [Turn off refresh on fzf before 0.73.0](20261215T153132Z-turn-off-refresh-on-old-fzf.md).

When no key is bound to `help`, the picker adds no preview and shows the full key list in the footer, as before. A key other than `?` bound to `help` works the same way as `?`, and the footer names it.

Swapping the footer text with `change-footer` was not chosen, because the refresh script restores the footer after each load, which would close the help. A header toggled with `toggle-header` was not chosen either. It would have to start hidden through `hide-header` on `start`, and an fzf without that action refuses to start, which would break the picker on the old versions that [Turn off refresh on fzf before 0.73.0](20261215T153132Z-turn-off-refresh-on-old-fzf.md) keeps working.

## Consequences

- The list keeps all rows except one for the footer, and the footer no longer overflows.
- The filter unbinds `?` like the other keys, so it can be typed.
- The help panel takes the bottom rows for its lines and a border, and no more than it needs.
- Lines wider than the picker are cut off instead of wrapped, because wrapped lines would not fit the fixed height.
