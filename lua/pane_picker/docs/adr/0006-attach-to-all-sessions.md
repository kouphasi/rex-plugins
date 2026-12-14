# 6. Attach to all sessions before reading pane layouts

## Status

Accepted

## Context

A Lua action started from a pane can list session IDs with `session.list`, but its control stream is attached only to the pane's session. Reading another session's layout fails, so the picker omits its panes and cannot find a picker left open there.

## Decision

Use `session.attach_all` with the `session` event scope and use the session snapshot returned by that call. This lets both actions read every layout over the same control stream. The picker's separate event watcher still handles block updates.

Track the block IDs returned when opening pickers. Use those IDs to exclude pickers from the list and to close picker blocks individually. The `Panes` label is also available to ordinary blocks, and a floating layer can contain other blocks.
