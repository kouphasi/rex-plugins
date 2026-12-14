# 7. Build picker bindings and update folds in Lua

## Status

Accepted

## Context

The picker opens fzf in a Rex terminal block. Its key bindings and footer come from the Lua plugin configuration, and each picker has its own fold state.

## Decision

Build the fzf arguments in the Lua action that opens the picker. Run the list script with a fold ID when fzf requests a toggle, and replace the fold state file atomically so event-driven reloads can read it during the update.

Keep a shell launcher to own the interactive fzf process, stop the watcher on exit, and dispatch the selected IDs through the Rex CLI. The fzf transforms use the shell to inspect the current input mode and print the next action.

## Consequences

- The Lua action reports an invalid binding before opening the terminal block.
- Both fzf and the event watcher can reload using the same list command.
