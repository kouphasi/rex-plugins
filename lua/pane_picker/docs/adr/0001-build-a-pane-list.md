# 1. Build a pane list

## Status

Accepted

## Context

Rex's Activity sidebar lists tabs only. Panes inside a split tab cannot be found from it.

## Decision

Show every pane of every session and tab in fzf, in a layer pane, and jump to the one picked.

## Consequences

- The key that opens the list closes it when the pressed tab already shows one. Lists left elsewhere keep watching events while hidden, so lists in any session are closed.
- Calling `rex` from inside the list pane makes it a CLI client, which cannot switch the app's screen. The list is given the ID of the client that opened it, and targets that client.
- `rex focus` alone moves only the server's focus, not the app's screen.
- When fzf is aborted with `q` it exits non-zero, and Rex may keep the pane, so the list closes its pane itself.
