#!/usr/bin/env bash
set -euo pipefail

repo=$(cd "$(dirname "$0")/../../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

src="$work/src"
mkdir -p "$src/lua/hello"
cat >"$src/lua/hello/init.lua" <<EOF
return { setup = function(opts)
  local f = io.open("$work/setup.out", "w"); f:write(opts.word or "nil"); f:close()
end }
EOF
mkdir -p "$src/lua/other"
echo 'return {}' >"$src/lua/other/init.lua"
git -C "$src" init -q
git -C "$src" config uploadpack.allowFilter true
git -C "$src" -c user.name=t -c user.email=t@t commit -q --allow-empty -m first
first=$(git -C "$src" rev-parse HEAD)
git -C "$src" add -A
git -C "$src" -c user.name=t -c user.email=t@t commit -q -m second

git -C "$src" tag v1 "$first"
git -C "$src" tag -a v2 -m v2
sed "s|@REPO@|$repo|g; s|@WORK@|$work|g; s|@FIRST@|$first|g; s|@SECOND@|$(git -C "$src" rev-parse HEAD)|g" "$repo/lua/rex_plugins/test/loader_test.lua" >"$work/test.lua"
rex do "$work/test.lua"
