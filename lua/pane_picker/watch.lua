local picker_block = os.getenv("REX_BLOCK")
local pending

local function reload()
  pending = nil
  rex.exec({
    "curl",
    "-sf",
    "--unix-socket",
    rex.args.socket,
    "-XPOST",
    "http://fzf",
    "-d",
    "reload:" .. rex.args.command,
  })
end

local function schedule_reload()
  if not pending then
    pending = rex.after(0.3, reload)
  end
end

for _, event in ipairs({
  "session_created",
  "session_destroyed",
  "session_view_changed",
  "window_created",
  "window_closed",
  "block_created",
  "block_closed",
}) do
  rex.on(event, schedule_reload)
end

for _, event in ipairs({
  "terminal.title_changed",
  "terminal.process_changed",
  "terminal.pwd_changed",
  "terminal.program_status_changed",
  "terminal.program_status_removed",
}) do
  rex.on(event, function(ctx)
    if ctx.block_id ~= picker_block then
      schedule_reload()
    end
  end)
end
