# 10. Show refresh progress in the footer

## Status

Accepted

## Context

A refresh queries every attached session through Rex. On a few sessions this finishes within a tenth of a second, but on many sessions or a slow Rex it takes long enough that the picker looks frozen. Nothing in the picker changes until the list is replaced, so the user cannot tell whether the keypress registered.

The refresh runs as an fzf background action (`bg-transform:bash refresh.sh`). fzf does not display the standard error of that process, so printing a message there, which an earlier attempt did, is invisible. The footer is the part of the picker that fzf can change while the list stays usable, and `change-footer` can be used both as a key binding action and as an action emitted from the background process.

## Decision

Show `Refreshing...` in the footer for the duration of the refresh.

- The refresh binding cancels the previous background action, sets the footer to `Refreshing...`, and starts `refresh.sh`.
- `refresh.sh` builds the snapshot in the background and, when it finishes, prints the actions that replace the list and restore the original key hints in one `bg-transform` output.
- When the snapshot file cannot be created or the snapshot fails, `refresh.sh` prints only the action that restores the footer.
- `change-footer` is the last action and uses the `change-footer:` form. The key hints come from user configuration and may contain `)`, which would end the parenthesized form early. The colon form takes the rest of the line as its argument.
- When `refresh.sh` receives `TERM`, `INT` or `HUP`, it kills the Rex query it started and removes the snapshot. The query runs as a background job of a non-interactive shell, so it would otherwise keep running after the script is cancelled.
- `refresh.sh` waits for at least `REX_PANE_PICKER_REFRESH_DELAY` seconds, 0.2 by default, before producing its output. Without a lower bound the common case finishes before a frame is drawn and the indicator never appears.

The key hints come from `PANE_PICKER_FOOTER`, which the picker sets from the configured keys, so a user who rebinds keys still gets their own hints back.

## Consequences

- The user sees that the refresh started and that it ended, even when the list does not change.
- Every refresh takes at least 0.2 seconds. The delay runs alongside the Rex query, so a refresh that is already slower is not delayed further.
- A refresh that is cancelled by another refresh leaves the newer one responsible for restoring the footer.
- The restoration depends on the background process producing output; fzf keeps the footer unchanged if the process is killed.
