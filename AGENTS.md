# Agent notes

- Write commit messages, log messages, and test names in English.
- This is a monorepo. Each plugin lives in `lua/<name>/` with its own README and tests (`lua/<name>/test/run.sh`).
- Run `.githooks/pre-commit` (stylua, lua-language-server, tests) before finishing.
