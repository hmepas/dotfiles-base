-- Window management (obi-wm): focus, warp, swap, resize, float, layouts.

local kbd   = require("modules.keybind")
local wm    = require("modules.wm")

local alt        = kbd.alt
local alt_shift  = kbd.alt_shift
local hyper      = kbd.hyper
local cmd_alt_ctrl = kbd.cmd_alt_ctrl

kbd.setGroup("Windows")

-- Close focused window via obi (phantom windows only visible through
-- tiling + border, where cmd-w has nothing to grab onto). Physically fn+c:
-- Karabiner maps fn to hyper on this host.
kbd.bind(hyper, "c", "Close window", function() wm.cmd({ "window", "--close" }) end)

-- Float / split
kbd.bind(hyper, "f", "Toggle float", function() wm.cmd({ "window", "--toggle", "float" }) end)
kbd.bind(cmd_alt_ctrl, "s", "Toggle split", function() wm.cmd({ "window", "--toggle", "split" }) end)

-- Float at 4:3 in the centre of the display; a floating window goes back to tiling.
-- Took over from super-c, which is free now. Physically fn+space.
kbd.bind(hyper, "space", "Float + center (4:3) / tile back", function() wm.cmd({ "window", "--toggle", "float-center" }) end)

-- alt - h j k l: moved to Karabiner (send_user_command to obi), so other apps
-- can't intercept them. Cheatsheet entry only.
kbd.register(alt, "h j k l", "Focus window (→ display)")

-- alt - n / p: moved to Karabiner (send_user_command to obi), so other apps
-- can't intercept them. Cheatsheet entry only.
kbd.register(alt, "n / p", "Cycle space windows")

-- Warp (move into split)
kbd.register(alt_shift, "h j k l", "Warp window into split")
kbd.bind(alt_shift, "h", function() wm.cmd({ "window", "--warp", "west" }) end)
kbd.bind(alt_shift, "l", function() wm.cmd({ "window", "--warp", "east" }) end)
kbd.bind(alt_shift, "k", function() wm.cmd({ "window", "--warp", "north" }) end)
kbd.bind(alt_shift, "j", function() wm.cmd({ "window", "--warp", "south" }) end)

-- hyper - h j k l: moved to Karabiner. Cheatsheet entry only.
kbd.register(hyper, "h j k l", "Swap window (move if floating)")

-- Move window to display
kbd.bind(alt_shift, "w", "Move window to display 2", function() wm.cmd({ "window", "--display", "2", "--focus" }) end)
kbd.bind(alt_shift, "s", "Move window to display 1", function() wm.cmd({ "window", "--display", "1", "--focus" }) end)

-- Layouts
-- alt - ,: moved to Karabiner. Cheatsheet entry only.
kbd.register(alt, ",", "Rotate space / bsp layout")
kbd.bind(alt, "/", "Stack layout", function() wm.cmd({ "space", "--layout", "stack" }) end)
kbd.bind(alt, "space", "Float layout", function() wm.cmd({ "space", "--layout", "float" }) end)

-- Fullscreen
kbd.bind(alt_shift, "f", "Zoom fullscreen", function() wm.cmd({ "window", "--toggle", "zoom-fullscreen" }) end)
kbd.bind(hyper, "return", "Native fullscreen", function() wm.cmd({ "window", "--toggle", "native-fullscreen" }) end)

-- Smart resize
kbd.register(hyper, "= / -", "Resize grow / shrink")
kbd.bind(hyper, "=", function() wm.cmd({ "window", "--resize", "grow:50" }) end)
kbd.bind(hyper, "-", function() wm.cmd({ "window", "--resize", "shrink:50" }) end)

-- Resize perpendicular (uncle)
kbd.register(cmd_alt_ctrl, "= / -", "Resize perpendicular (uncle)")
kbd.bind(cmd_alt_ctrl, "=", function() wm.cmd({ "window", "uncle", "--resize", "shrink:50" }) end)
kbd.bind(cmd_alt_ctrl, "-", function() wm.cmd({ "window", "uncle", "--resize", "grow:50" }) end)
