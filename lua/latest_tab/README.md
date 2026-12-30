# latest_tab

Go back to the tab you used last. Press again quickly to go further back through the tabs in the order you used them.

## Usage

```lua
require("rex_pack").setup({
  { "rin2yh/rex-plugins", main = "latest_tab", opts = { next_key = "ctrl+tab", prev_key = "ctrl+shift+tab" } },
})
```

`opts`:

- `next_key`: the key that goes to the last used tab (`latest_tab` action). If you leave it out, no key is bound.
- `prev_key`: the key that goes the other way (`latest_tab_reverse` action). If you leave it out, no key is bound.
- `repeat_sec`: presses within this many seconds after the previous action finishes continue the cycle. Defaults to `0.5`.

You can also bind the `latest_tab` and `latest_tab_reverse` actions yourself.

## How it works

- The first press goes to the tab you used last in this session.
- Each press within `repeat_sec` after the previous action finishes goes to the next tab in the order you used them. Tabs you have never used come last, in tab order.
- After every tab, the cycle returns to the tab where you started and repeats the same order.
- Tabs closed during a cycle are skipped.
- `latest_tab_reverse` goes through the same order backward. As the first press, it goes to the last tab in that order: the last tab never used, in tab order, or the tab used longest ago if you have used every tab.
- After a pause longer than `repeat_sec` or a session change, the next press starts over from the current tab.
- Switching tabs manually also restarts the cycle, with one exception. If you go from A to B and quickly return to A, the next press continues from B. This keeps rapid presses in order when the app is one switch behind.
- One press reads at most 200 focus history entries, including a reverse press that reads the whole history. If they all name tabs already in the cycle, the remaining tabs are added in tab order, even if you used some of them before. This can happen when you switch between a few tabs very often.
- Each client has its own cycle. If Rex provides no client ID, the cycle is shared within the session.
