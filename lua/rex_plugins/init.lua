-- Rex のプラグインを git で取ってきて読み込む。init.lua から setup に一覧を渡す。
--
--   require("rex_plugins").setup({
--     { "owner/repo", rev = "<コミットの SHA>", main = "mod", opts = { ... } },
--     { "owner/dev", dir = "~/workspace/dev" }, -- dir があればそれを読み、clone しない
--   })
local M = {}

local HOME = os.getenv("HOME")

M.root = HOME .. "/.local/share/rex/plugins"

local function expand(path)
  return (path:gsub("^~", HOME))
end

-- Rex の Lua では io.open がディレクトリにも成功する。os.rename は成功時に true を返さないので使わない
local function exists(path)
  local f = io.open(path)
  if f then
    f:close()
    return true
  end
  return false
end

local function git(args)
  local cmd = { "git" }
  for _, a in ipairs(args) do
    table.insert(cmd, a)
  end
  return rex.exec(cmd)
end

local function warn(spec, msg)
  rex.log("warn", "rex_plugins: " .. spec.name .. ": " .. msg)
end

local function url_of(spec)
  local src = spec[1]
  if src:match("^[%w.+-]+://") or src:match("^git@") or src:sub(1, 1) == "/" then
    return src
  end
  return "https://github.com/" .. src .. ".git"
end

local function head_of(path)
  local f = io.open(path .. "/.git/HEAD")
  if not f then
    return nil
  end
  local head = f:read("*l")
  f:close()
  return head
end

local function normalize(spec)
  if type(spec) == "string" then
    spec = { spec }
  end
  if not spec.name then
    spec.name = (spec[1] or spec.dir):gsub("%.git$", ""):match("([^/]+)$")
  end
  return spec
end

-- git は sparse-checkout の設定を .git/config.worktree に書く
local function sparse(path)
  for _, name in ipairs({ "config.worktree", "config" }) do
    local f = io.open(path .. "/.git/" .. name)
    if f then
      local config = f:read("*a"):lower()
      f:close()
      if config:find("sparsecheckout%s*=%s*true") then
        return true
      end
    end
  end
  return false
end

-- sparse-checkout の clone に subdir を加える。全体を checkout した clone は何もしない
function M.include(path, subdir)
  if not sparse(path) then
    return
  end
  local f = io.open(path .. "/.git/info/sparse-checkout")
  if not f then
    return
  end
  local pattern = "/" .. subdir .. "/"
  local content = f:read("*a")
  f:close()
  for line in content:gmatch("[^\n]+") do
    if line == pattern then
      return
    end
  end
  git({ "-C", path, "sparse-checkout", "add", "--skip-checks", pattern })
end

-- 読み込むディレクトリを返す。用意できなければ nil
function M.ensure(spec)
  spec = normalize(spec)
  if spec.dir then
    local dir = expand(spec.dir)
    if exists(dir) then
      return dir
    end
    if not spec[1] then
      warn(spec, "dir not found: " .. dir)
      return nil
    end
  end

  local path = M.root .. "/" .. spec.name
  if not exists(path) then
    local args = { "clone", "--filter=blob:none", url_of(spec), path }
    if spec.subdir then
      -- 中身の取得を checkout まで遅らせ、sparse-checkout で選んだディレクトリの分だけ取る
      table.insert(args, 2, "--no-checkout")
    end
    local r = git(args)
    if not r.ok then
      warn(spec, "clone failed: " .. r.stderr)
      return nil
    end
    if spec.subdir then
      git({ "-C", path, "sparse-checkout", "set", "--no-cone", "--skip-checks", "/" .. spec.subdir .. "/" })
      if not spec.rev then
        git({ "-C", path, "reset", "--quiet", "--hard" })
      end
    end
  end

  if spec.subdir then
    M.include(path, spec.subdir)
  elseif sparse(path) then
    -- subdir を書かない spec はリポジトリ全体を使うので、sparse-checkout をやめる
    git({ "-C", path, "sparse-checkout", "disable" })
  end

  if spec.rev and head_of(path) ~= spec.rev then
    local r = git({ "-C", path, "checkout", "--quiet", "--detach", spec.rev })
    if not r.ok then
      git({ "-C", path, "fetch", "--quiet", "origin" })
      r = git({ "-C", path, "checkout", "--quiet", "--detach", spec.rev })
    end
    if not r.ok then
      warn(spec, "checkout " .. spec.rev .. " failed: " .. r.stderr)
    end
  end
  return path
end

function M.add_path(dir)
  local entry = dir .. "/lua/?.lua;" .. dir .. "/lua/?/init.lua;"
  if not package.path:find(entry, 1, true) then
    package.path = entry .. package.path
  end
end

-- 一覧のプラグインを用意して読み込む。用意できたプラグインの名前とディレクトリを返す
function M.setup(specs)
  local loaded = {}
  for _, s in ipairs(specs) do
    local spec = normalize(s)
    local dir = M.ensure(spec)
    if dir then
      M.add_path(dir)
      loaded[spec.name] = dir
      if spec.main then
        local ok, err = pcall(function()
          local mod = require(spec.main)
          if mod.setup then
            mod.setup(spec.opts or {})
          end
        end)
        if not ok then
          warn(spec, "load failed: " .. tostring(err))
        end
      end
    end
  end
  return loaded
end

-- git pull で全プラグインを最新にする。rev を固定したものは対象外
function M.update(specs)
  for _, s in ipairs(specs) do
    local spec = normalize(s)
    local path = M.root .. "/" .. spec.name
    if not spec.rev and exists(path) then
      local r = git({ "-C", path, "pull", "--quiet", "--ff-only" })
      if not r.ok then
        warn(spec, "pull failed: " .. r.stderr)
      end
    end
  end
end

return M
