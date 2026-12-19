local config = {
  repeat_sec = 0.5,
}

local state = { at = -math.huge }

local function collect_one(st, sid, current)
  if st.exhausted then
    return false
  end
  for _ = 1, 200 do
    local r = rex.call("focus_history.reverse", {
      session_id = sid,
      not_window_id = current,
      cursor = st.cursor,
    })
    if not r or not r.reversed then
      break
    end
    st.cursor = r.cursor
    if not st.visited[r.window_id] then
      st.visited[r.window_id] = true
      st.order[#st.order + 1] = r.window_id
      return true
    end
  end
  st.exhausted = true
  local view = rex.call("session.view", { session_id = sid })
  for _, w in ipairs(view and view.windows or {}) do
    if not st.visited[w.window_id] then
      st.visited[w.window_id] = true
      st.order[#st.order + 1] = w.window_id
    end
  end
  return false
end

local function step(ctx, direction)
  local now = os.clock()
  local st = state
  local sid = ctx.session_id
  local info, err = rex.call("session.describe_block", { session_id = sid, block_id = ctx.block_id })
  if not info then
    return nil, err
  end
  local current = info.block.window_id

  if now - st.at > config.repeat_sec or st.order == nil or st.sid ~= sid then
    st.sid = sid
    st.order = { current }
    st.visited = { [current] = true }
    st.pos = 1
    st.cursor = nil
    st.exhausted = false
  end
  st.at = now

  if direction > 0 then
    if st.pos == #st.order then
      collect_one(st, sid, current)
    end
  else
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
  name = "last_tab",
  title = "Go to Last Used Tab",
  keywords = "tab recent previous history",
  run = function(ctx)
    return step(ctx, 1)
  end,
})
rex.action({
  name = "last_tab_reverse",
  title = "Go to Last Used Tab (Reverse)",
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
    rex.bind(opts.next_key, "last_tab")
  end
  if opts.prev_key then
    rex.bind(opts.prev_key, "last_tab_reverse")
  end
end

return M
