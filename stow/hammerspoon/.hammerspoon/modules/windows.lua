-- Window management (obi-wm): focus, warp, swap, resize, float, layouts.

local cfg   = require("config")
local kbd   = require("modules.keybind")
local wm    = require("modules.wm")

local alt        = kbd.alt
local alt_shift  = kbd.alt_shift
local hyper      = kbd.hyper
local cmd_alt_ctrl = kbd.cmd_alt_ctrl
local super      = kbd.super

local function centeredFocusFrame(screenFrame)
  local width = math.max(1000, screenFrame.w * 0.40)
  local height = width * 0.75 -- 4:3

  local maxWidth = screenFrame.w * 0.85
  local maxHeight = screenFrame.h * 0.85
  if width > maxWidth then
    width = maxWidth
    height = width * 0.75
  end
  if height > maxHeight then
    height = maxHeight
    width = height * 4 / 3
  end

  return hs.geometry.rect(
    screenFrame.x + (screenFrame.w - width) / 2,
    screenFrame.y + (screenFrame.h - height) / 2,
    width,
    height
  )
end

local function centerFocusedWindow(resize)
  local fw = hs.window.focusedWindow()
  if not fw then return end

  local screen = fw:screen() or hs.screen.mainScreen()
  local frame = resize and centeredFocusFrame(screen:frame()) or fw:frame()
  if not resize then
    local sf = screen:frame()
    frame.x = sf.x + (sf.w - frame.w) / 2
    frame.y = sf.y + (sf.h - frame.h) / 2
  end

  fw:setFrame(frame, 0)
end

local function focusedWindowIsFloating()
  local out, ok = hs.execute("'" .. cfg.OBI_BIN .. "' -m query --windows --window 2>/dev/null", true)
  if not ok or not out or out == "" then return false end
  local win = hs.json.decode(out)
  return win and win["is-floating"] == true
end

local function floatAndCenterFocusedWindow()
  if not focusedWindowIsFloating() then
    wm.cmd({ "window", "--toggle", "float" })
    hs.timer.doAfter(0.08, function() centerFocusedWindow(true) end)
  else
    centerFocusedWindow(true)
  end
end

kbd.setGroup("Windows")

-- Make current window floating, resize to focused 4:3 area, and center it.
kbd.bind(super, "c", "Float + center (4:3)", floatAndCenterFocusedWindow)

-- Close focused window via obi (phantom windows only visible through
-- tiling + border, where cmd-w has nothing to grab onto). Physically fn+c:
-- Karabiner maps fn to hyper on this host.
kbd.bind(hyper, "c", "Close window", function() wm.cmd({ "window", "--close" }) end)

-- Float / split
kbd.bind(hyper, "f", "Toggle float", function() wm.cmd({ "window", "--toggle", "float" }) end)
kbd.bind(cmd_alt_ctrl, "s", "Toggle split", function() wm.cmd({ "window", "--toggle", "split" }) end)

-- Center unmanaged window without resizing (legacy binding from skhd).
kbd.bind(hyper, "space", "Center window (no resize)", function() centerFocusedWindow(false) end)

-- Focus by direction. Fallback to display, then to recent window.
kbd.register(alt, "h j k l", "Focus window (→ display → recent)")
kbd.bind(alt, "h", function() wm.cmd({ "window", "--focus", "west" }) end)
kbd.bind(alt, "l", function() wm.cmd({ "window", "--focus", "east" }) end)
kbd.bind(alt, "k", function()
  wm.tryCmd(
    { "window", "--focus", "north" },
    { "display", "--focus", "north" },
    { "window", "--focus", "recent" }
  )
end)
kbd.bind(alt, "j", function()
  wm.tryCmd(
    { "window", "--focus", "south" },
    { "display", "--focus", "south" },
    { "window", "--focus", "recent" }
  )
end)

kbd.register(alt, "n / p", "Cycle space windows")
kbd.bind(alt, "n", function() wm.helper("cycle-space-windows.sh", "next") end)
kbd.bind(alt, "p", function() wm.helper("cycle-space-windows.sh", "prev") end)

-- Warp (move into split)
kbd.register(alt_shift, "h j k l", "Warp window into split")
kbd.bind(alt_shift, "h", function() wm.cmd({ "window", "--warp", "west" }) end)
kbd.bind(alt_shift, "l", function() wm.cmd({ "window", "--warp", "east" }) end)
kbd.bind(alt_shift, "k", function() wm.cmd({ "window", "--warp", "north" }) end)
kbd.bind(alt_shift, "j", function() wm.cmd({ "window", "--warp", "south" }) end)

-- Swap (or move floating)
kbd.register(hyper, "h j k l", "Swap window (move if floating)")
kbd.bind(hyper, "h", function()
  wm.tryCmd({ "window", "--swap", "west" }, { "window", "--move", "rel:-100:0" })
end)
kbd.bind(hyper, "l", function()
  wm.tryCmd({ "window", "--swap", "east" }, { "window", "--move", "rel:100:0" })
end)
kbd.bind(hyper, "k", function()
  wm.tryCmd({ "window", "--swap", "north" }, { "window", "--move", "rel:0:-100" })
end)
kbd.bind(hyper, "j", function()
  wm.tryCmd({ "window", "--swap", "south" }, { "window", "--move", "rel:0:100" })
end)

-- Move window to display
kbd.bind(alt_shift, "w", "Move window to display 2", function() wm.cmd({ "window", "--display", "2", "--focus" }) end)
kbd.bind(alt_shift, "s", "Move window to display 1", function() wm.cmd({ "window", "--display", "1", "--focus" }) end)

-- Layouts
kbd.bind(alt, ",", "Rotate space / bsp layout", function()
  wm.tryCmd({ "space", "--rotate", "90" }, { "space", "--layout", "bsp" })
end)
kbd.bind(alt, "/", "Stack layout", function() wm.cmd({ "space", "--layout", "stack" }) end)
kbd.bind(alt, "space", "Float layout", function() wm.cmd({ "space", "--layout", "float" }) end)

-- Fullscreen
kbd.bind(alt_shift, "f", "Zoom fullscreen", function() wm.cmd({ "window", "--toggle", "zoom-fullscreen" }) end)
kbd.bind(hyper, "return", "Native fullscreen", function() wm.cmd({ "window", "--toggle", "native-fullscreen" }) end)

-- Smart resize
kbd.register(hyper, "= / -", "Resize grow / shrink")
kbd.bind(hyper, "=", function() wm.helper("smart-resize.sh", "grow", "50") end)
kbd.bind(hyper, "-", function() wm.helper("smart-resize.sh", "shrink", "50") end)

-- Resize perpendicular (uncle)
kbd.register(cmd_alt_ctrl, "= / -", "Resize perpendicular (uncle)")
kbd.bind(cmd_alt_ctrl, "=", function() wm.helper("smart-resize.sh", "shrink", "50", "uncle") end)
kbd.bind(cmd_alt_ctrl, "-", function() wm.helper("smart-resize.sh", "grow", "50", "uncle") end)
