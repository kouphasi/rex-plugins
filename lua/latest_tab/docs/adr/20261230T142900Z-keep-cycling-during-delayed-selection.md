# Keep cycling when tab selection is one press behind

## Status

Accepted. Amends the manual switch rule for cycling tabs by recent use.

## Context

A queued selection may still be pending at the next press. Restarting on every mismatch can repeat tabs and skip others. The observed tab alone cannot distinguish a delayed selection from a manual return to the previous tab.

## Decision

Within the repeat interval in the same session, continue when the current tab matches either end of the last requested step. Record the source from the cycle position because the visible tab may already be one step behind. Restart if the pending destination closes or another tab is selected.

## Consequences

Rapid presses can advance through the cycle with a one-press delay in either direction. A quick manual return to the source also continues the cycle. Longer delays can still restart it.
