# 2. Check out a single plugin with sparse checkout

## Status

Accepted

## Context

This repository holds several plugins. Someone who wants one of them should not get the files of the others.

## Decision

A spec with `subdir` clones with `--filter=blob:none --no-checkout` and checks out only that directory with a non-cone sparse checkout. A spec without `subdir` on the same clone disables sparse checkout, because it expects the whole repository.

## Alternatives

- Download a tarball and extract one directory. Rejected: not git, and harder to update and pin.
- Mirror each plugin to its own repository from CI, as mini.nvim does. Rejected: more repositories and a sync job to maintain.

## Consequences

- A plain clone would fetch the contents of every plugin on checkout, so the clone skips checkout until the sparse pattern is set.
- git writes the sparse checkout setting to `.git/config.worktree`, not `.git/config`, so the loader reads both.
