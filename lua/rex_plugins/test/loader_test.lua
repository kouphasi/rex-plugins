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

local function exists(path)
  local f = io.open(path)
  if f then
    f:close()
  end
  return f ~= nil
end

local sp = plugins.setup({ { src, name = "sparse", subdir = "lua/hello", main = "hello", opts = { word = "sparse" } } })
check("subdir loads the plugin", sp.sparse ~= nil and read("@WORK@/setup.out") == "sparse")
check("subdir checks out only that directory", not exists("@WORK@/plugins/sparse/lua/other/init.lua"))

plugins.ensure({ src, name = "sparse", subdir = "lua/other" })
check("another subdir adds its directory", exists("@WORK@/plugins/sparse/lua/other/init.lua"))
check("another subdir keeps the first one", exists("@WORK@/plugins/sparse/lua/hello/init.lua"))

plugins.ensure({ src, name = "sparse2", subdir = "lua/hello", rev = "@SECOND@" })
check("subdir with rev checks out rev", read("@WORK@/plugins/sparse2/.git/HEAD"):match("^@SECOND@") ~= nil)
check("subdir with rev has the plugin files", exists("@WORK@/plugins/sparse2/lua/hello/init.lua"))

plugins.ensure({ src, name = "sparse3", subdir = "lua/hello" })
plugins.ensure({ src, name = "sparse3" })
check("spec without subdir checks out the whole repo", exists("@WORK@/plugins/sparse3/lua/other/init.lua"))

plugins.ensure({ src, name = "tagged", rev = "v1" })
check("rev accepts a tag", read("@WORK@/plugins/tagged/.git/HEAD"):match("^@FIRST@") ~= nil)
plugins.ensure({ src, name = "tagged", rev = "v2" })
check("rev accepts an annotated tag", read("@WORK@/plugins/tagged/.git/HEAD"):match("^@SECOND@") ~= nil)
check("remembers the applied rev", read("@WORK@/plugins/tagged/.git/rex_plugins_rev"):match("^v2\n@SECOND@") ~= nil)

check(
  "subdir names the clone after the plugin",
  plugins.ensure({ src, subdir = "lua/other" }) == "@WORK@/plugins/other"
)

local conflict = plugins.setup({
  { src, name = "conflict", rev = "v1" },
  { src, name = "conflict", rev = "v2" },
})
check(
  "the first rev wins for a shared clone",
  conflict.conflict ~= nil and read("@WORK@/plugins/conflict/.git/HEAD"):match("^@FIRST@") ~= nil
)

if failures > 0 then
  error(failures .. " test(s) failed")
end
