# Launch any registered app

Status: Accepted

## Context

`claude_launcher` opened only Claude Code. Nothing in how it opens a tab or a split depends on Claude Code except the command it types, so the same plugin can open Neovim or any other command-line app.

## Decision

Rename the plugin to `launcher` and take the apps from `opts.apps`, a table from app name to options. Names are then unique, and `command` can default to the name.

Register two actions for each app, `<name>_tab` and `<name>_split`. Each app then has its own title and keywords, and the `claude_tab` and `claude_split` actions keep their names. One pair of actions that takes the app as an argument was not chosen, because it could not have a title for each app and would break existing bindings.

Accept only lowercase letters, digits, and underscores in names, because the name becomes part of the action names and Rex drops actions whose names use anything else. Check every app before registering any, so that a mistake does not leave some of the apps registered. Register them in order of name, because Lua does not keep the order of table keys.

Register no app by default. A built-in `claude` would add actions for users who only want other apps.

Do not keep `claude_launcher` as an alias. A checkout limited to its directory with `subdir` would not contain `launcher`, so the alias would not work for every user. The README explains how to change the configuration.

How the shell is started and how the pane is split stay as decided in [Type claude into an interactive shell](20261223T135458Z-type-claude-into-the-shell.md) and [Split the focused pane with a separate action](20261224T031429Z-split-the-focused-pane.md).

## Consequences

- Users of `claude_launcher` have to change `main` and move their options into `apps.claude`.
- The same program can be registered more than once under different names, for example with other arguments.
