# Fold or unfold everything with `M` and `R`

## Status

Accepted

## Context

`space` folds one session or tab at a time. With many sessions, folding all of them to see an outline, or unfolding all of them again, takes one press per row.

## Decision

`M` folds every session and tab in the last list, and `R` unfolds them all. The keys follow Vim's `zM` and `zR` without the `z` prefix: fzf binds single keys only, and a prefix would need its own pending state for two actions. Folding every tab as well as every session means that `space` on a session then shows its tabs folded, one level at a time.

`M` hides the row under the cursor unless it is a session row. fzf `--track` then loses the row and keeps the old index, which lands on an unrelated session. Before the reload, `M` moves the cursor to the session row of the current row. It finds that row in the list as fzf shows it, through `fzf --filter` with the current query, the same way as the session jumps ([Jump between sessions with `l` and `h`](20261216T134559Z-jump-between-sessions.md)). `pos` has to come before `reload-sync`: with `--track` and `--id-nth`, a `pos` after the reload does not take effect. When the filter hides the session row, the cursor is not moved.

`R` hides nothing, so `--track` keeps the cursor on its row.

## Consequences

- The footer lists `R` and `M` on the moves line, as `Open/Close all: R/M`. [Keep the main keys in the footer and the rest in a help drawer on `?`](20261218T134042Z-keep-main-keys-in-the-footer.md) moves them into a help drawer.
