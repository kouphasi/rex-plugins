# 3. Version the repository with one tag

## Status

Accepted

## Context

Users need a readable version that tells them whether an update is compatible.

## Decision

- The repository is tagged `vX.Y.Z` for all plugins together.
- `rev` accepts a tag or a commit SHA.
- After a checkout, the loader writes the rev and the resulting HEAD to `.git/rex_plugins_rev`, and skips the checkout while both still match.
- When specs sharing one clone ask for different revs, the first one wins and the rest are ignored with a warning.

## Alternatives

- Pin by commit SHA only. Works, but says nothing about compatibility.
- A tag per plugin, such as `pane_list/v0.1.0`. Rejected: the number of tags grows with every plugin.

## Consequences

- A change in one plugin bumps the version of all of them.
- Comparing a tag with `.git/HEAD` never matches, which would check out on every start. The marker file avoids that without running git.
- One clone can hold only one version. Following every rev would check out back and forth on each start.
