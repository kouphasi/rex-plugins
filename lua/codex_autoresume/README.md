# Codex Autoresume (Beta)

Restore interactive Codex CLI conversations when the Rex server restarts.
Each saved conversation opens in its original pane and working directory,
ready for input. Codex uses its current model and approval settings.

## Setup

Use Rex 1.0.1 or later with its built-in Codex resume rule, Codex CLI with
hooks enabled, and `jq` on the hook's `PATH`. The hook runs with macOS system tools.

Add the following to Rex's `init.lua` after adding this repository to
`package.path` as shown in the [repository README](../../README.md). With
`rex_pack`, use `main = "codex_autoresume"` to call setup.

```lua
require("codex_autoresume").setup()
```

For Codex versions that automatically start a shared app server, set
`daemon_auto_start = false` under `[features]` in the active Codex
`config.toml`. An already-running shared server for that Codex home must
also be stopped for the hooks to run under the pane's Codex process.
This setting also applies when Rex starts `codex resume`.

```toml
[features]
daemon_auto_start = false
```

Merge the following entries into `~/.codex/hooks.json`. Replace
`/path/to/rex-plugins` with the absolute path to your checkout and keep any
existing hooks. Use the corresponding `hooks.json` if you set `CODEX_HOME`.

```json
{
  "hooks": {
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "/bin/sh '/path/to/rex-plugins/lua/codex_autoresume/report.sh'"
          }
        ]
      }
    ],
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "/bin/sh '/path/to/rex-plugins/lua/codex_autoresume/report.sh'"
          }
        ]
      }
    ],
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "/bin/sh '/path/to/rex-plugins/lua/codex_autoresume/report.sh'"
          }
        ]
      }
    ]
  }
}
```

Launch `codex` in a Rex pane and approve these hooks when Codex asks.
For a conversation to be restorable, Codex must have saved its transcript
and run a hook. Start a new Codex process after installing the hooks.

Each Codex process keeps one restore target. An explicit
`codex resume <id>` targets that ID. A plain `codex` launch uses the first
conversation ID its hooks report. Switching conversations inside the TUI
leaves the restore target in place. Codex CLI 0.175.0 defers its initial
hook until the first submitted prompt, so a switch before that prompt may
determine the initial target of a plain launch.

To inspect a pane's saved command, run
`rex block call -s SESSION -b BLOCK program_resume_records` with that pane's
session and block IDs. A restorable record has both `chosen` and `trusted`
set to `true`.

The hook needs a foreground Codex process attached to the pane's terminal.
Sessions running through a detached app server are outside this integration's
scope.

## How it works

```mermaid
sequenceDiagram
    participant Codex as Codex CLI
    participant Hook as Codex hook
    participant Rex as Rex server
    participant Shell as Restored shell

    Rex->>Rex: Detect codex or codex resume with an ID
    opt Codex saves a conversation
        Codex->>Hook: Provide the conversation ID and transcript path
        Hook->>Rex: Report the conversation to resume
    end
    Note over Rex,Shell: Rex server restarts
    alt Reported or explicit conversation ID
        Rex->>Shell: Resume the conversation
    else Bare codex with no saved conversation
        Rex->>Shell: Open a fresh prompt in the same directory
    end
    Shell->>Codex: Start Codex
```
