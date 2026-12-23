local LABEL = "Panes"
local picker_blocks = {}

local SCRIPT = debug.getinfo(1, "S").source:match("^@?(.*/)") .. "pane_picker.sh"

local config = {
  bounds = { 0.25, 0.15, 0.5, 0.6 },
  keys = {
    j = "down",
    k = "up",
    gg = "first",
    G = "last",
    l = "next_session",
    h = "prev_session",
    space = "toggle",
    R = "open_all",
    M = "close_all",
    d = "close",
    enter = "select",
    ["/"] = "filter",
    q = "quit",
    r = "refresh",
    ["?"] = "help",
  },
}

local TOGGLE_ACTION = 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" toggle {1} {5}'
local OPEN_ALL_ACTION = 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" open_all'
local CLOSE_ALL_ACTION = 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" close_all {1} {2}'
local CLOSE_ACTION = 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" close {1} {2} {3}'
local REFRESH_ACTION =
  'bg-cancel+transform(bash "$REX_PANE_PICKER_DIR/refresh.sh" refreshing)+bg-transform(bash "$REX_PANE_PICKER_DIR/refresh.sh" bg)'
local NEXT_SESSION_ACTION = 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" jump next'
local PREV_SESSION_ACTION = 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" jump prev'
local FOOTER_ACTION = 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" footer'
local HELP_ACTION = 'transform:bash "$REX_PANE_PICKER_DIR/refresh.sh" help'
local OLD_FZF_LOAD_ACTION = 'transform(bash "$REX_PANE_PICKER_DIR/refresh.sh")'
local PENDING_ACTION = "deselect-all"

local PENDING_FILE = '"$REX_PANE_PICKER_STATE/pending"'

local function fzf_key(key)
  return key:match("^(%S)%1$") or key
end

local function press_twice(action)
  local run = action:match("^transform:(.*)$")
  if not run then
    run = "printf %s '" .. action:gsub("'", [['\'']]) .. "'"
  end
  return string.format(
    [[transform:if [ "$FZF_ACTION" = %s ] && [ "$(cat %s 2>/dev/null)" = "$FZF_KEY" ]; then %s; else printf %%s "$FZF_KEY" >%s; printf %%s %s; fi]],
    PENDING_ACTION,
    PENDING_FILE,
    run,
    PENDING_FILE,
    PENDING_ACTION
  )
end

local function join_lines(...)
  local all = {}
  for _, lines in ipairs({ ... }) do
    for _, line in ipairs(lines) do
      table.insert(all, line)
    end
  end
  return table.concat(all, "\n")
end

local function picker_command()
  local keys, filter_keys, footer_keys, bound = {}, {}, {}, {}
  for key, action in pairs(config.keys) do
    if action then
      table.insert(keys, key)
    end
  end
  table.sort(keys)
  for _, key in ipairs(keys) do
    local fkey = fzf_key(key)
    if bound[fkey] then
      error("pane_picker: keys '" .. bound[fkey] .. "' and '" .. key .. "' both use " .. fkey, 0)
    end
    bound[fkey] = key
    if key ~= "enter" and key ~= "esc" then
      table.insert(filter_keys, fkey)
    end
  end
  table.sort(filter_keys)
  local filter_bindings = table.concat(filter_keys, ",")
  local actions = {
    down = "down",
    up = "up",
    first = "first",
    last = "last",
    next_session = NEXT_SESSION_ACTION,
    prev_session = PREV_SESSION_ACTION,
    select = "accept",
    toggle = TOGGLE_ACTION,
    open_all = OPEN_ALL_ACTION,
    close_all = CLOSE_ALL_ACTION,
    close = CLOSE_ACTION,
    filter = "toggle-track+show-input" .. (#filter_keys > 0 and "+unbind(" .. filter_bindings .. ")" or ""),
    quit = "abort",
    refresh = REFRESH_ACTION,
    help = HELP_ACTION,
  }
  local command = { "bash", SCRIPT }
  local env = { PANE_PICKER_ENTER = "ignore", PANE_PICKER_ESC = "ignore" }
  local refresh_binds = { "--bind=start:" .. REFRESH_ACTION }
  for _, key in ipairs(keys) do
    local name = config.keys[key]
    local action = actions[name]
    if not action then
      error("pane_picker: unknown action '" .. tostring(name) .. "' in keys", 0)
    end
    footer_keys[name] = footer_keys[name] or {}
    table.insert(footer_keys[name], key)
    local fkey = fzf_key(key)
    if fkey ~= key then
      action = press_twice(action)
    end
    if key == "enter" or key == "esc" then
      env["PANE_PICKER_" .. key:upper()] = action
    elseif name == "refresh" then
      table.insert(refresh_binds, "--bind=" .. fkey .. ":" .. action)
    else
      table.insert(command, "--bind=" .. fkey .. ":" .. action)
    end
  end
  local back = "hide-input+toggle-track" .. (#filter_keys > 0 and "+rebind(" .. filter_bindings .. ")" or "")
  for _, key in ipairs({ "enter", "esc" }) do
    table.insert(
      command,
      "--bind="
        .. string.format(
          [[%s:transform:[ "$FZF_INPUT_STATE" = enabled ] && printf %%s '%s' || printf %%s "$PANE_PICKER_%s"]],
          key,
          key == "enter" and "accept-non-empty" or back,
          key:upper()
        )
    )
  end
  local function hint_lines(rows)
    local lines, basic_lines = {}, {}
    for _, row in ipairs(rows) do
      local hints, basic_hints = {}, {}
      for _, spec in ipairs(row) do
        local hint_keys = {}
        for i = 2, #spec do
          for _, key in ipairs(footer_keys[spec[i]] or {}) do
            table.insert(hint_keys, key)
          end
        end
        if #hint_keys > 0 then
          local hint = spec[1] .. ": " .. table.concat(hint_keys, "/")
          table.insert(hints, hint)
          if spec[2] ~= "refresh" then
            table.insert(basic_hints, hint)
          end
        end
      end
      if #hints > 0 then
        table.insert(lines, table.concat(hints, " | "))
      end
      if #basic_hints > 0 then
        table.insert(basic_lines, table.concat(basic_hints, " | "))
      end
    end
    return lines, basic_lines
  end
  local drawer, basic_drawer = hint_lines({
    { { "Move", "down", "up" }, { "Top/Bottom", "first", "last" }, { "Toggle", "toggle" } },
    { { "Open/Close all", "open_all", "close_all" }, { "Close pane", "close" }, { "Refresh", "refresh" } },
  })
  local main_row = {
    { "Select", "select" },
    { "Session", "next_session", "prev_session" },
    { "Filter", "filter" },
    { "Quit", "quit" },
  }
  local main = hint_lines({ main_row })
  table.insert(main_row, { "Help", "help" })
  local main_with_help = hint_lines({ main_row })
  if footer_keys.help then
    table.insert(command, "--bind=resize:" .. FOOTER_ACTION)
    env.PANE_PICKER_HELP = join_lines(drawer)
    env.PANE_PICKER_BASIC_HELP = join_lines(basic_drawer)
    env.PANE_PICKER_FOOTER = join_lines(#drawer > 0 and main_with_help or main)
    env.PANE_PICKER_BASIC_FOOTER = join_lines(#basic_drawer > 0 and main_with_help or main)
    env.PANE_PICKER_NARROW_FOOTER = "Help: " .. table.concat(footer_keys.help, "/")
  else
    env.PANE_PICKER_FOOTER = join_lines(main, drawer)
    env.PANE_PICKER_BASIC_FOOTER = join_lines(main, basic_drawer)
  end
  env.PANE_PICKER_REFRESH_BINDS = table.concat(refresh_binds, "\n")
  env.PANE_PICKER_OLD_FZF_BINDS = "--bind=start:" .. OLD_FZF_LOAD_ACTION
  env.PANE_PICKER_REFRESH_ACTION = REFRESH_ACTION
  env.PANE_PICKER_BASIC_REFRESH_ACTION = OLD_FZF_LOAD_ACTION
  return command, env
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
  args = { collapsed = "string?", snapshot = "boolean?" },
  run = function(_, args)
    local snapshot = args and args.snapshot
    local collapsed = {}
    for id in ((args and not snapshot and args.collapsed) or ""):gmatch("%S+") do
      collapsed[id] = true
    end
    local lines = {}
    local function prefix(kind, session_id, window_id, block_id, fold_id)
      local identity = kind == "pane" and block_id or fold_id
      local fields = { kind, session_id, block_id, window_id, fold_id, identity, "" }
      return table.concat(fields, "\t")
    end
    local function header(row_prefix, style, indent, label, count, is_folded)
      local folded = color(style, indent .. "▸ " .. label .. color("2", " (" .. count .. ")"))
      if is_folded then
        return row_prefix .. folded
      end
      local expanded = color(style, indent .. "▾ " .. label)
      if snapshot then
        local escaped = folded:gsub("%%", "%%25"):gsub("\t", "%%09")
        row_prefix = row_prefix .. escaped .. "\t"
      end
      return row_prefix .. expanded
    end
    for _, s in ipairs(list_sessions()) do
      local view = rex.session.view({ session_id = s.session_id })
      local session_folded = collapsed[s.session_id]
      local session_line, session_prefix, tab_count = nil, nil, 0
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
            session_prefix = prefix("session", s.session_id, w.window_id, focused_block.block_id, s.session_id)
            lines[session_line] = ""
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
            local label = string.format("%d. %s", wi, name)
            local row_prefix = prefix("tab", s.session_id, w.window_id, focused.id, w.window_id)
            lines[#lines + 1] = header(row_prefix, "1;34", "  ", label, #blocks .. " panes", tab_folded)
            for _, pane in ipairs(panes) do
              local text = "      " .. (pane.state and "★ " or "• ") .. pane.title
              if pane.state then
                text = text .. " " .. color(pane.state == "working" and "33" or "32", pane.state)
              end
              if pane.detail then
                text = text .. " " .. color("2", pane.detail)
              end
              local row_prefix = prefix("pane", s.session_id, w.window_id, pane.id, w.window_id)
              lines[#lines + 1] = row_prefix .. (snapshot and "\t" or "") .. text
            end
          end
        end
      end
      if session_line then
        local label = "■ " .. (s.label or "session")
        lines[session_line] = header(session_prefix, "1;35", "", label, tab_count .. " tabs", session_folded)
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
    local command, env = picker_command()
    env.REX_PANE_CLIENT = ctx.client_id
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
            command = command,
            env = env,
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
  local keys = opts.keys or {}
  for key, action in pairs(keys) do
    if action then
      for default in pairs(config.keys) do
        if keys[default] == nil and fzf_key(default) == fzf_key(key) then
          config.keys[default] = nil
        end
      end
    end
    config.keys[key] = action
  end
  if opts.open_key then
    rex.bind(opts.open_key, "pane_picker")
  end
end

return M
