# Restore focus after reading tab history

## Status

Accepted. Amends the decision to cycle tabs by recent use.

## Context

Rex 1.0.1 moves focus on every successful history read, even for tabs already in the cycle. This can change which pane receives input, cancel a zoom, or open a minimized layer. Leaving focus on the oldest entry also changes the order seen by the next cycle.

## Decision

Keep the pre-read window state from `session.view`. Record each window on its first visit during the press, including windows skipped by the cycle. Restore their saved focused panes in reverse order of first visit, ending on the starting pane before queuing the selection. This preserves the relative recency of tabs without replaying every duplicate pane entry. Restore a tiled zoom before focusing a floating pane, then restore minimized layers and their stacking order.

Retry only when the first call rejects a cursor from the previous press. A cursor obtained during this press can reach the end normally. A failed API call triggers restoration and aborts the cycle. Only exhaustion or the 200-read limit appends the remaining tabs in tab order.

Keep one cycle per client, using the session ID when there is no client ID. Discard expired cycles on the next press. Measure the interval from completion of the last action so time spent reading and restoring focus does not shorten the interval.

Both actions raise the error after `step` finishes cleanup. Rex treats a nil action result as no output, so returning an error as a second value can hide a failed press.

## Consequences

Restoration costs additional calls per distinct window and layer. It cannot prevent transient focus changes or reproduce the exact pane history. If a pane disappears during restoration, continue restoring the others and report the error without selecting another tab.
