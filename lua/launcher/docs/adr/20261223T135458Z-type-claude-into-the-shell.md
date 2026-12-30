# Type claude into an interactive shell

Status: Accepted. The plugin name, action names, and options are now decided in [Launch any registered app](20261224T155511Z-launch-any-registered-app.md).

## Context

The new tab should behave like any other tab: the user's shell configuration applies, and a shell is left after Claude Code exits. A terminal block can start a program with `command`, or start the usual shell and type text into it with `initial_input`.

A block started with `command` closes when the program exits. Its shell reads interactive startup files such as `.zshrc` only when asked to.

A new block that is given no `cwd` starts in the home directory, not in the directory of the focused pane.

## Decision

Start the block without `command` and pass `claude` and a newline as `initial_input`. The block is then an ordinary interactive login shell, whichever shell the user has.

Read the working directory from the `process` method of the focused block and pass it as `cwd`. Leave it out when there is no focused block or the block is not a terminal. Rex cannot read the directory of another user's process, such as `sudo` or macOS `top`, so use the nearest parent process that has one.

Create the tab with focus, then run `rex -C <client> do session.select` in a detached process, as `pane_picker` does. Focus on the server alone does not change which tab the app shows. `rex.client.queue` was tried first, but with a key press the app often stayed on the old tab. The app performs queued actions as soon as the action returns, probably before it learns about the new tab. Calling `client.perform` inside the action was not chosen, because it waits for the client that is itself waiting for the action.

Run that command through the login shell. The Rex server's own `PATH` can lack the directory that holds `rex`, such as `/opt/homebrew/bin`. `csh` and `tcsh` reject `-l` together with `-c`, so run them with `-c` alone. They still read `.cshrc` or `.tcshrc`.

Name the plugin `claude_launcher` and the action `claude_tab`. The plugin can then open Claude Code in other places, such as a split pane, with one action for each. The key option is `tab_key`, not `open_key` as in `pane_picker`, so that each action can have its own key option.

Bind no key by default, so that installing the plugin does not replace an existing shortcut. `cmd+t` keeps opening a plain shell.

Suggest `cmd+i` in the README, with `i` for AI. It is in neither Rex's [default shortcuts](https://www.superlogical.com/rex/docs/reference/mac-actions.md) nor Neovim's [default mappings](https://neovim.io/doc/user/vim_diff/), and it needs one modifier, like `cmd+p` for `pane_picker`. Rex already uses `cmd+shift+t` to undo a close, `cmd+shift+c` to enter copy mode, and `cmd+alt+t` to reveal the toolbar. `ctrl+cmd+c` is free but needs two modifiers and is close to `cmd+c`.

## Consequences

- Aliases and functions named `claude` are used, and the command appears in the shell history.
- Claude Code starts only after the shell has finished its startup files.
- The terminal can show the typed command once before the shell draws its prompt.
