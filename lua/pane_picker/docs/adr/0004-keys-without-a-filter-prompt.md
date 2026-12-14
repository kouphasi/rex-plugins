# 4. Plain keys, filter on demand

## Status

Accepted

## Context

Moving with `j` and `k` should work without a modifier, but fzf types every key into its query.

## Decision

The filter input is hidden until `/` shows it. While it is shown, the configured keys are unbound. `enter` and `esc` stay bound. While filtering, Enter accepts the highlighted result in a single press and keeps the search open when there are no matches. Escape hides the input and restores the navigation keys. With the input hidden, both keys use their configured actions.

## Consequences

- Their actions are passed through environment variables, because embedding them in `transform` output nests quotes.
- The footer leaves out up and down, which are obvious, to keep the list uncluttered.
