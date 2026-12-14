# 9. Refresh the picker on demand

## Status

Accepted

## Context

Event-driven refreshes can start while the user is moving the cursor. With field-based tracking, fzf blocks controls while Rex queries every session. Dropping tracking lets the cursor land on a different item when the list changes.

## Decision

Load the list on open and refresh it on request. Folding also requests a refresh so the list reflects the new fold state. Gather the updated list into a temporary snapshot in the background, then ask fzf to replace the list from that local file. Track session and tab rows by their own IDs and pane rows by block ID.

## Consequences

- Session changes become visible when the user refreshes or reopens the picker.
- The current list remains usable while Rex builds the next snapshot.
- A row that still exists keeps focus even when its position changes.
