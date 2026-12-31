local actions = {}
local binds = {}
local selected = {}
local selected_sessions = {}
local clock = 0
local current
local delayed
local history
local windows
local generation = 0
local calls = 0
local restore_failure
local describe_error
local fail_at
local latency = 0
local saved
local restored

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
    local target = params.window_id
    if delayed then
      target = selected[#selected - 1]
      if not target then
        return
      end
    end
    table.insert(history, 1, current)
    generation = generation + 1
    current = target
  end,
})
rawset(rex, "call", function(method, params)
  clock = clock + latency
  if method == "session.focus_block" or method == "session.zoom_block" then
    restored[#restored + 1] = method .. ":" .. params.block_id
    if params.block_id == restore_failure then
      return nil, "focus unavailable"
    end
    if method == "session.zoom_block" then
      assert(params.zoom)
    end
    return {}
  elseif method == "session.set_layer_state" then
    restored[#restored + 1] = params.layer_id .. ":" .. params.state
    return {}
  elseif method == "session.raise_layer" then
    restored[#restored + 1] = "raise:" .. params.layer_id
    return {}
  elseif method == "session.describe_block" then
    if describe_error then
      return nil, describe_error
    end
    if not params.block_id then
      return nil, "block_id is required"
    end
    return { block = { window_id = current } }
  elseif method == "focus_history.reverse" then
    calls = calls + 1
    if calls == fail_at then
      return nil, "history unavailable"
    end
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
      list[#list + 1] = saved[id] or { window_id = id, focused_block_id = id .. "-pane" }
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
  saved = {}
  restored = {}
  restore_failure = nil
  fail_at = nil
  latency = 0
  delayed = false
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
  actions[name].run({ client_id = ctx.client_id, session_id = ctx.session_id or "s", block_id = block_id or nil })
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
local ok, err = pcall(press, "latest_tab")
check("Fail the action when the block is unknown", ok, false)
check("Raise the original block error", err, "no such block")
describe_error = nil

reset("w1")
history = { "w2", "w3", "w2" }
saved.w2 = {
  window_id = "w2",
  focused_block_id = "floating",
  zoomed_block_id = "floating",
  tiled_zoomed_block_id = "tiled",
  layers = {
    { kind = "tiled" },
    { kind = "floating", layer_id = "hidden", state = "minimized" },
    { kind = "floating", layer_id = "visible" },
  },
}
press("latest_tab_reverse")
check("Read history only once when the cursor reaches the end", calls, 4)
check(
  "Restore each tab once from oldest to newest and finish on the original pane",
  table.concat(restored, ","),
  table.concat({
    "session.focus_block:w3-pane",
    "session.zoom_block:tiled",
    "session.zoom_block:floating",
    "hidden:minimized",
    "raise:hidden",
    "raise:visible",
    "session.focus_block:w1-pane",
  }, ",")
)

reset("w1")
fail_at = 2
local read_ok, history_error = pcall(press, "latest_tab_reverse")
check("Fail the reverse action on a history error", read_ok, false)
check("Raise the original history error", history_error, "history unavailable")
check("Do not select a tab after a failed read", #selected, 0)
check("Restore focus after a partial read", restored[#restored], "session.focus_block:w1-pane")
check("Start a fresh cycle after a failed read", press("latest_tab"), "w2")

reset("w1")
restore_failure = "w2-pane"
local restore_ok, restore_error = pcall(press, "latest_tab")
check("Fail the forward action when restoration fails", restore_ok, false)
check("Raise the original restore error", restore_error, "focus unavailable")
check("Finish restoring the starting pane before raising", restored[#restored], "session.focus_block:w1-pane")
check("Do not select a tab after a failed restore", #selected, 0)

reset("w1")
latency = 0.18
hold("Exclude API latency from the repeat interval", "latest_tab", "w2", "w3", "w4", "w1")

reset("w1")
press("latest_tab", { client_id = "a" })
press("latest_tab", { client_id = "b", session_id = "other" })
current = "w2"
check("Keep independent cycles for different clients", press("latest_tab", { client_id = "a" }), "w3")

reset("A")
windows = { "A", "B", "C", "D", "E" }
history = { "B", "C", "D", "E" }
delayed = true
hold("Cycle forward with a one-press selection delay", "latest_tab", "B", "C", "D", "E", "A")

reset("w1")
delayed = true
hold("Cycle backward with a one-press selection delay", "latest_tab_reverse", "w4", "w3", "w2", "w1")

reset("w1")
press("latest_tab")
table.insert(history, 1, current)
current = "w1"
check("Keep cycling after a quick manual return to the previous tab", press("latest_tab"), "w3")

reset("w1")
delayed = true
press("latest_tab")
windows = { "w1", "w3", "w4" }
history = { "w3", "w4" }
check("Restart if the pending destination closes", press("latest_tab"), "w3")

plugin.setup({ repeat_sec = 2 })
reset("w1")
press("latest_tab")
clock = clock + 1
check("Keep cycling within a longer repeat_sec", press("latest_tab"), "w3")
