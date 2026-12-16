# Render watcher status in fzf

## Status

Superseded by [Refresh the picker on demand](../20261214T141308Z-keep-controls-responsive-during-reloads.md), which removed the event watcher.

## Context

The Rex event watcher writes its startup status and diagnostics to stderr. While fzf owns the terminal, that output can overwrite the picker or run into its key hints.

## Decision

Send watcher stderr to the fzf footer over the picker's existing Unix socket. Keep the key hints on the first line and replace the status on the next line with each message. If no key hints are configured, show only the status line. Retry briefly because the watcher can report its status before fzf starts listening.

## Consequences

- fzf draws the status and key hints on separate lines in one footer.
- The latest watcher diagnostic remains visible while the picker is open.
