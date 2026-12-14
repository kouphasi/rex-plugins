# 10. Require fzf 0.73.0 or later

## Status

Accepted

## Context

[ADR 9](0009-keep-controls-responsive-during-reloads.md) refreshes the list with `bg-transform`, which prints a `reload-sync` action. fzf 0.72 and earlier drop `reload` payloads printed by `bg-transform`; fzf 0.73.0 fixed this. On those versions `r` and `space` do not update the list, and the picker stops responding to keys until it is closed.

Falling back to `transform` or `reload` on older fzf would make the refresh block controls again, which ADR 9 set out to avoid, and would need a second set of bindings.

## Decision

Require fzf 0.73.0 or later. Before starting fzf, the picker reads `fzf --version`. If the version is older, or fzf is missing, it shows the required and found versions, waits for a key, and closes.

## Consequences

- Users on an old fzf see why the picker does not open instead of a frozen picker.
- The README states the minimum version.
- Users on fzf 0.72 or earlier must upgrade fzf to use the picker.
