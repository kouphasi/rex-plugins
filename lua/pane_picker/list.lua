local lines, err = rex.invoke("pane_picker_lines", { snapshot = true })
if lines == nil then
  error(err, 0)
end
if lines ~= "" then
  io.write(lines, "\n")
end
