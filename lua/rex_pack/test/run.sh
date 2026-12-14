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
git -C "$src" config user.name t
git -C "$src" config user.email t@t
git -C "$src" commit -q --allow-empty -m first
first=$(git -C "$src" rev-parse HEAD)
git -C "$src" add -A
git -C "$src" commit -q -m second

git -C "$src" tag v1 "$first"
git -C "$src" tag -a v2 -m v2
sed "s|@REPO@|$repo|g; s|@WORK@|$work|g; s|@FIRST@|$first|g; s|@SECOND@|$(git -C "$src" rev-parse HEAD)|g" "$repo/lua/rex_pack/test/loader_test.lua" >"$work/test.lua"
if rex do "$work/test.lua" 2>"$work/rex.stderr"; then
  awk '
    /^warn: rex_pack: none: clone failed:/ { expected = 1; next }
    /^warn: rex_pack: hello: load failed:/ { expected = 1; next }
    /^warn: rex_pack: conflict: ignoring rev v2: the clone is already at v1$/ { expected = 0; next }
    /^warn: / { expected = 0 }
    !expected { print }
  ' "$work/rex.stderr" >&2
else
  status=$?
  cat "$work/rex.stderr" >&2
  exit "$status"
fi
