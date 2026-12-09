-- Space focus and window-to-space movement (obi-wm).
--
-- Spaces carry labels 1..9, C, M, V, T, G, B, 16 (see ~/.config/obi/config.toml).
-- Hotkeys address them explicitly by label (`label:5`): a bare number would be
-- a Mission Control index, which differs from the label with two displays.
--
-- All bindings below moved to Karabiner (send_user_command to obi), so other
-- apps can't intercept them. Only cheatsheet entries stay here.

local kbd = require("modules.keybind")

local alt       = kbd.alt
local alt_shift = kbd.alt_shift

kbd.setGroup("Spaces")

-- alt - 1..9: focus space N (Karabiner)
kbd.register(alt, "1…9", "Focus space 1–9")

-- alt - c v b m t: focus named space (Karabiner)
kbd.register(alt, "c v b m t", "Focus named space")

-- alt - tab: focus recent space (Karabiner)
kbd.register(alt, "tab", "Focus recent space")

-- alt - backtick (` / §±): focus recent display (Karabiner)
kbd.register(alt, "`", "Focus recent display")

-- alt + shift - 1..9: move window to space N (Karabiner)
kbd.register(alt_shift, "1…9", "Move window to space 1–9")

-- alt + shift - c v g t b m: move window to named space (Karabiner).
-- 'p' intentionally omitted — collides with alt+shift-p (cycle prev) in windows.lua.
kbd.register(alt_shift, "c v g t b m", "Move window to named space")

-- alt + shift - o: send window back to 16 (Bitwarden/Obsidian home) (Karabiner)
kbd.register(alt_shift, "o", "Move window to space 16")
