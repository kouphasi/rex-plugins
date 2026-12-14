local LABEL = "Panes"
local picker_blocks = {}

local SCRIPT = debug.getinfo(1, "S").source:match("^@?(.*/)") .. "pane_picker.sh"

local config = {
  bounds = { 0.25, 0.15, 0.5, 0.6 },
  keys = {
    j = "down",
    k = "up",
    space = "toggle",
    enter = "select",
    ["/"] = "filter",
    q = "quit",
  },
}

local function keys_env()
  local pairs_ = {}
  for key, action in pairs(config.keys) do
    if action then
      table.insert(pairs_, key .. "=" .. action)
    end
  end
  table.sort(pairs_)
  return table.concat(pairs_, " ")
end

local ESC = string.char(27)
local function color(code, text)
  return string.format("%s[%sm%s%s[0m", ESC, code, text, ESC)
end

local function list_sessions()
  local attached, err = rex.call("session.attach_all", { event_scope = "session" })
  if not attached then
    error(err)
  end
  return attached.sessions or {}
end

local function block_method(session_id, block_id, method)
  return rex.call("block.method", {
    session_id = session_id,
    block_id = block_id,
    method = method,
    args = {},
  })
end

local function describe_block(session_id, block)
  local pane = { id = block.block_id, title = block.label }
  if block.creator_name ~= "com.superlogical.terminal" then
    return pane
  end
  local s = block_method(session_id, block.block_id, "program_status")
  local r = s and s.records and s.records[1]
  local t = block_method(session_id, block.block_id, "title")
  local title = t and t.title ~= "" and t.title
  pane.state = r and r.state
  pane.detail = r and r.msg
  local fg
  if not (title and pane.detail) then
    local p = block_method(session_id, block.block_id, "process")
    fg = p and (p.foreground or (p.ancestors and p.ancestors[1]))
    if fg and fg.cwd and not pane.detail then
      pane.detail = fg.cwd:gsub("^" .. (p.home or "~"), "~")
    end
  end
  pane.title = title or (fg and fg.name) or pane.title
  return pane
end

rex.action({
  name = "pane_picker_lines",
  title = "List Panes for the Pane Picker",
  args = { collapsed = "string?" },
  run = function(_, args)
    local collapsed = {}
    for id in ((args and args.collapsed) or ""):gmatch("%S+") do
      collapsed[id] = true
    end
    local lines = {}
    local function add(kind, session_id, window_id, block_id, fold_id, text)
      table.insert(lines, table.concat({ kind, session_id, block_id, window_id, fold_id, text }, "\t"))
    end
    local function marker(id)
      return collapsed[id] and "▸ " or "▾ "
    end
    for _, s in ipairs(list_sessions()) do
      local view = rex.session.view({ session_id = s.session_id })
      local session_folded = collapsed[s.session_id]
      local session_line, tab_count = nil, 0
      for wi, w in ipairs(view and view.windows or {}) do
        local blocks, focused_block = {}, nil
        for _, layer in ipairs(w.layers or {}) do
          for _, b in ipairs(layer.blocks or {}) do
            if not picker_blocks[b.block_id] then
              table.insert(blocks, b)
              if b.block_id == w.focused_block_id then
                focused_block = b
              end
            end
          end
        end
        focused_block = focused_block or blocks[1]
        if focused_block then
          tab_count = tab_count + 1
          if not session_line then
            session_line = #lines + 1
            add("session", s.session_id, w.window_id, focused_block.block_id, s.session_id, "")
          end
          if not session_folded then
            local tab_folded = collapsed[w.window_id]
            local panes, focused = {}, nil
            if not tab_folded then
              for _, b in ipairs(blocks) do
                local pane = describe_block(s.session_id, b)
                table.insert(panes, pane)
                if b == focused_block then
                  focused = pane
                end
              end
            end
            focused = focused or describe_block(s.session_id, focused_block)
            local name = w.label
            if not name or name:match("^Window %x+$") then
              name = focused.title
            end
            local header = string.format("  %s%d. %s", marker(w.window_id), wi, name)
            if tab_folded then
              header = header .. color("2", string.format(" (%d panes)", #blocks))
            end
            add("tab", s.session_id, w.window_id, focused.id, w.window_id, color("1;34", header))
            for _, pane in ipairs(panes) do
              local text = "      " .. (pane.state and "★ " or "• ") .. pane.title
              if pane.state then
                text = text .. " " .. color(pane.state == "working" and "33" or "32", pane.state)
              end
              if pane.detail then
                text = text .. " " .. color("2", pane.detail)
              end
              add("pane", s.session_id, w.window_id, pane.id, w.window_id, text)
            end
          end
        end
      end
      if session_line then
        local header = marker(s.session_id) .. "■ " .. (s.label or "session")
        if session_folded then
          header = header .. color("2", string.format(" (%d tabs)", tab_count))
        end
        lines[session_line] = lines[session_line] .. color("1;35", header)
      end
    end
    return table.concat(lines, "\n")
  end,
})

rex.action({
  name = "pane_picker",
  title = "Toggle Pane Picker",
  keywords = "pane tab session claude agent sidebar",
  run = function(ctx)
    local here
    local closed = {}
    local missing = {}
    for block_id in pairs(picker_blocks) do
      missing[block_id] = true
    end
    for _, s in ipairs(list_sessions()) do
      local view = rex.session.view({ session_id = s.session_id })
      for _, w in ipairs(view and view.windows or {}) do
        for _, layer in ipairs(w.layers or {}) do
          for _, b in ipairs(layer.blocks or {}) do
            if b.block_id == ctx.block_id then
              here = w.window_id
            end
            local block_id = b.block_id
            if picker_blocks[block_id] then
              missing[block_id] = nil
              if rex.call("block.close", { session_id = s.session_id, block_id = block_id }) then
                picker_blocks[block_id] = nil
                closed[w.window_id] = true
              end
            end
          end
        end
      end
      if s.session_id == ctx.session_id and not here then
        here = view and view.active_window_id
      end
    end
    for block_id in pairs(missing) do
      picker_blocks[block_id] = nil
    end
    if closed[here] then
      return
    end
    local picker, err = rex.session.new_layer({
      session_id = ctx.session_id,
      window_id = here,
      bounds = config.bounds,
      focus = true,
      layout = {
        block = {
          flavor = "com.superlogical.terminal.shell",
          label = LABEL,
          options = {
            command = { "bash", SCRIPT },
            env = { REX_PANE_CLIENT = ctx.client_id, REX_PANE_KEYS = keys_env() },
          },
        },
      },
    })
    if not picker then
      error(err)
    end
    picker_blocks[picker.block_ids[1]] = true
  end,
})

local M = {}

function M.setup(opts)
  opts = opts or {}
  config.bounds = opts.bounds or config.bounds
  for key, action in pairs(opts.keys or {}) do
    config.keys[key] = action
  end
  if opts.open_key then
    rex.bind(opts.open_key, "pane_picker")
  end
end

return M
