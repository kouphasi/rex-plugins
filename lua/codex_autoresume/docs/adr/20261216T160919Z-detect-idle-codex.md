# Restart Codex before the first prompt

Status: Accepted

## Context

The [conversation restore hook](20261216T152950Z-restore-codex-conversations.md)
can run as late as the first prompt. Until then, Rex has no conversation ID
and restores the pane as a shell.

## Decision

Detect the exact command `codex` and open a fresh prompt in the same
directory. Choosing the latest conversation could open another pane's work.
Matching only the bare command avoids replaying prompts or subcommands.

Once the hook reports a saved conversation, its resume command takes
precedence over detection for the same process.
