local config = {
  repeat_sec = 0.5,
}

local history_budget = 200

local state = { at = -math.huge }

local function add(st, id)
  st.visited[id] = true
  st.order[#st.order + 1] = id
end

local function collect_one(st, sid, current)
  if st.exhausted then
    return false
  end
  local restarted = false
  while st.budget > 0 do
    st.budget = st.budget - 1
    local r = rex.call("focus_history.reverse", {
      session_id = sid,
      not_window_id = current,
      cursor = st.cursor,
    })
    if r and r.reversed and r.window_id then
      st.cursor = r.cursor
      if st.alive[r.window_id] and not st.visited[r.window_id] then
        add(st, r.window_id)
        return true
      end
    elseif st.cursor ~= nil and not restarted then
      st.cursor = nil
      restarted = true
    else
      break
    end
  end
  st.exhausted = true
  for _, id in ipairs(st.windows) do
    if not st.visited[id] then
      add(st, id)
    end
  end
  return false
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
  st.cursor = nil
  st.exhausted = false
end

local function refresh(st, view, current)
  st.windows = {}
  st.alive = { [current] = true }
  for _, w in ipairs(view.windows or {}) do
    if w.window_id then
      st.windows[#st.windows + 1] = w.window_id
      st.alive[w.window_id] = true
    end
  end
  local order = {}
  for i, id in ipairs(st.order) do
    if st.alive[id] then
      order[#order + 1] = id
    end
    if i == st.pos then
      st.pos = #order
    end
  end
  st.order = order
end

local function step(ctx, direction)
  local now = os.clock()
  local st = state
  local sid = ctx.session_id
  local view, view_err = rex.call("session.view", { session_id = sid })
  if not view then
    return nil, view_err
  end
  local current, err = current_window(ctx, view)
  if not current then
    return nil, err
  end

  if now - st.at > config.repeat_sec or st.order == nil or st.session_id ~= sid or st.order[st.pos] ~= current then
    start(st, sid, current)
  end
  st.at = now
  st.budget = history_budget
  refresh(st, view, current)

  if direction > 0 then
    if st.pos == #st.order then
      collect_one(st, sid, current)
    end
  elseif st.pos == 1 then
    while collect_one(st, sid, current) do
    end
  end

  local n = #st.order
  if n < 2 then
    return
  end
  st.pos = (st.pos - 1 + direction) % n + 1
  rex.client.queue("session.select", { session_id = sid, window_id = st.order[st.pos] })
end

rex.action({
  name = "latest_tab",
  title = "Go to Latest Tab",
  keywords = "tab recent previous history",
  run = function(ctx)
    return step(ctx, 1)
  end,
})
rex.action({
  name = "latest_tab_reverse",
  title = "Go to Latest Tab (Reverse)",
  keywords = "tab recent previous history",
  run = function(ctx)
    return step(ctx, -1)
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
