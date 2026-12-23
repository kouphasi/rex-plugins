local actions = {}
local picker
rex.action = function(spec)
  actions[spec.name] = spec
end
rex.call = function(_, _)
  return { sessions = {} }
end
rex.session = {
  new_layer = function(spec)
    picker = spec.layout.block.options
    return { block_ids = { "picker" } }
  end,
}

local function encode(value)
  return (value:gsub("\\", "\\\\"):gsub("\n", "\\n"):gsub("\t", "\\t"))
end

local cases = {
  default = {},
  no_gg = { keys = { gg = false } },
  rebound_twice = { keys = { dd = "down" } },
  twice_toggle = { keys = { space = false, tt = "toggle" } },
  rebound_refresh = { keys = { r = false, rr = "refresh" } },
  single_g = { keys = { gg = false, g = "first" } },
  user_g = { keys = { g = "down" } },
  user_rr = { keys = { rr = "refresh" } },
  no_fold_all = { keys = { R = false, M = false, d = false, r = false } },
  no_drawer = {
    keys = { j = false, k = false, gg = false, G = false, space = false, R = false, M = false, d = false, r = false },
  },
  only_refresh = {
    keys = { j = false, k = false, gg = false, G = false, space = false, R = false, M = false, d = false },
  },
  no_main = { keys = { enter = false, l = false, h = false, ["/"] = false, q = false } },
  no_help = { keys = { ["?"] = false } },
  rebound_help = { keys = { ["?"] = false, H = "help" } },
}

do
  local plugin = dofile(rex.args.dir .. "/init.lua")
  plugin.setup({ keys = { g = "down", gg = "first" } })
  local ok, err = pcall(actions.pane_picker.run, { block_id = "block", session_id = "session", client_id = "client" })
  local out = assert(io.open(rex.args.out .. "/conflict.error", "w"))
  out:write(ok and "" or tostring(err))
  out:close()
end

for name, opts in pairs(cases) do
  picker = nil
  local plugin = dofile(rex.args.dir .. "/init.lua")
  plugin.setup(opts)
  actions.pane_picker.run({ block_id = "block", session_id = "session", client_id = "client" })
  assert(picker, "pane_picker did not open a layer for case " .. name)
  local out = assert(io.open(rex.args.out .. "/" .. name, "w"))
  for _, arg in ipairs(picker.command) do
    out:write("arg\t-\t", encode(arg), "\n")
  end
  for key, value in pairs(picker.env) do
    out:write("env\t", key, "\t", encode(value), "\n")
  end
  out:close()
end
