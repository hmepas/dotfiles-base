-- Shared paths.

local M = {}

local home = os.getenv("HOME")

-- obi-wm: status bar + window manager. Its CLI takes yabai-style `-m` commands.
M.OBI_BIN = "/opt/homebrew/opt/obi/obi.app/Contents/MacOS/obi"

-- Hotkey helper scripts (stow package macos-obi-scripts).
M.OBI_HELPERS = home .. "/.config/obi/scripts"
M.SKHD_SCRIPTS = home .. "/.config/skhd/applescripts"

-- obi mode badge file (must match mode_file in ~/.config/obi/config.toml)
M.OBI_MODE_FILE = home .. "/Library/Caches/obi/mode"

return M
