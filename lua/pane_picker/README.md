# pane_picker

Pick a pane from any session or tab in fzf and jump to it. Each pane in a split tab has its own row.

Requires `fzf`. Refresh (`r`) needs fzf 0.73.0 or later. On older fzf, refresh is off and the footer says why. Other keys still work.

> [!IMPORTANT]
> To jump to a pane, turn on **Remote Control** in Rex under **Settings → General → Client Info**. See [How it works](#how-it-works).

## Usage

```lua
require("rex_pack").setup({
  { "rin2yh/rex-plugins", main = "pane_picker", opts = { open_key = "cmd+p" } },
})
```

`opts`:

- `open_key`: the key that opens and closes the picker. You can also bind the `pane_picker` action yourself.
- `bounds`: the picker's position and size as fractions of the screen, `{ x, y, width, height }`. Defaults to `{ 0.25, 0.15, 0.5, 0.6 }`.
- `keys`: maps keys to actions. Merged with the defaults. Set a key to `false` to remove it. A key made of one character typed twice, like `gg`, runs its action when that character is pressed twice in a row. A key you set replaces any default key that uses the same character, so `g` replaces the default `gg`, and `jj` replaces the default `j`. `j` then no longer moves down. A character cannot be bound both alone and twice in your own `keys`.

Default `keys`:

| Key | Action | What it does |
| --- | --- | --- |
| `j` / `k` | `down` / `up` | Move down / up |
| `gg` / `G` | `first` / `last` | Move to the top / bottom |
| `l` / `h` | `next_session` / `prev_session` | Jump to the next session / back to the start of this or the previous session |
| `space` | `toggle` | Fold or unfold a session or tab |
| `R` / `M` | `open_all` / `close_all` | Unfold / fold every session and tab |
| `d` | `close` | Close the selected pane and end the program running in it. Does nothing on a session or tab row |
| `enter` | `select` | Jump to the selected pane |
| `/` | `filter` | Show the filter input |
| `r` | `refresh` | Reload the pane list |
| `q` | `quit` | Close the picker |
| `?` | `help` | Open or close a drawer at the bottom that lists the keys not in the footer |

For example, to close with `esc` and move with `ctrl-n` / `ctrl-p`:

```lua
opts = { keys = { esc = "quit", ["ctrl-n"] = "down", ["ctrl-p"] = "up" } }
```

In the filter input, type to filter. `enter` jumps and `esc` hides the input. Other keys in `keys` do nothing there, except printable keys like `j`, `g`, `G`, `q`, and `?`, which are typed.

`d` closes the pane without asking, even when a program or an AI agent is running in it, and it cannot be undone. The picker stays open, so you can close several panes in a row. To turn it off, set `keys = { d = false }`.

The list loads when the picker opens. Press `r` to reload it.

The footer shows `enter`, `l` / `h`, `/`, `q`, and `?`. Press `?` to open a drawer at the bottom of the picker that lists the other keys, and press it again to close it. If the footer is wider than the picker, it shows only `Help: ?`, and the drawer also lists the keys it hid. If no key is bound to `help`, the footer lists every key instead. The picker ignores `--border`, `--margin` and `--padding` from `FZF_DEFAULT_OPTS`, so the footer width matches the pane.

## How it works

```mermaid
sequenceDiagram
    actor User
    participant Client as Rex client
    participant Picker as fzf overlay
    participant CLI as Rex CLI

    User->>Client: Press the open key
    Client->>Picker: Open fzf in an overlay
    Picker->>CLI: rex do list.lua
    CLI->>Client: Run the pane_picker_lines action
    Client-->>CLI: Panes across sessions and tabs
    CLI-->>Picker: The pane list
    Picker-->>User: Show the pane list
    User->>Picker: Select a pane
    Picker->>CLI: rex focus, then session.select
    CLI->>Client: Switch to its session and tab (Remote Control)
    Picker->>Client: Close the overlay
```

fzf runs in an overlay in the Rex client. Folding redraws the last list without asking Rex again.
