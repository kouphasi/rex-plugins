# Keep the main keys in the footer and the rest in a help drawer on `?`

## Status

Accepted

## Context

The footer listed every key. With `l` / `h`, `gg` / `G` and `R` / `M`, the picker has 13 default keys. The footer took two lines and still overflowed the picker at the default width, and each new key would make it longer.

Showing only `Help: ?` in the footer always fits, but then no key other than help is visible at a glance. `h` and `l` jump between sessions instead of moving left and right, so they are worth showing.

## Decision

The footer keeps the keys used most and the ones that are hard to guess: `Select: enter | Session: l/h | Filter: / | Quit: q | Help: ?`. The footer is one line, built from the configured keys, so a rebound key is shown under its own name.

`?` opens the help drawer: the footer gains the lines of `PANE_PICKER_HELP` below its key line, and `?` again removes them. The drawer lists the other keys in two lines: moves (`j/k`, `gg/G`, `space`), then list actions (`R/M`, `r`). Because the drawer is part of the footer, it has the footer's color, indent and border, whatever the fzf color theme is, and it opens out of the footer it extends instead of floating over the picker, which is itself a floating layer. Whether the drawer is open is kept in a file in the picker's state directory. The refresh script builds the footer in one place, from the key line and that file, whenever it restores the footer after a load, on `resize`, and on `?`, so a load does not close the drawer.

When a footer line is wider than the picker, the footer falls back to `Help: ?` instead of truncating. A truncated footer cuts a hint in the middle and hides the help key at its end, which is the one key that leads to the rest. While the footer falls back, the drawer starts with the footer keys it hid, without the help hint already on the key line, so `?` still shows `enter`, `l/h`, `/` and `q`. `Refreshing...` replaces only the key line, after the fallback is picked, so the drawer keeps its lines during a refresh at any width. The width is known only inside fzf, so the refresh script picks the footer from `FZF_COLUMNS`, and a `resize` binding picks it again when the picker changes size. A background refresh gets `FZF_COLUMNS` when it starts, and the picker may be resized before it ends. So it does not build the footer itself: it ends with a `transform` that runs the refresh script again, which sees the width at that moment. The load on start on old fzf is a `transform` already, so it builds the footer directly.

On fzf before 0.73.0, the picker replaces `PANE_PICKER_HELP` with a list without refresh, like the footer in [Turn off refresh on fzf before 0.73.0](20261215T153132Z-turn-off-refresh-on-old-fzf.md). Each of the two footers has the help hint only when its own drawer has something to list, so a drawer that lists only refresh does not leave `Help: ?` with nothing behind it on old fzf. The note about the fzf bug moves to `PANE_PICKER_NOTICE`, which the refresh script puts above the footer it picks, so the note does not make the footer fall back.

When no key is bound to `help`, the picker adds no drawer and the footer has no help hint. When every key the drawer would list is turned off, the footer has no help hint, but it still falls back to `Help: ?`, whose drawer then lists the footer keys. Without help, the footer lists every key on the footer line and the drawer lines, and never falls back. A key other than `?` bound to `help` works the same way as `?`, and the footer names it.

The preview window was tried first as the drawer, at the bottom and hidden at start. Its text uses `preview-fg` and starts at the left edge, while the footer uses the `footer` color and is indented, so the two looked like separate parts. Setting `preview-fg` to the footer's color would only match the default theme. A header toggled with `toggle-header` was not chosen either. It would have to start hidden through `hide-header` on `start`, and an fzf without that action refuses to start, which would break the picker on the old versions that [Turn off refresh on fzf before 0.73.0](20261215T153132Z-turn-off-refresh-on-old-fzf.md) keeps working.

## Consequences

- The footer is one line and fits the picker at the default width.
- The filter unbinds `?` like the other keys, so it can be typed.
- The help drawer takes the bottom rows for its lines, and no more than it needs.
- A drawer line wider than the picker is split at ` | `, and the hints that do not fit move to the next line, so the drawer grows by a line instead of cutting a hint off. A single hint wider than the picker is still cut off. When the key line falls back to `Help: ?`, the drawer lines stay.
- A refresh shows `Refreshing...` in place of the key line only, through a `transform` that asks the refresh script for the footer. With the drawer open, the drawer lines stay, so the list does not jump up and down on each `r`. This replaces the fixed `change-footer(Refreshing...)` of [Show refresh progress in the footer](20261214T144528Z-refresh-status-indicator.md).
- A press of `?` or a resize while `Refreshing...` is shown replaces it with the footer, and the load restores the footer again when it ends.
- The picker passes `--no-border --margin=0 --padding=0`, so a border, margin or padding from `FZF_DEFAULT_OPTS` does not apply to it. In fzf 0.75, `FZF_COLUMNS` leaves out the border and margin only in some combinations, and never the padding, so the width check would pass lines that are cut off. Reading those options to subtract them was not chosen: their values can be per side or percentages, and they can also come from `FZF_DEFAULT_OPTS_FILE`. The picker already opens in a layer of its own, so it loses little without a frame.
- The fallback compares the number of characters in a line, plus 3, with `FZF_COLUMNS`. fzf indents the footer by two columns and keeps one more free, so a line of 60 characters is cut at 60 to 62 columns and fits from 63. The hints are ASCII, so the number of characters is their width, unless a key is named with wide characters.
- A resize or `?` between the two presses of `gg` replaces the mark, like a refresh does, and `gg` has to be pressed again.
