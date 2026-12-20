# Cycle tabs by recent use

## Status

Accepted

## Context

Rex has no action that goes back to the tab used last. Rex keeps a focus history per session, which `focus_history.reverse` walks from the newest entry with a cursor. Each call moves the server's focus to the block it returns. The history repeats tabs and does not list tabs never focused. Changing the focus on the server alone does not change what the app shows.

Calling `focus_history.reverse` by hand showed that a cursor stops working once the same caller moves the focus another way: the next call with that cursor returns `reversed = false`. Closed tabs were not returned.

## Decision

`latest_tab` builds an order of tabs that starts with the current tab and adds tabs as the history first lists them. Presses within `repeat_sec` (0.5 seconds by default) move one step along this order and wrap to the start after the last tab. A press builds the order again from the current tab when any of these holds:

- the last press was longer than `repeat_sec` ago,
- the last press was in another session, because each session has its own tabs and history,
- the current tab is not the one the last press selected, because the tab was switched another way. This assumes the app shows the tab selected by the last press before the next press arrives.

Going forward reads the history only when the next step needs a tab not in the order yet, and reads one new tab at a time. Most presses go back one tab, so reading the whole history on each press was not chosen, because each read also moves the focus. Going backward reads the history only when it wraps from the first tab to the last, because only then does it need the last tab of the order. It then reads the rest of the history at once. Otherwise the previous tab is already in the order.

The cursor is kept between presses. When a kept cursor returns `reversed = false`, the read starts once more from the newest entry. The tabs this cycle selected are at the top of the history by then and are already in the order, so they are skipped, and the older entries come in the order they were used.

One press makes at most 200 `focus_history.reverse` calls, shared by every tab it reads, so a long history of the same few tabs cannot stall a press. When the history runs out or the calls run out, the open tabs not in the order yet are added in the order `session.view` lists them, so every tab can be reached.

Each press reads `session.view` and drops the tabs it no longer lists from the order, so a tab closed earlier or during the cycle is never selected. Reading it once per press costs one call, and it also gives the active window used below.

When the action has no block, as from the command palette, the session's active window is the current tab.

Each press compares `os.clock()` with the time of the previous press. No timer watches the interval in the background. In Rex's Lua, `os.clock()` advances with wall time.

The tab is changed with `rex.client.queue("session.select", ...)`, so the app shows the new tab.

## Consequences

- Pressing the key repeatedly works like Alt-Tab in most window managers.
- The order is fixed during one cycle, even though each step adds new entries to the focus history.
- When the calls run out before the history does, the rest of the tabs are added in tab order, so a tab used before can come after a tab never used. The README notes this.
- A tab opened during a cycle joins the order only if the history has not run out yet. Otherwise it waits for the next cycle.
