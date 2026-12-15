---
name: pr-screenshots
description: Take before and after screenshots of a plugin's terminal UI in Rex and attach them to the PR body. Use when a PR changes what a plugin shows or fills the Screenshots section of the PR template. Also use when the user asks for screenshots, スクショ, or 画像 on a PR.
---

# PR screenshots

This repository is public.
A screenshot must not show the user's own sessions, tabs, paths, or pane titles.
Build a demo session and show only that.

Set these first, from the repository root:

```sh
S=<session scratchpad>/pr-screenshots
SKILL=$PWD/.claude/skills/pr-screenshots
mkdir -p "$S"
```

Shell variables do not survive between tool calls.
Save the IDs below to files in `$S` and read them back.

## 1. Build a demo session

```sh
"$SKILL/scripts/demo-session.sh" >"$S/sid"
```

It creates a session named `demo` with three tabs whose names start with `demo`.
Each pane shows a neutral title and `~` as its directory.
pane_picker shows the cwd of a pane, so the script starts every pane in `$HOME`.
Add panes, folds, or states that the change needs to show.

## 2. Prepare the before and after code

Check out the PR for the after code.
Take the before code from the PR's base branch.

```sh
gh pr checkout <number>
base=$(gh pr view <number> --json baseRefName -q .baseRefName)
git fetch origin "$base"
mkdir -p "$S/before" && git archive "origin/$base" lua/<plugin> | tar -x -C "$S/before"
```

## 3. Run both versions in background tabs

Run the plugin's script directly so each tab uses its own copy of the code.
Copy only the environment and fzf bindings needed to reach the state.
Take them from `picker_command()` in each version's `init.lua`.
Filter to the demo session with `--exact --query=demo`.
Stretch any delay that makes the state short-lived.

For pane_picker, `scripts/run-pane-picker.sh` does this.
Its arguments are the plugin directory and the `r` binding.
When the change touches other bindings or the environment, copy the script to `$S` and edit the copy.

Take the binding from each `init.lua`, such as `REFRESH_ACTION`.
Keep it in single quotes so `$REX_PANE_PICKER_DIR` is expanded by fzf, not by your shell.

```sh
action() { sed -n "s/^local REFRESH_ACTION = '\(.*\)'\$/\1/p" "$1/init.lua"; }
rex window new before --focus=false --json -- "$SKILL/scripts/run-pane-picker.sh" "$S/before/lua/pane_picker" "$(action "$S/before/lua/pane_picker")" | jq -r '.block_ids[0]' >"$S/before.id"
rex window new after --focus=false --json -- "$SKILL/scripts/run-pane-picker.sh" "$PWD/lua/pane_picker" "$(action "$PWD/lua/pane_picker")" | jq -r '.block_ids[0]' >"$S/after.id"
```

The tabs open in the current session without taking focus.

## 4. Drive both into the same state and capture

Send the keys, then wait until the plain text shows the state before taking the HTML.

```sh
for f in before after; do rex send-key -b "$(cat "$S/$f.id")" r; done
until rex capture -b "$(cat "$S/after.id")" --trim | grep -q 'Refreshing...'; do sleep 0.2; done
for f in before after; do rex capture -b "$(cat "$S/$f.id")" --format=html >"$S/$f.html"; done
```

## 5. Render to PNG

```sh
mkdir -p "$S/pr"
"$SKILL/scripts/render.sh" "$S/before.html" "$S/pr/before.png"
"$SKILL/scripts/render.sh" "$S/after.html" "$S/pr/after.png"
```

Open both PNGs with Read.
Check that they show the intended state and nothing private.

## 6. Attach to the PR body

Write the whole body in `$S/pr/body.md` following `.github/pull_request_template.md`.
Reference the images by relative path.
`gh` uploads them and rewrites the references to `user-attachments` URLs.
Write the alt text in Japanese and describe what the image shows.

```markdown
## Screenshots

### Before

![変更前。r を押してもフッターは操作キー案内のまま変わらない](./before.png)

### After

![変更後。r を押すとフッターが Refreshing... に変わる](./after.png)
```

```sh
cd "$S/pr" && gh pr edit <number> --body-file body.md --attach ./before.png --attach ./after.png
```

## 7. Clean up

```sh
for f in before after; do rex send-key -b "$(cat "$S/$f.id")" q; done
rex session kill "$(cat "$S/sid")"
pgrep -fl 'pane_picker.sh|refresh.sh|sleep 3600'
```

A picker process can outlive its tab, and `send-key` then fails with `not found`.
Kill any PID that `pgrep` still lists.
Switch back to the branch you were on before `gh pr checkout`.
