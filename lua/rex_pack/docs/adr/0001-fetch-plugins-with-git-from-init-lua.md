# 1. Fetch plugins with git from init.lua

## Status

Accepted

## Context

Plugins live in their own repository and must be installed on several machines, with a pinned version, and loaded from a local clone while they are being developed.

## Decision

`init.lua` clones the loader with `rex.exec` when it is missing and adds it to `package.path`. The loader clones each plugin into `~/.local/share/rex/plugins` and loads it, the same way lazy.nvim does.

## Alternatives

- A Nix flake input. Pins the version, but every update needs a flake update and a switch on each branch of the dotfiles.
- A git submodule. Every clone needs `--recursive`, and updates take extra steps.
- Amber. Needs a separate tool installed through a Homebrew cask.
- A Go SDK. Rex has none. Block plugins written as executables are undocumented, and their packages are `internal`.

## Consequences

- Only git is needed.
- The first start waits for the clone, because `rex.exec` blocks. A failed clone is logged and skipped so that Rex still starts.
- Rex's Lua has no way to test for a directory except `io.open`, which succeeds on directories. `os.rename` does not return `true` on success there.
