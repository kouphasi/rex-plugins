local splits = {
  auto = {},
  right = { direction = "horizontal", side = "after" },
  left = { direction = "horizontal", side = "before" },
  down = { direction = "vertical", side = "after" },
  up = { direction = "vertical", side = "before" },
}

local function placement(direction)
  return splits[direction or "auto"] or error("launcher: the split direction must be auto, right, left, down, or up")
end

local function block_method(ctx, method)
  if not ctx.block_id then
    return nil
  end
  return rex.call("block.method", {
    session_id = ctx.session_id,
    block_id = ctx.block_id,
    method = method,
    args = {},
  })
end

local function find_rect(node, block_id)
  if node.block_id == block_id then
    return node.rect
  end
  local split = node.split
  return split and (find_rect(split.before, block_id) or find_rect(split.after, block_id))
end

local function unzoomed_share(ctx)
  local view = rex.session.view({ session_id = ctx.session_id })
  for _, window in ipairs(view and view.windows or {}) do
    if window.zoomed_block_id == ctx.block_id then
      for _, layer in ipairs(window.layers) do
        local rect = find_rect(layer.layout, ctx.block_id)
        if rect then
          return rect[3], rect[4]
        end
      end
    end
  end
  return 1, 1
end

local function best_fit(ctx)
  local size = block_method(ctx, "size")
  if not size then
    return splits.right
  end
  local width_share, height_share = unzoomed_share(ctx)
  local width = size.columns * size.cell_width_px * width_share
  local height = size.rows * size.cell_height_px * height_share
  return height > width and splits.down or splits.right
end

local function working_directory(ctx)
  local process = block_method(ctx, "process")
  if not process then
    return nil
  end
  if process.foreground and process.foreground.cwd then
    return process.foreground.cwd
  end
  for _, ancestor in ipairs(process.ancestors or {}) do
    if ancestor.cwd then
      return ancestor.cwd
    end
  end
  return nil
end

local function layout(ctx, command)
  return {
    block = {
      flavor = "com.superlogical.terminal.shell",
      options = {
        cwd = working_directory(ctx),
        initial_input = command .. "\n",
      },
    },
  }
end

local function show(ctx, window_id)
  local command =
    string.format("rex -C %s do session.select session_id=%s window_id=%s", ctx.client_id, ctx.session_id, window_id)
  local shell = os.getenv("SHELL") or "/bin/sh"
  local flags = shell:match("/t?csh$") and "-c" or "-lc"
  local started, err = rex.exec.start({ shell, flags, command }, { detach = true, stdout = false, stderr = false })
  if not started then
    rex.log("warn", "launcher: cannot show the new tab: " .. tostring(err))
  end
end

local function register(name, app)
  local command = app.command or name
  local title = app.title or name:gsub("^%l", string.upper)
  local keywords = table.concat({ name, "new", app.keywords }, " ")

  rex.action({
    name = name .. "_tab",
    title = "New " .. title .. " Tab",
    keywords = "tab " .. keywords,
    run = function(ctx)
      local tab, err = rex.session.new_window({
        session_id = ctx.session_id,
        focus = true,
        layout = layout(ctx, command),
      })
      if not tab then
        error(err)
      end
      if ctx.client_id then
        show(ctx, tab.window_id)
      end
    end,
  })

  rex.action({
    name = name .. "_split",
    title = "Split Pane with " .. title,
    keywords = "split pane " .. keywords,
    args = { direction = "string?" },
    run = function(ctx, args)
      local split = placement(args and args.direction)
      if split == splits.auto then
        split = best_fit(ctx)
      end
      local pane, err = rex.session.new_split({
        session_id = ctx.session_id,
        anchor_id = ctx.block_id,
        direction = split.direction,
        side = split.side,
        focus = true,
        layout = layout(ctx, command),
      })
      if not pane then
        error(err)
      end
    end,
  })

  if app.tab_key then
    rex.bind(app.tab_key, name .. "_tab")
  end
  if app.split_key then
    rex.bind(app.split_key, name .. "_split", { direction = app.split_direction })
  end
end

local M = {}

function M.setup(opts)
  local apps = opts and opts.apps or {}
  local names = {}
  for name, app in pairs(apps) do
    if type(name) ~= "string" or not name:match("^[a-z0-9_]+$") then
      error("launcher: app names must use only lowercase letters, digits, and underscores: " .. tostring(name))
    end
    if type(app) ~= "table" then
      error("launcher: the options of " .. name .. " must be a table")
    end
    for _, option in ipairs({ "command", "title", "keywords" }) do
      if app[option] and type(app[option]) ~= "string" then
        error("launcher: the " .. option .. " of " .. name .. " must be a string")
      end
    end
    placement(app.split_direction)
    table.insert(names, name)
  end
  table.sort(names)
  for _, name in ipairs(names) do
    register(name, apps[name])
  end
end

return M
