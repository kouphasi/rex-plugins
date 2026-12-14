# 5. Remove the jq dependency

## Status

Accepted

## Context

The pane picker decodes pane rows from `rex do` and filters the JSON event stream with `jq`. Rex Lua scripts can write plain text to stdout and subscribe to events by name.

## Decision

Use a Lua script to invoke the existing list action and write its result to stdout for fzf. Subscribe to relevant events with `rex.on` and group reloads into 0.3-second windows.

Keeping the shell pipelines would still require a JSON parser for both the action result and the event stream. Lua handles both through Rex's existing APIs.

## Consequences

- The list action retains its return value for other callers.
- The timer starts on the first relevant event, so continuous events cannot postpone a reload indefinitely.
- Events from the picker's own terminal are excluded to prevent reload loops.
- The watcher posts reload requests to fzf over its Unix socket.
