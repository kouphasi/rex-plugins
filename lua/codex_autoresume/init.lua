local M = {}

function M.setup()
  rex.set("resume.trust.codex.detect", true)
  rex.set("resume.trust.codex_plain", {
    command = { "codex" },
    detect = true,
    env = { CODEX_HOME = "keep" },
  })
end

return M
