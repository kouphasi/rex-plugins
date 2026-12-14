local path = assert(os.getenv("REX_PANE_FOLDS"))
local folds = assert(io.open(path))
local collapsed = folds:read("*a")
folds:close()

local toggle = rex.args.toggle
if toggle then
  local kept, found = {}, false
  for id in collapsed:gmatch("%S+") do
    if id == toggle then
      found = true
    else
      table.insert(kept, id)
    end
  end
  if not found then
    table.insert(kept, toggle)
  end
  local temporary = assert(io.open(path .. ".tmp", "w"))
  assert(temporary:write(table.concat(kept, "\n")))
  assert(temporary:close())
  assert(os.rename(path .. ".tmp", path))
  return
end

local lines, err = rex.invoke("pane_picker_lines", { collapsed = collapsed })
if lines == nil then
  error(err, 0)
end
io.write(lines, "\n")
