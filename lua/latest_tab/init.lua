local config = {
  repeat_sec = 0.5,
}

local history_budget = 200

local states = {}

local function add(st, id)
  st.visited[id] = true
  st.order[#st.order + 1] = id
end

local function restore(sid, windows)
  local first_error
  local function apply(method, params)
    params.session_id = sid
    local result, err = rex.call(method, params)
    if not result then
      first_error = first_error or err
    end
  end

  for i = #windows, 1, -1 do
    local w = windows[i]
    if w.tiled_zoomed_block_id and w.tiled_zoomed_block_id ~= w.focused_block_id then
      apply("session.zoom_block", { block_id = w.tiled_zoomed_block_id, zoom = true })
    end
    if w.zoomed_block_id then
      apply("session.zoom_block", { block_id = w.zoomed_block_id, zoom = true })
    elseif w.focused_block_id then
      apply("session.focus_block", { block_id = w.focused_block_id })
    end
    for _, layer in ipairs(w.layers or {}) do
      if layer.state == "minimized" then
        apply("session.set_layer_state", { layer_id = layer.layer_id, state = "minimized" })
      end
      if layer.kind == "floating" and #w.layers > 2 then
        apply("session.raise_layer", { layer_id = layer.layer_id })
      end
    end
  end
  return first_error
end

local function read_history(st, current, forward, alive, touched)
  local seen = {}
  for i = 1, history_budget do
    local r, err = rex.call("focus_history.reverse", {
      session_id = st.session_id,
      not_window_id = current,
      cursor = st.cursor,
    })
    if not r then
      return nil, err
    end
    if r.reversed == false then
      if i ~= 1 or st.cursor == nil then
        break
      end
      st.cursor = nil
    else
      st.cursor = r.cursor
      local id = r.window_id
      if alive[id] and not seen[id] then
        seen[id] = true
        touched[#touched + 1] = alive[id]
        if not st.visited[id] then
          add(st, id)
          if forward then
            return true
          end
        end
      end
    end
  end
  return false
end

local function collect(st, current, forward, alive, windows)
  local touched = { alive[current] }
  local found, err = read_history(st, current, forward, alive, touched)
  if #touched > 1 then
    local restore_error = restore(st.session_id, touched)
    err = err or restore_error
  end
  if err then
    return err
  end
  if not found then
    st.exhausted = true
    for _, w in ipairs(windows) do
      if w.window_id and not st.visited[w.window_id] then
        add(st, w.window_id)
      end
    end
  end
end

local function current_window(ctx, view)
  if not ctx.block_id then
    return view.active_window_id
  end
  local info, err = rex.call("session.describe_block", { session_id = ctx.session_id, block_id = ctx.block_id })
  return info and info.block and info.block.window_id, err
end

local function start(st, sid, current)
  st.session_id = sid
  st.order = { current }
  st.visited = { [current] = true }
  st.pos = 1
  st.from = nil
  st.cursor = nil
  st.exhausted = false
end

local function refresh(st, windows)
  local alive = {}
  for _, w in ipairs(windows) do
    if w.window_id then
      alive[w.window_id] = w
    end
  end
  local order = {}
  for i, id in ipairs(st.order) do
    if alive[id] then
      order[#order + 1] = id
    end
    if i == st.pos then
      st.pos = #order
    end
  end
  st.order = order
  return alive
end

local function step(ctx, direction)
  local now = os.clock()
  local client = ctx.client_id or ctx.session_id
  for id, cycle in pairs(states) do
    if now - cycle.at > config.repeat_sec then
      states[id] = nil
    end
  end
  local st = states[client] or {}
  local sid = ctx.session_id
  local view, view_err = rex.call("session.view", { session_id = sid })
  if not view then
    return nil, view_err
  end
  local current, err = current_window(ctx, view)
  if not current then
    return nil, err
  end

  local target = st.order and st.order[st.pos]
  if st.session_id ~= sid or (current ~= target and current ~= st.from) then
    start(st, sid, current)
  end
  local windows = view.windows or {}
  local alive = refresh(st, windows)
  if not alive[current] then
    states[client] = nil
    return nil, "Current tab is no longer open"
  end
  if current == st.from and not alive[target] then
    start(st, sid, current)
  end
  local forward = direction > 0
  if not st.exhausted and st.pos == (forward and #st.order or 1) then
    local collect_error = collect(st, current, forward, alive, windows)
    if collect_error then
      states[client] = nil
      return nil, collect_error
    end
  end

  local n = #st.order
  if n >= 2 then
    st.from = st.order[st.pos]
    st.pos = (st.pos - 1 + direction) % n + 1
    rex.client.queue("session.select", { session_id = sid, window_id = st.order[st.pos] })
  end
  st.at = os.clock()
  states[client] = st
end

local function run(ctx, direction)
  local _, err = step(ctx, direction)
  if err then
    error(err, 0)
  end
end

rex.action({
  name = "latest_tab",
  title = "Go to Latest Tab",
  keywords = "tab recent previous history",
  run = function(ctx)
    run(ctx, 1)
  end,
})
rex.action({
  name = "latest_tab_reverse",
  title = "Go to Latest Tab (Reverse)",
  keywords = "tab recent previous history",
  run = function(ctx)
    run(ctx, -1)
  end,
})

local M = {}

function M.setup(opts)
  opts = opts or {}
  config.repeat_sec = opts.repeat_sec or config.repeat_sec
  if opts.next_key then
    rex.bind(opts.next_key, "latest_tab")
  end
  if opts.prev_key then
    rex.bind(opts.prev_key, "latest_tab_reverse")
  end
end

return M
