# Contributing

## Layout

Each plugin lives in `lua/<name>/` with its own `init.lua`, `README.md`, and, if it has tests, `test/run.sh`.

## Setup

Tools are pinned in `mise.toml`. Install them and enable the git hooks:

```sh
mise install
git config core.hooksPath .githooks
```

The pre-commit hook runs:

- `stylua --check lua` for formatting
- `lua-language-server --check .` for lint
- every `lua/*/test/run.sh`

Run it by hand with `.githooks/pre-commit`.

## Tests

Tests run on Rex's Lua through `rex do`, so the `rex` command must be installed.

```sh
./lua/rex_plugins/test/run.sh
```

## Commits

Write commit messages, log messages, and test names in English.
