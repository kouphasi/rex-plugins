# Contributing

## Layout

Each plugin lives in `lua/<name>/` with its own `init.lua`, `README.md`, and, if it has tests, `test/run.sh`.

## Setup

Tools are pinned in `mise.toml`. Install them and enable the git hooks:

```sh
mise install
mise exec -- npm ci
git config core.hooksPath .githooks
```

The pre-commit hook runs:

- a check that rejects comments in Lua and shell files
- `stylua --check lua` for formatting
- `lua-language-server --check .` for lint
- every `lua/*/test/run.sh`

Run it by hand with `.githooks/pre-commit`. The `commit-msg` hook runs commitlint.

## Tests

Tests run on Rex's Lua through `rex do`, so the `rex` command must be installed.

```sh
./lua/rex_pack/test/run.sh
```

## Comments and decisions

Do not write comments in code. Record why a decision was made, and why the alternatives were not, as an ADR in `lua/<name>/docs/adr/NNNN-title.md`.

## Releases

The repository has one version for all plugins. Tag it as `vX.Y.Z`, following semantic versioning:

```sh
git tag -a v0.2.0 -m "v0.2.0"
```

## Commits

Write commit messages, log messages, and test names in English. Use [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) for commit messages, for example `fix(pane_list): preserve watcher errors`.
