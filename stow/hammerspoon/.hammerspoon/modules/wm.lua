-- obi-wm command helpers.
--
-- All calls run the obi binary directly (full path, no shell) with yabai-style
-- `-m` arguments. Fallback chains (`||` from skhd days) are reproduced via
-- `tryCmd`: consecutive runs guarded by the exit code in a Lua callback.
-- Spaces are addressed by label as `label:<name>` (a bare number is an index).

local cfg = require("config")
local M = {}

-- Environment for helper scripts: they call obi through $OBI_BIN.
local function helperEnv()
  return {
    PATH = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/sbin:/usr/sbin",
    HOME = os.getenv("HOME") or "",
    USER = os.getenv("USER") or "",
    OBI_BIN = cfg.OBI_BIN,
  }
end

local function args(list)
  local full = { "-m" }
  for _, a in ipairs(list) do table.insert(full, a) end
  return full
end

-- Space selector for a label.
function M.label(name) return "label:" .. name end

-- Run one command async.
function M.cmd(list)
  hs.task.new(cfg.OBI_BIN, nil, args(list)):start()
end

-- Try commands in order until one exits with code 0.
function M.tryCmd(...)
  local chains = { ... }
  local function tryNext(i)
    if i > #chains then return end
    hs.task.new(cfg.OBI_BIN, function(exitCode)
      if exitCode ~= 0 then tryNext(i + 1) end
    end, args(chains[i])):start()
  end
  tryNext(1)
end

-- Run commands strictly in order, regardless of exit codes.
function M.seq(...)
  local chains = { ... }
  local function runNext(i)
    if i > #chains then return end
    hs.task.new(cfg.OBI_BIN, function() runNext(i + 1) end, args(chains[i])):start()
  end
  runNext(1)
end

-- Run a query and pass the decoded JSON (or nil) to fn.
function M.query(list, fn)
  hs.task.new(cfg.OBI_BIN, function(code, out)
    fn(code == 0 and hs.json.decode(out) or nil)
  end, args(list)):start()
end

-- Run a helper script from OBI_HELPERS.
function M.helper(script, ...)
  local task = hs.task.new(cfg.OBI_HELPERS .. "/" .. script, nil, { ... })
  task:setEnvironment(helperEnv())
  task:start()
end

-- obi mode badge. obi watches the file, so no request is needed.
function M.setObiMode(name, color)
  hs.fs.mkdir(cfg.OBI_MODE_FILE:match("(.*)/"))
  local f = io.open(cfg.OBI_MODE_FILE, "w")
  if not f then return end
  f:write(hs.json.encode({ mode = name, color = color or "white" }))
  f:close()
end

return M
