local actions = {}
local binds = {}
local selected = {}
local clock = 0
local current
local history
local windows
local describe_error

rawset(rex, "action", function(spec)
  actions[spec.name] = spec
end)
rawset(rex, "bind", function(key, action)
  binds[key] = action
end)
rawset(rex, "client", {
  queue = function(method, params)
    assert(method == "session.select", "unexpected client call " .. method)
    selected[#selected + 1] = params.window_id
    current = params.window_id
  end,
})
rawset(rex, "call", function(method, params)
  if method == "session.describe_block" then
    if describe_error then
      return nil, describe_error
    end
    return { block = { window_id = current } }
  elseif method == "focus_history.reverse" then
    local i = (params.cursor or 0) + 1
    while history[i] == params.not_window_id do
      i = i + 1
    end
    if not history[i] then
      return { reversed = false }
    end
    return { reversed = true, window_id = history[i], cursor = i }
  elseif method == "session.view" then
    local list = {}
    for _, id in ipairs(windows) do
      list[#list + 1] = { window_id = id }
    end
    return { windows = list }
  end
  error("unexpected call " .. method)
end)
rawset(os, "clock", function()
  return clock
end)

local plugin = dofile(rex.args.dir .. "/init.lua")
plugin.setup({ next_key = "ctrl+tab", prev_key = "ctrl+shift+tab" })

local function check(name, actual, expected)
  if actual ~= expected then
    error(string.format("FAIL: %s\nExpected: %s\nActual: %s", name, tostring(expected), tostring(actual)), 0)
  end
end

local function reset(start)
  current = start
  history = { "w2", "w1", "w3", "w2" }
  windows = { "w1", "w2", "w3", "w4" }
  selected = {}
  clock = clock + 10
end

local function press(name, sid)
  actions[name].run({ session_id = sid or "s", block_id = "b" })
  return selected[#selected]
end

local function hold(test, name, ...)
  local got = {}
  for _ = 1, select("#", ...) do
    got[#got + 1] = press(name)
    clock = clock + 0.1
  end
  check(test, table.concat(got, ","), table.concat({ ... }, ","))
end

check("Bind next_key to last_tab", binds["ctrl+tab"], "last_tab")
check("Bind prev_key to last_tab_reverse", binds["ctrl+shift+tab"], "last_tab_reverse")

reset("w1")
check("Go to the last used tab", press("last_tab"), "w2")

reset("w1")
hold("Cycle by recent use, then unused tabs, and wrap", "last_tab", "w2", "w3", "w4", "w1", "w2")

reset("w1")
press("last_tab")
clock = clock + 1
check("Start over after the repeat interval", press("last_tab"), "w1")

reset("w1")
hold("Cycle through the same order backward", "last_tab_reverse", "w4", "w3", "w2", "w1")

reset("w1")
press("last_tab")
clock = clock + 0.1
check("Go back the same order in reverse", press("last_tab_reverse"), "w1")

reset("w1")
press("last_tab")
clock = clock + 0.1
current = "x1"
history = { "x2", "x1", "x3" }
windows = { "x1", "x2", "x3" }
check("Start over in another session within the repeat interval", press("last_tab_reverse", "t"), "x3")

reset("w1")
windows = { "w1" }
history = {}
press("last_tab")
check("Do nothing with only one tab", #selected, 0)

reset("w1")
describe_error = "no such block"
local result, err = actions.last_tab.run({ session_id = "s", block_id = "b" })
check("Return the error when the block is unknown", tostring(result) .. ":" .. tostring(err), "nil:no such block")
describe_error = nil

plugin.setup({ repeat_sec = 2 })
reset("w1")
press("last_tab")
clock = clock + 1
check("Keep cycling within a longer repeat_sec", press("last_tab"), "w3")
