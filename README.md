# rex-plugins

Plugins for [Rex](https://www.superlogical.com/rex), inspired by Vim keybindings and Neovim's plugin ecosystem. Each plugin has its own README.

| Directory | What it does |
| --- | --- |
| [lua/rex_pack](lua/rex_pack) | Fetches plugins with git and loads them |
| [lua/codex_autoresume](lua/codex_autoresume) | Restores Codex conversations in their original Rex panes |
| [lua/pane_picker](lua/pane_picker) | Picks a pane from any session or tab and jumps to it |
| [lua/launcher](lua/launcher) | Opens any registered app, such as Claude Code or Neovim, in a new tab or split pane, running in your usual shell |
| [lua/latest_tab](lua/latest_tab) | Goes back to the last used tab and cycles tabs by recent use |

## Installation

Put this at the top of `~/.config/rex/init.lua`:

```lua
local dev = os.getenv("HOME") .. "/workspace/rex-plugins"
local root = os.getenv("HOME") .. "/.local/share/rex/plugins/rex-plugins"
local self = io.open(dev) and dev or root
if not io.open(self) then
  rex.exec({ "git", "clone", "--filter=blob:none", "https://github.com/rin2yh/rex-plugins.git", root })
end
package.path = self .. "/lua/?/init.lua;" .. package.path
```

`dev` is your local clone. If it does not exist, the code uses `root` and clones the repository there on first run. Change `dev` if your clone is somewhere else.

Then pass your plugins to the loader. See the [rex_pack README](lua/rex_pack/README.md).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT
