# rex_plugins

A loader that fetches plugins with git, adds them to `package.path`, and loads them. Like lazy.nvim, it can manage itself too.

## Usage

After the bootstrap lines in the [repository README](../../README.md), pass a list of specs to `setup`:

```lua
require("rex_plugins").setup({
  {
    "rin2yh/rex-plugins",
    rev = "pane_list/v0.1.0",
    dir = "~/workspace/rex-plugins",
    main = "pane_list",
    opts = { open_key = "cmd+p" },
  },
})
```

A spec takes these keys:

- `[1]`: `owner/repo` on GitHub, or a git URL.
- `rev`: a tag or commit SHA to pin to. Plugins in this repository are tagged `<plugin>/vX.Y.Z`.
- `dir`: a local directory. When it exists, it is loaded instead of a clone.
- `name`: the directory name to clone into. Defaults to the last part of `subdir`, or the repository name.
- `subdir`: a directory in the repository, such as `lua/pane_list`. Only that directory is checked out, using a partial clone and sparse checkout.
- `main`: the module to load. If it has `setup`, it is called with `opts`.
- `opts`: the table passed to `setup`.

Specs with the same `name` share a single clone, which holds one version. If they ask for different `rev`s, the first one is used.

To check out just one plugin from this repository, without the other plugins, use `subdir`:

```lua
{ "rin2yh/rex-plugins", rev = "pane_list/v0.1.0", subdir = "lua/pane_list", main = "pane_list", opts = { open_key = "cmd+p" } }
```

Each `subdir` gets its own clone, so each plugin can be pinned to its own tag.

A plugin that fails to clone or load is skipped with a warning in the log. It does not stop other plugins or Rex from starting.
