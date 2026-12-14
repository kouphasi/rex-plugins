# rex_plugins

A loader that fetches plugins with git, adds them to `package.path`, and loads them. Like lazy.nvim, it can manage itself too.

## Usage

After the bootstrap lines in the [repository README](../../README.md), pass a list of specs to `setup`:

```lua
require("rex_plugins").setup({
  {
    "rin2yh/rex-plugins",
    rev = "<commit SHA>",
    dir = "~/workspace/rex-plugins",
    main = "pane_list",
    opts = { open_key = "cmd+p" },
  },
})
```

A spec takes these keys:

- `[1]`: `owner/repo` on GitHub, or a git URL.
- `rev`: a commit SHA to pin to.
- `dir`: a local directory. When it exists, it is loaded instead of a clone.
- `name`: the directory name to clone into. Defaults to the repository name.
- `subdir`: a directory in the repository, such as `lua/pane_list`. Only that directory is checked out, using a partial clone and sparse checkout.
- `main`: the module to load. If it has `setup`, it is called with `opts`.
- `opts`: the table passed to `setup`.

To use several plugins from the same repository, list one spec per `main`. They share a single clone.

To take just one plugin from this repository without the loader or the other plugins, use `subdir`:

```lua
{ "rin2yh/rex-plugins", subdir = "lua/pane_list", main = "pane_list", opts = { open_key = "cmd+p" } }
```

Specs that share a clone add their `subdir` to it. A spec without `subdir` checks out the whole repository.

A plugin that fails to clone or load is skipped with a warning in the log. It does not stop other plugins or Rex from starting.
