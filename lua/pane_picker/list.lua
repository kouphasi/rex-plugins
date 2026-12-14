local folds = assert(io.open(assert(os.getenv("REX_PANE_FOLDS"))))
local collapsed = folds:read("*a")
folds:close()

local lines, err = rex.invoke("pane_picker_lines", { collapsed = collapsed })
if lines == nil then
  error(err, 0)
end
io.write(lines, "\n")
