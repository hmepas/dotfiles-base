-- Production calendar (assets/calendar.html) in an hs.webview.
-- alt-q shows it while held; app-launch q toggles a persistent, draggable
-- copy (esc or the same chord closes it).

local kbd = require("modules.keybind")

local M = {}

local PAGE = hs.configdir .. "/assets/calendar.html"
local SIZE = { w = 1540, h = 1242 }

local function readPage()
  local f = io.open(PAGE, "r")
  if not f then hs.alert.show("Calendar page missing: " .. PAGE); return end
  local html = f:read("*a")
  f:close()
  return html
end

-- Page at 1:1, shrunk proportionally to fit the screen, centered.
local function fittedFrame(screen)
  local sf = screen:frame()
  local scale = math.min(1, sf.w / SIZE.w, sf.h / SIZE.h)
  local w, h = SIZE.w * scale, SIZE.h * scale
  return hs.geometry.rect(sf.x + (sf.w - w) / 2, sf.y + (sf.h - h) / 2, w, h)
end

-- Views are created once and reused (show/hide): one canvas per keypress
-- grew Hammerspoon to 17 GB over a week (2026-11).
local views = {}

local function getView(level)
  local v = views[level]
  if not v then
    local html = readPage()
    if not html then return end
    v = hs.webview.new(fittedFrame(hs.screen.mainScreen()))
    v:windowStyle({ "borderless", "nonactivating" })
    v:behaviorAsLabels({ "moveToActiveSpace", "fullScreenAuxiliary" })
    v:transparent(true)
    v:level(level)
    v:html(html)
    views[level] = v
  end
  v:frame(fittedFrame(hs.screen.mainScreen()))
  v:evaluateJavaScript("typeof refreshOnNewDay === 'function' && refreshOnNewDay()")
  return v
end

-- ---------------------------------------------------------------- hold

local overlay

local function hideOverlay()
  if overlay then overlay:hide(); overlay = nil end
end

local function showOverlay()
  overlay = getView(hs.canvas.windowLevels.overlay)
  if overlay then overlay:show() end
end

-- ---------------------------------------------------------------- persistent

local persistent, escHotkey, dragTap

local function closePersistent()
  if dragTap then dragTap:stop(); dragTap = nil end
  if persistent then persistent:hide(); persistent = nil end
  if escHotkey then escHotkey:delete(); escHotkey = nil end
end

local function startDragTap(v)
  local types = hs.eventtap.event.types
  local grab
  return hs.eventtap.new({
    types.leftMouseDown, types.leftMouseDragged, types.leftMouseUp,
  }, function(e)
    local kind, p = e:getType(), e:location()
    if kind == types.leftMouseDown then
      local f = v:frame()
      local inside = p.x >= f.x and p.x < f.x + f.w and p.y >= f.y and p.y < f.y + f.h
      grab = inside and { x = p.x - f.x, y = p.y - f.y } or nil
      return inside
    end
    if not grab then return false end
    if kind == types.leftMouseDragged then
      v:topLeft({ x = p.x - grab.x, y = p.y - grab.y })
    else
      grab = nil
    end
    return true
  end):start()
end

function M.togglePersistent()
  if persistent then closePersistent(); return end
  persistent = getView(hs.canvas.windowLevels.floating)
  if not persistent then return end
  escHotkey = hs.hotkey.bind({}, "escape", closePersistent)
  dragTap = startDragTap(persistent)
  persistent:show()
end

kbd.setGroup("Apps")
kbd.bind(kbd.alt, "q", "Calendar (hold)", showOverlay, hideOverlay)

getView(hs.canvas.windowLevels.overlay)

return M
