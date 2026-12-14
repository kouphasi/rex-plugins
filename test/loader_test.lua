-- test/run.sh が @...@ を埋めてから rex do で走らせる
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
check("clone して読み込む", loaded.hello == "@WORK@/plugins/hello")
check("opts を渡して setup を呼ぶ", read("@WORK@/setup.out") == "hi")

plugins.ensure({ src, name = "hello", rev = "@FIRST@" })
check("rev のコミットに切り替える", read("@WORK@/plugins/hello/.git/HEAD"):match("^@FIRST@") ~= nil)

local dir = plugins.ensure({ src, name = "hello", dir = "@WORK@/src" })
check("dir があればそれを読む", dir == "@WORK@/src")

local fallback = plugins.ensure({ src, name = "hello", dir = "@WORK@/none" })
check("dir が無ければ clone 先を読む", fallback == "@WORK@/plugins/hello")

check("取れないものは nil で、エラーにしない", plugins.ensure({ "file://@WORK@/none", name = "none" }) == nil)

local bad = plugins.setup({ { src, name = "hello", main = "no_such_module" } })
check("main を読めなくても止まらない", bad.hello ~= nil)

if failures > 0 then
  error(failures .. " 件失敗")
end
