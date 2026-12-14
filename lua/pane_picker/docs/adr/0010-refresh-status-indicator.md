# 0010 Refresh status indicator

## Context
When the pane picker refreshes, the user has no visual feedback that a refresh is in progress. This can lead to confusion, especially if the refresh takes a moment.

## Decision
Add a line to `lua/pane_picker/refresh.sh` that writes a simple status message to `stderr` at the start of the refresh. The message `Refreshing...` is printed using `printf "\rRefreshing..." >&2`. This output is displayed in the picker’s footer or terminal, informing the user that a refresh is underway.

## Consequences
- Provides immediate user feedback during refresh.
- No functional impact on the refresh logic.
- Minimal overhead.
