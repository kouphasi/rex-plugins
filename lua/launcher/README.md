# launcher

Open any command-line app, such as Claude Code or Neovim, in a new tab of the current session, or in a split beside the focused pane.

The new tab or pane runs your usual login shell and types the app's command into it, so aliases, functions, and `PATH` from files like `.zshrc` apply. When you quit the app, you are back at the shell prompt.

Requires the commands you register, and `rex` on your login shell's `PATH`.

> [!IMPORTANT]
> To switch to the new tab, turn on **Remote Control** in Rex under **Settings → General → Client Info**.

## Usage

```lua
require("rex_pack").setup({
  {
    "rin2yh/rex-plugins",
    main = "launcher",
    opts = {
      apps = {
        claude = { tab_key = "cmd+i", split_key = "cmd+shift+i", keywords = "agent" },
        nvim = { title = "Neovim", command = "nvim ." },
      },
    },
  },
})
```

Each key in `apps` is the name of an app. It can use lowercase letters, digits, and underscores. An app named `nvim` gets two actions: `nvim_tab` opens it in a new tab, and `nvim_split` opens it in a split.

Options for each app, all optional:

- `command`: the command line typed into the shell. Defaults to the name. For example, `"claude --continue"` continues the last conversation in the directory.
- `title`: the name shown in the action titles. Defaults to the name with its first letter in upper case.
- `keywords`: extra search keywords for the actions, separated by spaces.
- `tab_key`: the key that opens the tab.
- `split_key`: the key that splits the focused pane.
- `split_direction`: where `split_key` puts the new pane: `"auto"`, `"right"`, `"left"`, `"down"`, or `"up"`. Defaults to `"auto"`, which divides the longer side of the focused pane, like `cmd+enter` in Rex: a wide pane is split to the right and a tall one down.

Keys you leave out are not bound. You can also bind the actions yourself, for example to always split down with a second key:

```lua
rex.bind("ctrl+cmd+shift+i", "claude_split", { direction = "down" })
```

The tab or pane starts in the working directory of the focused pane. If Rex does not know that directory, it starts in your home directory.

## Migrating from claude_launcher

This plugin replaces `claude_launcher`. Change `main` to `"launcher"`, and `subdir` if you set it. Move your options into `apps.claude`:

```lua
opts = { apps = { claude = { tab_key = "cmd+i", split_key = "cmd+shift+i", keywords = "agent" } } }
```

The `claude_tab` and `claude_split` actions keep their names, so your own bindings still work. Splits used to go to the right by default. To keep that, set `split_direction = "right"`, or pass `{ direction = "right" }` in your own bindings.
