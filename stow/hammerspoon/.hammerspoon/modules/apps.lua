-- Application launchers (obi-wm): open the app and go to its labelled space.

local kbd = require("modules.keybind")
local wm  = require("modules.wm")

local alt = kbd.alt
local alt_shift = kbd.alt_shift

local function launch(app)
  return function() hs.application.launchOrFocus(app) end
end

-- Focus the app's existing window through obi (it switches to the window's
-- space first); launchOrFocus only when there is no window.
-- Bitwarden: launchOrFocus sends a reopen event, on which Bitwarden
-- re-applies its saved window bounds. Those go stale while the window is
-- tiled, so the window jumps to another display.
-- Obsidian: launchOrFocus sometimes activates the app without ordering its
-- window front, so the Dock never switches to its space.
local function focusApp(bundleID, name)
  return function()
    -- by bundle ID: hs.application.get(name) falls back to window-title matches
    local app = hs.application.applicationsForBundleID(bundleID)[1]
    local win = app and app:mainWindow()
    if not win then
      hs.application.launchOrFocus(name)
      return
    end
    wm.cmd({ "window", "--focus", tostring(win:id()) })
  end
end

kbd.setGroup("Apps")

kbd.bind(alt, "o", "Obsidian", focusApp("md.obsidian", "Obsidian"))
kbd.bind(alt, "w", "Bitwarden", focusApp("com.bitwarden.desktop", "Bitwarden"))
kbd.bind(alt, "s", "Safari", launch("Safari"))

-- alt - r: Obsidian DAR + ctrl+d (today's daily note shortcut).
kbd.bind(alt, "r", "Obsidian daily note (DAR)", function()
  hs.execute("open 'obsidian://open?vault=zk&file=SelfTracking/1.Daily%20Notes/DAR%202026%20WB%20and%20my%20own%20projects'")
  hs.timer.doAfter(0.5, function()
    hs.eventtap.keyStroke({ "ctrl" }, "d")
  end)
end)

-- alt - g: Telegram + focus space G.
-- Telegram's main window sometimes drifts off G (shown again without a
-- window_created event, so the space rule never fires). Pull the main
-- window back to G, then focus. The invisible "Media viewer" is ignored.
-- Main window = lowest-id standard window (created first); separate chat
-- windows opened later get higher ids and stay where they are.
kbd.bind(alt, "g", "Telegram → space G", function()
  wm.query({ "query", "--windows" }, function(wins)
    local main
    for _, w in ipairs(wins or {}) do
      if w.app == "Telegram" and w.subrole == "AXStandardWindow" and (not main or w.id < main.id) then
        main = w
      end
    end
    if not main then
      hs.application.launchOrFocus("Telegram")
      wm.cmd({ "space", "--focus", wm.label("G") })
      return
    end
    local id = tostring(main.id)
    wm.seq(
      { "window", id, "--space", wm.label("G") },
      { "space", "--focus", wm.label("G") },
      { "window", "--focus", id }
    )
  end)
end)

-- alt - f: Finder toggle helper
kbd.bind(alt, "f", "Finder toggle", function() wm.helper("finder-toggle.sh") end)
