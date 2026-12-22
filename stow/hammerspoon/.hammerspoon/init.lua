-- Hammerspoon entrypoint. Load modules in order.

-- Enable CLI (`hs -c`) and AppleScript reload from outside.
require("hs.ipc")
hs.allowAppleScript(true)

require("modules.system")
require("modules.secure_input_watch")
require("modules.input_sources")
require("modules.apps")
require("modules.calendar_image")
require("modules.spaces")
require("modules.windows")
require("modules.modes.app_launch")
require("modules.modes.service")
require("modules.browser_guard")
require("modules.mattermost_links")
require("modules.cheatsheet") -- hyper-/ overlay (also loaded via modes)

-- Optional: Fn-row media handling without Karabiner. See KARABINER_REPLACEMENT.md.
-- require("modules.media_keys")

hs.alert.show("Hammerspoon loaded")
