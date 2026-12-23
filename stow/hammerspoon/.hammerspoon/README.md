# Deploying Hammerspoon config

```sh
brew install --cask hammerspoon # install hammerspoon itself
stow -t ~ -d stow hammerspoon
```

Window management is obi-wm (bar + tiling WM in one app, no yabai, SIP on). Hotkeys call its
CLI directly: `/opt/homebrew/opt/obi/obi.app/Contents/MacOS/obi -m <yabai-style command>`. Spaces are
addressed by label as `label:<name>` (labels `1`..`9`, `C`, `M`, `V`, `T`, `G`, `B`, `16`;
a bare number would be a Mission Control index). The hotkey helper scripts and obi config come from
the `macos-obi` stow package (`~/.config/obi/scripts`, `~/.config/obi/config.toml`).

# Setup
1. Open Hammerspoon - grant Accessibility access.
2. Menu Hammerspoon -> Install Command Line Tool (provides the `hs` CLI).
3. Menu Hammerspoon -> Preferences -> Launch on Login [check].
4. obi-wm installed (see the main README, "Any Mac") with Accessibility granted.

# Modules

| File                             | Description                              |
|----------------------------------|------------------------------------------|
| `init.lua`                       | main                                     |
| `config.lua`                     | paths (obi binary, helper scripts, AppleScripts, mode badge file) |
| `modules/keybind.lua`            | `hs.hotkey.bind` wrapper + disableAll    |
| `modules/wm.lua`                 | obi-wm calls, helper scripts, mode badge |
| `modules/system.lua`             | block cmd-h/m, AppleScripts (alt-d/i)    |
| `modules/secure_input_watch.lua` | alert while Secure Input blocks hotkeys  |
| `modules/input_sources.lua`      | cmd-space EN/RU, ctrl-cmd-c Chinese      |
| `modules/apps.lua`               | alt-o/w/g/s/r/f                          |
| `modules/calendar.lua`           | hold alt-q / alt-a then q production calendar |
| `modules/spaces.lua`             | alt-1..9 / alt-letters / alt-tab / window→space |
| `modules/windows.lua`            | focus/swap/warp/resize/float/layouts/display |
| `modules/cheatsheet.lua`         | hyper-/ hotkey overlay + mode popups (auto-generated from keybind registry) |
| `modules/mattermost_links.lua`   | `mattermost://` URL handler, rewrites upstream host to local proxy |
| `modules/modes/app_launch.lua`   | alt-a → ...                              |
| `modules/modes/service.lua`      | hyper-`;` mode (all keys off)            |
| `modules/media_keys.lua`         | hyper+Fxx → media keys (opt-in, not loaded) |
| `assets/calendar.html`           | calendar page, days off per year in `DATA` |
| `applescripts/`                  | notifications / menu / menu autohide, run by `system.lua` |

# Update
`git pull + hs -c 'hs.reload()'`
