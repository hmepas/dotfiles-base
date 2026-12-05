-- Space focus and window-to-space movement (obi-wm).
--
-- Spaces carry labels 1..9, C, M, V, T, G, B, 16 (see ~/.config/obi/config.toml).
-- Hotkeys address them explicitly by label (`label:5`): a bare number would be
-- a Mission Control index, which differs from the label with two displays.

local kbd = require("modules.keybind")
local wm  = require("modules.wm")

local alt       = kbd.alt
local alt_shift = kbd.alt_shift
local L         = wm.label

kbd.setGroup("Spaces")

-- alt - 1..9: focus space N
kbd.register(alt, "1…9", "Focus space 1–9")
for i = 1, 9 do
  kbd.bind(alt, tostring(i), function()
    wm.cmd({ "space", "--focus", L(tostring(i)) })
  end)
end

-- alt - <letter>: focus named space
kbd.register(alt, "c v b m t", "Focus named space")
local namedFocus = { c = "C", v = "V", b = "B", m = "M", t = "T" }
for k, label in pairs(namedFocus) do
  kbd.bind(alt, k, function()
    wm.cmd({ "space", "--focus", L(label) })
  end)
end

-- alt - tab: focus recent space
kbd.bind(alt, "tab", "Focus recent space", function()
  wm.cmd({ "space", "--focus", "recent" })
end)

-- alt - backtick (` / §±): focus recent display
kbd.bind(alt, "`", "Focus recent display", function()
  wm.cmd({ "display", "--focus", "recent" })
end)

-- alt + shift - 1..9: move window to space N
kbd.register(alt_shift, "1…9", "Move window to space 1–9")
for i = 1, 9 do
  kbd.bind(alt_shift, tostring(i), function()
    wm.cmd({ "window", "--space", L(tostring(i)) })
  end)
end

-- alt + shift - <letter>: move window to named space.
-- 'p' intentionally omitted — collides with alt+shift-p (cycle prev) in windows.lua.
kbd.register(alt_shift, "c v g t b m", "Move window to named space")
local namedMove = {
  c = "C", v = "V", g = "G",
  t = "T", b = "B", m = "M",
}
for k, label in pairs(namedMove) do
  kbd.bind(alt_shift, k, function()
    wm.cmd({ "window", "--space", L(label) })
  end)
end

-- alt + shift - o: send window back to 16 (Bitwarden/Obsidian home)
kbd.bind(alt_shift, "o", "Move window to space 16", function()
  wm.cmd({ "window", "--space", L("16") })
end)
