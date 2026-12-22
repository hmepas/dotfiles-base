-- Intercept mattermost:// deep links, rewrite upstream hosts to the local
-- matterless proxy, and forward directly to Mattermost Desktop.
--
-- Override host rewrites per machine in ~/.hammerspoon_local.lua via:
--   MATTERMOST_REWRITES = { ["band.wb.ru"] = "localhost:9005" }

local log = hs.logger.new("mattermost_links", "info")

local SCHEME = "mattermost"
local MATTERMOST_BUNDLE = "Mattermost.Desktop"
local DEFAULT_REWRITES = {
  ["band.wb.ru"] = "localhost:9005",
}

local M = {}

local function loadRewrites()
  local localCfg = {}
  local p = os.getenv("HOME") .. "/.hammerspoon_local.lua"
  if hs.fs.attributes(p) then
    local ok, data = pcall(dofile, p)
    if ok and type(data) == "table" then localCfg = data end
  end
  local raw = type(localCfg.MATTERMOST_REWRITES) == "table"
    and localCfg.MATTERMOST_REWRITES
    or DEFAULT_REWRITES
  local normalized = {}
  for k, v in pairs(raw) do
    normalized[string.lower(k)] = v
  end
  return normalized
end

local rewrites = loadRewrites()

function M.rewriteURL(fullURL)
  if type(fullURL) ~= "string" then return fullURL end
  local prefix, host, rest = fullURL:match("^([Mm][Aa][Tt][Tt][Ee][Rr][Mm][Oo][Ss][Tt]://)([^/?#]+)(.*)$")
  if not prefix then return fullURL end
  local lowerHost = host:lower()
  local bareHost = lowerHost:gsub(":443$", ""):gsub(":80$", "")
  local target = rewrites[lowerHost] or rewrites[bareHost]
  if not target then return fullURL end
  return prefix .. target .. rest
end

-- Capture hs.urlevent's built-in dispatcher before replacing setCallback so
-- hammerspoon://, http(s)://, and mailto: handlers keep working.
local defaultUrlCallback = nil
if not package.loaded["hs.urlevent"] then
  local lib = require("hs.liburlevent")
  local origSetCallback = lib.setCallback
  lib.setCallback = function(fn)
    defaultUrlCallback = fn
    return origSetCallback(fn)
  end
  require("hs.urlevent")
  lib.setCallback = origSetCallback
end

local urlevent = require("hs.urlevent")

local function handleURL(scheme, event, params, fullURL, senderPID)
  if string.lower(scheme or "") == SCHEME then
    local targetURL = M.rewriteURL(fullURL)
    log.f("forwarding %s -> %s", tostring(fullURL), tostring(targetURL))
    local ok = urlevent.openURLWithBundle(targetURL, MATTERMOST_BUNDLE)
    if not ok then
      log.ef("failed to open %s in %s", tostring(targetURL), MATTERMOST_BUNDLE)
      hs.alert.show("Failed to open Mattermost link")
    end
    return
  end

  if defaultUrlCallback then
    return defaultUrlCallback(scheme, event, params, fullURL, senderPID)
  end

  if (scheme == "http" or scheme == "https" or scheme == "file") and urlevent.httpCallback then
    return urlevent.httpCallback(scheme, event, params, fullURL, senderPID)
  elseif scheme == "mailto" and urlevent.mailtoCallback then
    return urlevent.mailtoCallback(scheme, event, params, fullURL, senderPID)
  end
end

function M.ensureHandler()
  if not hs.application.pathForBundleID(MATTERMOST_BUNDLE) then
    log.i("Mattermost Desktop not installed; skipping mattermost:// handler")
    return false
  end
  local ownBundle = hs.processInfo.bundleID
  local current = urlevent.getDefaultHandler(SCHEME)
  if string.lower(current or "") ~= string.lower(ownBundle) then
    log.f("setting %s:// default handler: %s -> %s", SCHEME, tostring(current), ownBundle)
    urlevent.setDefaultHandler(SCHEME, ownBundle)
  end
  return string.lower(urlevent.getDefaultHandler(SCHEME) or "") == string.lower(ownBundle)
end

if hs.application.pathForBundleID(MATTERMOST_BUNDLE) then
  urlevent.setCallback(handleURL)
  M.ensureHandler()
end

return M
