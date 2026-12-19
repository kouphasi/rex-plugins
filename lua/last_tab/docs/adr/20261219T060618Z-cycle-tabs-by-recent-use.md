# Cycle tabs by recent use

## Status

Accepted

## Context

Rex has no action that goes back to the tab used last. Rex keeps a focus history per session, which `focus_history.reverse` walks from the newest entry with a cursor. The history repeats tabs and does not list tabs never focused. Changing the focus on the server with `session.select` alone does not change what the app shows.

## Decision

`last_tab` builds an order of tabs that starts with the current tab and adds tabs as the history first lists them. Presses within `repeat_sec` (0.5 seconds by default) move one step along this order and wrap to the start after the last tab. A press after a longer pause, or in another session than the last press, builds the order again from the current tab. The order belongs to one session, because each session has its own tabs and history.

Going forward reads the history only when the next step needs a tab not in the order yet, and reads one new tab at a time. Most presses go back one tab, so reading the whole history on each press was not chosen. Going backward needs the last tab of the order, so `last_tab_reverse` reads the rest of the history at once. One read stops after 200 history entries, so a long history of the same few tabs cannot stall a press. The limit is noted in the README.

When the history runs out, tabs never focused are added in the order `session.view` lists them, so every tab can be reached.

Each press compares `os.clock()` with the time of the previous press. No timer watches the interval in the background. In Rex's Lua, `os.clock()` advances with wall time.

The tab is changed with `rex.client.queue("session.select", ...)`, so the app shows the new tab.

## Consequences

- Pressing the key repeatedly works like Alt-Tab in most window managers.
- The order is fixed during one cycle, even though each step adds a new entry to the focus history.
- When 200 entries in a row name tabs already in the order, the remaining tabs are added in tab order, so a tab used before can come after a tab never used.
