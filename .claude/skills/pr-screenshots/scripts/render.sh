#!/usr/bin/env bash
set -euo pipefail

src=$1
dst=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
chrome=${CHROME:-"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"}

color() {
  local n=$1 levels=(0 95 135 175 215 255) base=(
    000000 cd3131 0dbc79 e5e510 2472c8 bc3fbc 11a8cd e5e5e5
    666666 f14c4c 23d18b f5f543 3b8eea d670d6 29b8db ffffff
  )
  if ((n < 16)); then
    printf '#%s' "${base[n]}"
  elif ((n < 232)); then
    n=$((n - 16))
    printf '#%02x%02x%02x' "${levels[n / 36]}" "${levels[n / 6 % 6]}" "${levels[n % 6]}"
  else
    local v=$((8 + (n - 232) * 10))
    printf '#%02x%02x%02x' "$v" "$v" "$v"
  fi
}

palette=
for i in $(seq 0 255); do
  palette+="--vt-palette-$i:$(color "$i");"
done

text=$(sed -E 's/<[^>]*>//g; s/&#[0-9]+;/x/g; s/&[a-z]+;/x/g; s/[[:space:]]+$//' "$src")
rows=$(printf '%s\n' "$text" | awk 'NF { last = NR } END { print last }')
cols=$(printf '%s\n' "$text" | LC_ALL=en_US.UTF-8 awk '{ if (length($0) > m) m = length($0) } END { print m }')
width=$((cols * 845 / 100 + 40))
height=$((rows * 189 / 10 + 32))

page_dir=$(mktemp -d "${TMPDIR:-/tmp/}pr-screenshot.XXXXXX")
page=$page_dir/page.html
trap 'rm -rf "$page_dir"' EXIT
{
  printf '<!DOCTYPE html><html><head><meta charset="utf-8"><style>'
  printf ':root{%s}' "$palette"
  printf 'html,body{margin:0;background:#1e1e1e;color:#d4d4d4}'
  printf 'body>div{padding:16px;font-size:14px;line-height:1.35;font-family:Menlo,monospace!important;display:inline-block}'
  printf '</style></head><body>'
  cat "$src"
  printf '</body></html>'
} >"$page"

"$chrome" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=2 \
  --window-size="$width,$height" --screenshot="$dst" "file://$page" 2>/dev/null
printf '%s\n' "$dst"
