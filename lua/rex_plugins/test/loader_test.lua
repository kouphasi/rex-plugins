-- lua/rex_plugins/test/run.sh が @...@ を埋めてから rex do で走らせる
package.path = "@REPO@/lua/?/init.lua;" .. package.path
local plugins = require("rex_plugins")
plugins.root = "@WORK@/plugins"

local failures = 0
local function check(name, cond)
  if cond then
    print("ok   " .. name)
  else
    failures = failures + 1
    print("FAIL " .. name)
  end
end

local function read(path)
  local f = io.open(path)
  if not f then
    return nil
  end
  local s = f:read("*a")
  f:close()
  return s
end

local src = "file://@WORK@/src"

local loaded = plugins.setup({ { src, name = "hello", main = "hello", opts = { word = "hi" } } })
check("clones and loads", loaded.hello == "@WORK@/plugins/hello")
check("calls setup with opts", read("@WORK@/setup.out") == "hi")

plugins.ensure({ src, name = "hello", rev = "@FIRST@" })
check("checks out rev", read("@WORK@/plugins/hello/.git/HEAD"):match("^@FIRST@") ~= nil)

local dir = plugins.ensure({ src, name = "hello", dir = "@WORK@/src" })
check("prefers existing dir", dir == "@WORK@/src")

local fallback = plugins.ensure({ src, name = "hello", dir = "@WORK@/none" })
check("falls back to clone when dir is missing", fallback == "@WORK@/plugins/hello")

check("returns nil without raising when clone fails", plugins.ensure({ "file://@WORK@/none", name = "none" }) == nil)

local bad = plugins.setup({ { src, name = "hello", main = "no_such_module" } })
check("keeps going when main fails to load", bad.hello ~= nil)

local multi = plugins.setup({
  { src, name = "hello", main = "hello", opts = { word = "one" } },
  { src, name = "hello", main = "hello", opts = { word = "two" } },
})
check("shares one clone across modules of the same repo", multi.hello == "@WORK@/plugins/hello")

if failures > 0 then
  error(failures .. " test(s) failed")
end
