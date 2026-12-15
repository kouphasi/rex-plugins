local real_rex = rex
local actions, options = {}, { env = {}, command = {} }
rex = {
  action = function(action)
    actions[action.name] = action
  end,
  bind = function(...) end,
  call = function(...)
    return { sessions = {} }
  end,
  session = {
    view = function(...) end,
    new_layer = function(opts)
      options.env = opts.layout.block.options.env
      options.command = opts.layout.block.options.command
      return { block_ids = { "picker" } }
    end,
  },
}

local ok, err = pcall(function()
  local picker = dofile("@DIR@/init.lua")
  picker.setup({ keys = { enter = "refresh", esc = "refresh" } })
  actions.pane_picker.run({ client_id = "client", session_id = "session", block_id = "block" })
end)
rex = real_rex
assert(ok, err)

local function quote(s)
  return "'" .. (s:gsub("'", "'\\''")) .. "'"
end

local lines = {}
for name, value in pairs(options.env) do
  table.insert(lines, "export " .. name .. "=" .. quote(value))
end
table.sort(lines)
local args = {}
for _, arg in ipairs(options.command) do
  table.insert(args, quote(arg))
end
table.insert(lines, table.concat(args, " "))

local f = assert(io.open("@OUT@", "w"))
f:write(table.concat(lines, "\n"), "\n")
f:close()
