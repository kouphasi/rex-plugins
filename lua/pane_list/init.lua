-- 全セッション・全タブのペインを一覧して移動する。タブ単位でしか出ない Activity サイドバーでは
-- 分割したペインが見えないため自作している
local LABEL = "Panes"

local SCRIPT = debug.getinfo(1, "S").source:match("^@?(.*/)") .. "pane_list.sh"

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
  -- process は祖先プロセスまで調べるので重い。タイトルとエージェントの作業内容がそろっていれば不要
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

-- rex do はサーバー側で動き、print は呼び出し元に届かないので、行は戻り値で返す
rex.action({
  name = "pane_list_lines",
  title = "List Panes for the Pane List",
  args = { collapsed = "string?" },
  run = function(_, args)
    -- fzf に折りたたみの機能はないので、たたんだセッション・タブの ID を受け取って行を作り直す
    local collapsed = {}
    for id in ((args and args.collapsed) or ""):gmatch("%S+") do
      collapsed[id] = true
    end
    local lines = {}
    -- 行 ID（種類とブロック ID）を分けるのは、見出し行とペイン行が同じブロックを指すと
    -- fzf が更新後に選択位置を取り違えるため
    local function add(kind, session_id, window_id, block_id, fold_id, text)
      table.insert(lines, table.concat({ kind, session_id, block_id, window_id, fold_id, text }, "\t"))
    end
    local function marker(id)
      return collapsed[id] and "▸ " or "▾ "
    end
    local list = rex.call("session.list") or { sessions = {} }
    for _, s in ipairs(list.sessions) do
      local view = rex.session.view({ session_id = s.session_id })
      local session_folded = collapsed[s.session_id]
      local session_line, tab_count = nil, 0
      for wi, w in ipairs(view and view.windows or {}) do
        local blocks, focused_block = {}, nil
        for _, layer in ipairs(w.layers or {}) do
          for _, b in ipairs(layer.blocks or {}) do
            if b.label ~= LABEL then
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
            -- たたんだタブはペインを表示しないので、重い block.method はタブ名に要るペインだけにする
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
            -- 名前を付けていないタブかどうかを見分ける API がないため、既定名の書式で判定する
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
        -- タブ数はセッションの全タブを見終えるまで分からないので、見出しは後から埋める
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

-- 押したタブに一覧があれば閉じ、なければ開く。ほかの場所に残った一覧は、見えないまま
-- イベント監視を続けるので、どのセッションのものでも閉じる
rex.action({
  name = "pane_list",
  title = "Toggle Pane List",
  keywords = "pane tab session claude agent sidebar",
  run = function(ctx)
    local here
    local closed = {}
    local list = rex.call("session.list") or { sessions = {} }
    for _, s in ipairs(list.sessions) do
      local view = rex.session.view({ session_id = s.session_id })
      for _, w in ipairs(view and view.windows or {}) do
        for _, layer in ipairs(w.layers or {}) do
          for _, b in ipairs(layer.blocks or {}) do
            if b.block_id == ctx.block_id then
              here = w.window_id
            end
            if b.label == LABEL then
              rex.session.close_layer({ session_id = s.session_id, layer_id = layer.layer_id })
              closed[w.window_id] = true
            end
          end
        end
      end
      if s.session_id == ctx.session_id and not here then
        here = view and view.active_window_id
      end
    end
    if closed[here] then
      return
    end
    rex.session.new_layer({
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
            -- 一覧ペインの中から rex を呼ぶと CLI のクライアントになり、アプリの画面を切り替えられない。
            -- 押したアプリを宛先にするため、そのクライアント ID を渡す
            env = { REX_PANE_CLIENT = ctx.client_id, REX_PANE_KEYS = keys_env() },
          },
        },
      },
    })
  end,
})

local M = {}

-- keys は既定の割り当てに重ねるので、既定のキーを外すときは false を渡す
function M.setup(opts)
  opts = opts or {}
  config.bounds = opts.bounds or config.bounds
  for key, action in pairs(opts.keys or {}) do
    config.keys[key] = action
  end
  if opts.open_key then
    rex.bind(opts.open_key, "pane_list")
  end
end

return M
