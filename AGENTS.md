# Agent notes

- Write commit messages, log messages, and test names in English.
- This is a monorepo. Each plugin lives in `lua/<name>/` with its own README and tests (`lua/<name>/test/run.sh`).
- Write README and CONTRIBUTING in English. Keep developer docs in CONTRIBUTING.md.
- Do not write comments in code. Record why and why not as an ADR in `lua/<name>/docs/adr/`. The pre-commit hook rejects comments.
- Read only `docs/adr/` by default. Skip `archived/` unless you need the decision history.
