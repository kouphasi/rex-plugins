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
  esc_quit = { keys = { esc = "quit" } },
  no_moves = { keys = { j = false, k = false, gg = false, G = false, ["]"] = false, ["["] = false, space = false } },
  no_help = { keys = { ["?"] = false } },
  rebound_help = { keys = { ["?"] = false, h = "help" } },
}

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
