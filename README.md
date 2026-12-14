# rex-plugins

A monorepo of plugins for [Rex](https://www.superlogical.com/rex). Each plugin has its own README.

| Directory | What it does |
| --- | --- |
| [lua/rex_plugins](lua/rex_plugins) | A loader that fetches plugins with git and loads them |
| [lua/pane_list](lua/pane_list) | Lists panes across all sessions and tabs, and jumps to the one you pick |

## Installation

Put the following at the top of `~/.config/rex/init.lua`. It uses your local clone if there is one, and otherwise clones this repository into `~/.local/share/rex/plugins`.

```lua
local dev = os.getenv("HOME") .. "/workspace/rex-plugins"
local root = os.getenv("HOME") .. "/.local/share/rex/plugins/rex-plugins"
local self = io.open(dev) and dev or root
if not io.open(self) then
  rex.exec({ "git", "clone", "--filter=blob:none", "https://github.com/rin2yh/rex-plugins.git", root })
end
package.path = self .. "/lua/?/init.lua;" .. package.path
```

Then pass the plugins you want to the loader. See the [loader's README](lua/rex_plugins/README.md) for the spec format.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT
