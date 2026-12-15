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

- a check that rejects comments in Lua and shell files
- `stylua --check lua` for formatting
- `lua-language-server --check .` for lint
- every `lua/*/test/run.sh`

Run it by hand with `.githooks/pre-commit`. The `commit-msg` hook runs Cocogitto.

For pull requests, GitHub Actions runs two jobs. The `lint` job checks source files and PR commit messages on Ubuntu 26.04. The `test` job runs the plugin tests with Rex on macOS 15.

## Tests

Tests run on Rex's Lua through `rex do`. Rex requires macOS 15 or later. Install it with `brew install --cask rex-app`.

```sh
./lua/rex_pack/test/run.sh
```

## Comments and decisions

Do not write comments in code. Record why a decision was made, and why the alternatives were not, as an ADR in `lua/<name>/docs/adr/NNNN-title.md`.

## Version tags

The repository uses one semantic version tag for all plugins. Tagpr opens or
updates a pull request that updates `VERSION` when a push to `main` includes
any file outside the exclusions in [the tagpr workflow](.github/workflows/tagpr.yml).
The exclusions cover documentation, agent files, tests, and development tooling.
After the release pull request merges, tagpr pushes the `vX.Y.Z` tag and
publishes a GitHub Release with generated release notes. Edit the published
notes on the release page.

Apply the `skip-release-notes` label to development-only pull requests to omit
them from the generated release notes.

For the workflow to open its pull request, enable **Allow GitHub Actions to
create and approve pull requests** under **Settings → Actions → General**.

## Commits

Write commit messages, log messages, and test names in English. Use [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) for commit messages, for example `fix(pane_picker): preserve watcher errors`.
