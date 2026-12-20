local actions = {}
local binds = {}
local selected = {}
local selected_sessions = {}
local clock = 0
local current
local history
local windows
local generation = 0
local calls = 0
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
    selected_sessions[#selected_sessions + 1] = params.session_id
    table.insert(history, 1, current)
    generation = generation + 1
    current = params.window_id
  end,
})
rawset(rex, "call", function(method, params)
  if method == "session.describe_block" then
    if describe_error then
      return nil, describe_error
    end
    if not params.block_id then
      return nil, "block_id is required"
    end
    return { block = { window_id = current } }
  elseif method == "focus_history.reverse" then
    calls = calls + 1
    local i = 1
    if params.cursor then
      if math.floor(params.cursor / 10000) ~= generation then
        return { reversed = false }
      end
      i = params.cursor % 10000 + 1
    end
    while history[i] == params.not_window_id do
      i = i + 1
    end
    if not history[i] then
      return { reversed = false }
    end
    return { reversed = true, window_id = history[i], cursor = generation * 10000 + i }
  elseif method == "session.view" then
    local list = {}
    for _, id in ipairs(windows) do
      list[#list + 1] = { window_id = id }
    end
    return { windows = list, active_window_id = current }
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
    error(string.format("FAIL: %s\nExpected:\n%s\nActual:\n%s", name, tostring(expected), tostring(actual)), 0)
  end
end

local function reset(start)
  current = start
  history = { "w2", "w1", "w3", "w2" }
  windows = { "w1", "w2", "w3", "w4" }
  selected = {}
  selected_sessions = {}
  calls = 0
  clock = clock + 10
end

local function press(name, ctx)
  ctx = ctx or {}
  local block_id = ctx.block_id
  if block_id == nil then
    block_id = "b"
  end
  actions[name].run({ session_id = ctx.session_id or "s", block_id = block_id or nil })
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

check("Bind next_key to latest_tab", binds["ctrl+tab"], "latest_tab")
check("Bind prev_key to latest_tab_reverse", binds["ctrl+shift+tab"], "latest_tab_reverse")

binds = {}
plugin.setup({})
check("Bind nothing without next_key and prev_key", next(binds), nil)

reset("w1")
check("Go to the last used tab", press("latest_tab"), "w2")
check("Select the tab in the current session", selected_sessions[1], "s")

reset("w1")
hold("Cycle by recent use, then unused tabs, and wrap", "latest_tab", "w2", "w3", "w4", "w1", "w2")

reset("w1")
history = { "w2", "w4", "w3" }
hold("Keep the recent-use order when a tab switch makes the cursor stale", "latest_tab", "w2", "w4", "w3", "w1")

reset("w1")
press("latest_tab")
clock = clock + 1
check("Start over after the repeat interval", press("latest_tab"), "w1")

reset("w1")
hold("Cycle through the same order backward and wrap", "latest_tab_reverse", "w4", "w3", "w2", "w1", "w4")

reset("w1")
press("latest_tab")
clock = clock + 0.1
check("Go back the same order in reverse", press("latest_tab_reverse"), "w1")

reset("w1")
press("latest_tab")
clock = clock + 0.1
current = "x1"
history = { "x2", "x1", "x3" }
windows = { "x1", "x2", "x3" }
check(
  "Start over in another session within the repeat interval",
  press("latest_tab_reverse", { session_id = "t" }),
  "x3"
)
check("Select the tab in the other session", selected_sessions[#selected_sessions], "t")

reset("w1")
press("latest_tab")
clock = clock + 0.1
table.insert(history, 1, current)
current = "w3"
check("Start over when the tab was switched by hand within the repeat interval", press("latest_tab"), "w2")

reset("w1")
history = { "w2" }
for _ = 1, 250 do
  history[#history + 1] = "w1"
  history[#history + 1] = "w2"
end
history[#history + 1] = "w4"
hold("Add the rest in tab order when the history budget runs out", "latest_tab", "w2", "w3", "w4")

reset("w1")
history = {}
for _ = 1, 250 do
  history[#history + 1] = "w2"
  history[#history + 1] = "w3"
end
press("latest_tab_reverse")
check("Share one history budget across a reverse press", calls <= 200, true)

reset("w1")
history = { "w9", "w2" }
check("Skip tabs that are no longer open", press("latest_tab"), "w2")

reset("w1")
press("latest_tab")
clock = clock + 0.1
windows = { "w1", "w2", "w4" }
check("Skip a tab closed during the cycle", press("latest_tab"), "w4")

reset("w1")
hold("Build the order up to the last tab", "latest_tab", "w2", "w3", "w4")
windows = { "w2", "w3", "w4" }
check("Drop a tab in the order once it is closed", press("latest_tab"), "w2")

reset("w1")
press("latest_tab")
clock = clock + 0.1
calls = 0
check("Go back to a known tab in reverse", press("latest_tab_reverse"), "w1")
check("Read no history to go back to a known tab", calls, 0)

reset("w1")
windows = { "w1" }
history = {}
press("latest_tab")
check("Do nothing with only one tab", #selected, 0)

reset("w1")
check("Use the active tab when no block is given", press("latest_tab", { block_id = false }), "w2")

reset("w1")
describe_error = "no such block"
local result, err = actions.latest_tab.run({ session_id = "s", block_id = "b" })
check("Return the error when the block is unknown", tostring(result) .. ":" .. tostring(err), "nil:no such block")
describe_error = nil

plugin.setup({ repeat_sec = 2 })
reset("w1")
press("latest_tab")
clock = clock + 1
check("Keep cycling within a longer repeat_sec", press("latest_tab"), "w3")
