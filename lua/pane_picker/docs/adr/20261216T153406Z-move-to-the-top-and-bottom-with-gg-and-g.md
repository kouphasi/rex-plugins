# Move to the top and bottom with `gg` and `G`

## Status

Accepted

## Context

`j` and `k` move one row at a time, and `]` and `[` move by session ([Jump between sessions with `]` and `[`](20261216T134559Z-jump-between-sessions.md)). Reaching the first or last row still takes many presses. Vim moves there with `gg` and `G`. fzf has `first` and `last` actions, but `--bind` takes one key per binding, so `gg` cannot be bound as it is.

fzf exports `$FZF_ACTION`, the name of the last action performed, and `$FZF_KEY`, the key being pressed, to `transform`. An action printed by `transform` counts as performed, so the next key sees its name. Some actions leave `$FZF_ACTION` as it was. A `transform` that prints nothing does, and so do `reload` and `reload-sync`. A key with no binding performs no action, so it leaves `$FZF_ACTION` as it was too.

## Decision

`G` runs `last`. A key in `keys` made of one character typed twice, such as `gg`, binds that character to a `transform`. On a press, the `transform` checks two things: `$FZF_ACTION` is `deselect-all`, and the file `pending` in the picker's state folder holds `$FZF_KEY`. When both hold, it runs the action for the key. Otherwise it writes `$FZF_KEY` to `pending` and prints `deselect-all`.

`deselect-all` marks that a first press came. The picker does not use `--multi`, so it does nothing on screen. Any other bound key in between performs its own action, which replaces the mark, so `g`, `j`, `g` does not move to the top, and no other key has to clear `pending`. `pending` tells apart keys typed twice when more than one is bound, so with `gg` and `dd`, `g`, `d` runs neither. A third `g` after `gg` starts over, as in Vim.

When the action is itself a `transform`, such as `toggle`, its command runs inside the outer `transform` instead of being printed. fzf fills placeholders such as `{1}` in the outer command before it runs, quoted for the shell. Printing the action inside quotes would break that quoting, and the inner `transform` would get the values without it.

For the mark to be replaced, every bound key in between has to record an action. `refresh.sh` prints `ignore` where it used to print nothing: a toggle on a pane row, and a session jump with no session to go to. A fold prints `ignore+reload-sync(...)` instead of `reload-sync(...)`. Without this, `G`, `g`, `]` on the last session, `g` moved to the top.

These were not chosen:

- A state file alone, written on the first press and removed on the second. Every other key would have to remove it too, or `g`, `j`, `g` would still move to the top. With `$FZF_ACTION` checked as well, the file only names the key.
- A time limit on the second press, like Vim's `timeoutlen`. It needs a clock, and the same keys would act differently when pressed slowly.
- A different no-op action as the mark for each key typed twice. fzf has few actions that do nothing on screen, so this would limit how many such keys can be bound.

Binding a character both alone and twice, such as `g` and `gg`, raises an error when the picker opens, because fzf would have only one binding for `g`. Two spaces are not taken as a key typed twice, because fzf names that key `space`.

The filter unbinds `g` and `G` like the other keys, so they can be typed ([Pause selection tracking while filtering](20261214T114452Z-pause-selection-tracking-while-filtering.md)). The help lists them as `Top/Bottom: gg/G` on the moves line ([Show keys in a help panel on `?`](20261216T142652Z-show-keys-in-a-help-panel.md)).

## Consequences

- `gg` and `G` move to the first and last row of the list fzf shows, folded or filtered.
- Any action can be bound to a character typed twice, for example `dd = "next_session"`, next to `gg`.
- `g` alone does nothing visible.
- A key with no binding between the two presses does not start over, so `g`, `x`, `g` moves to the top. fzf cannot bind every other key at once. Keys turned off with `false`, and `r` on fzf before 0.73.0, count as having no binding.
- If a refresh finishes between the two presses, the footer update it prints replaces the mark, and `gg` has to be pressed again.
- A new `transform` that can print nothing, or prints only a reload, has to print `ignore` too, or `gg` will see the mark through it.
- Each `g` runs a shell. The list is small, so this is quick.
