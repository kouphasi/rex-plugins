# Restore Codex conversations after a Rex server restart

Status: Accepted

## Context

Rex restores panes when its server restarts. Its built-in Codex resume rule
accepts a conversation ID, but Codex does not currently report that ID to Rex.
See [Rex Session Restore](https://www.superlogical.com/rex/docs/features/session-restore#programs-that-resume).

The same working directory can contain several active Codex conversations.
Choosing the latest conversation by directory can reopen the wrong one.
Looking for open transcript files can also pick up a conversation Codex is
reading for another purpose.

## Decision

Use Codex lifecycle hooks to obtain the active conversation ID and transcript
path. Resolve the foreground Codex ancestor and write the resume report to its
terminal. Hooks can run without a controlling terminal of their own. If there
is no foreground Codex ancestor with a terminal, skip the report.

Use Rex's built-in Program Resume rule to reopen saved conversations as
`codex resume <conversation-id>` in their original panes and working
directories. Rex associates the report with the owning process, so exited
instances and closed panes are excluded. The resumed process uses Codex's
current configuration and waits for input.

Pin the restore target for the life of the process. Prefer the ID from an
explicit `codex resume <conversation-id>` launch. For a plain launch, pin
the first conversation ID supplied by a hook, even if the transcript has
yet to be written. Codex can defer the initial hook until the first prompt.
Require a saved transcript before sending a report. A later in-app switch
does not overwrite the target.

Enable detection for the built-in Codex rule so Rex can save a running
`codex resume <conversation-id>` again before the next prompt.

The hook uses POSIX shell and macOS system tools for process inspection,
file operations, and resume reports. Use `jq` to decode Codex's JSON input
so paths and other fields keep their JSON escaping semantics.

### Hook runtime

Keep the hook in POSIX `sh` so it runs without a standalone Lua interpreter.
The hook starts in the Codex process tree, where it can identify its parent,
locate the foreground terminal, and sign and write the report using the token
inherited from that terminal.

Rex's embedded Lua runs on the server. Moving the hook there would require an
extra request to pass process and terminal context from Codex. Keep terminal
reporting and token handling in the local hook. Use Rex's Lua configuration
to enable detection of running `codex resume` commands.
