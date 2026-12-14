# 3. Refresh on events

## Status

Accepted

## Context

The list must stay current while it is open, without polling.

## Decision

`rex events` is filtered by an allowlist of events that can change the list, and each match reloads fzf. Events arriving within 0.3 seconds are merged into one reload.

## Consequences

- `rex do` emits client connection events itself, so without the allowlist each reload would trigger another, forever.
- The list's own fzf emits `process_changed`, so that event is excluded for the list pane.
- Merging uses `read -t` with fractional seconds, which needs bash.
- Events that arrive before fzf listens may fail to reload. That is acceptable.
- The folded IDs live in a file made for each list pane and removed with it, so a reopened list starts unfolded. fzf reads the file on every reload, so its path is not expanded in advance.
