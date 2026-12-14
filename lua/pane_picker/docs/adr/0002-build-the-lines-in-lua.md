# 2. Build the list lines in Lua

## Status

Accepted

## Context

The list needs session, tab, and pane data from the server, and must be redrawn whenever they change.

## Decision

A Lua action builds the lines and returns them. The shell script runs it through `rex do` and feeds the result to fzf.

## Consequences

- `rex do` runs on the server and its `print` does not reach the caller, so the lines are the return value.
- fzf cannot fold, so the action receives the IDs of folded sessions and tabs and rebuilds the lines without their panes.
- Each line has an ID made of its kind and block ID. Header and pane lines can point at the same block, and fzf would lose the selection after a reload without it.
- `block.method` calls are slow. Folded tabs call it only for the pane their name needs. `process` walks ancestor processes, so it is skipped when the title and the agent's status are already known.
- There is no API to tell whether a tab was named, so a tab whose name matches the default format counts as unnamed.
- The number of tabs is known only after the whole session is read, so session headers are filled in afterwards.
