# 8. Pause selection tracking while filtering

## Status

Accepted

## Context

When fzf reloads candidates with selection tracking enabled, it briefly changes
the tracking indicator from `+T` to `+T*`, dims the query, and hides the cursor
while it resolves the selected item's identity. Live pane events can repeat this
while the user is typing.

## Decision

Turn off selection tracking before showing the search input. Restore tracking
when Enter or Escape returns to navigation mode, where it keeps the selected
pane stable across reloads and fold changes.

Keep event-driven reloads active during search so the results include changes
to panes as they happen. During search, fzf uses its default selection behavior
as results change.
