# pane_picker

Pick a pane from any session or tab in fzf and jump to it. You can select individual panes in split tabs.

Requires `fzf`. Refresh (`r`) needs fzf 0.73.0 or later, because older versions drop the list updates it requests in the background. With an older fzf, the picker loads the list when it opens, turns refresh off, hides its key hint, and shows a warning in the footer. The other keys still work.

> [!IMPORTANT]
> Enable **Remote Control** in Rex under **Settings → General → Client Info** to jump to the selected pane. See [How it works](#how-it-works).

## Usage

```lua
require("rex_pack").setup({
  { "rin2yh/rex-plugins", main = "pane_picker", opts = { open_key = "cmd+p" } },
})
```

`opts` takes these keys:

- `open_key`: the key that opens the picker. You can also bind the `pane_picker` action yourself.
- `bounds`: where the picker appears, as fractions of the screen: `{ x, y, width, height }`. Defaults to `{ 0.25, 0.15, 0.5, 0.6 }`.
- `keys`: key bindings inside the picker. They are merged over the defaults; pass `false` to remove a default key.

Default `keys`:

| Key | Action |
| --- | --- |
| `j` / `k` | Move down / up |
| `space` | Fold or unfold a session or tab |
| `enter` | Jump to the selected pane |
| `/` | Show the filter input |
| `r` | Refresh the pane list |
| `q` | Close |

The picker loads the pane list when opened. Press `r` to pick up changes while it is open.

## How it works

```mermaid
sequenceDiagram
    actor User
    participant Client as Rex client
    participant CLI as Rex CLI

    User->>Client: Open the picker
    Client->>CLI: Request the pane list
    CLI->>CLI: Read panes across sessions and tabs from the Rex server
    CLI-->>Client: Return the pane list
    Client-->>User: Show the pane list
    User->>Client: Select a pane
    Client->>CLI: Pass the selection
    CLI->>CLI: Focus the pane on the Rex server
    CLI->>Client: Switch to its session and tab (Remote Control)
```

The pane list and selection UI run in `fzf` inside an overlay in the Rex client.
