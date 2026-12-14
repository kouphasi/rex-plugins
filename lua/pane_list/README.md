# pane_list

Lists panes across all sessions and tabs in fzf, and jumps to the one you pick. The Activity sidebar only shows tabs, so this also finds panes inside split tabs.

Requires `fzf` and `jq`.

> [!IMPORTANT]
> Enable **Remote Control** in Rex under **Settings → General → Client Info** so the picker can switch the app to the selected session and tab.

## Usage

```lua
require("rex_pack").setup({
  { "rin2yh/rex-plugins", main = "pane_list", opts = { open_key = "cmd+p" } },
})
```

`opts` takes these keys:

- `open_key`: the key that opens the list. Without it no key is bound; you can bind the `pane_list` action yourself.
- `bounds`: where the list appears, as fractions of the screen: `{ x, y, width, height }`. Defaults to `{ 0.25, 0.15, 0.5, 0.6 }`.
- `keys`: key bindings inside the list. They are merged over the defaults; pass `false` to remove a default key.

Default `keys`:

| Key | Action |
| --- | --- |
| `j` / `k` | Move down / up |
| `space` | Fold or unfold a session or tab |
| `enter` | Jump to the selected pane |
| `/` | Show the filter input |
| `q` | Close |
