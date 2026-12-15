# 10. Turn off refresh and fold on fzf before 0.73.0

## Status

Accepted

## Context

[ADR 9](0009-keep-controls-responsive-during-reloads.md) refreshes the list with `bg-transform`, which prints a `reload-sync` action. fzf 0.72 and earlier drop `reload` payloads printed by `bg-transform`; fzf 0.73.0 fixed this. On those versions `r` and `space` do not update the list, and the picker stops responding to keys until it is closed. Moving, filtering, selecting and closing do not use `bg-transform` and work on those versions.

Refusing to start on an older fzf would take away the features that still work. Falling back to `transform` or `reload` would make the refresh block controls again, which ADR 9 set out to avoid.

## Decision

The Lua side passes the refresh and fold bindings and a footer without their key hints in separate environment variables. Before starting fzf, the picker reads `fzf --version`. On fzf 0.73.0 or later, or when the version cannot be read, it adds those bindings and shows the full footer. On older fzf it leaves them out, hides their key hints, and shows a footer line that names the fzf bug and says refresh and fold are off.

## Consequences

- Users on an old fzf can still pick panes, and see why `r` and `space` do nothing.
- The list on an old fzf reflects the state at open time, with every session and tab unfolded.
- The README states which keys need fzf 0.73.0.
