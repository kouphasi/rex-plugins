# 3. Version plugins with per-plugin tags

## Status

Accepted

## Context

Plugins in this monorepo change independently. Users need a readable version that tells them whether an update is compatible.

## Decision

- Each plugin is tagged `<plugin>/vX.Y.Z`, such as `pane_list/v0.1.0`.
- `rev` accepts a tag or a commit SHA.
- A spec with `subdir` gets its own clone, named after the plugin, so each plugin can sit at its own tag.
- After a checkout, the loader writes the rev and the resulting HEAD to `.git/rex_plugins_rev`, and skips the checkout while both still match.
- When specs sharing one clone ask for different revs, the first one wins and the rest are ignored with a warning.

## Alternatives

- Pin by commit SHA only. Works, but says nothing about compatibility.
- One version for the whole repository. Forces a release of every plugin for a change in one.

## Consequences

- Comparing a tag with `.git/HEAD` never matches, which would check out on every start. The marker file avoids that without running git.
- One clone can hold only one version. Following every rev would check out back and forth on each start.
