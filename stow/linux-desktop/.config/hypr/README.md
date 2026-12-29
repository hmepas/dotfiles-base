# Local Hyprland context

- Main config: `hyprland.lua` (Hyprland 0.56+).
- Main monitor: `HDMI-A-1`, `3840x2160@160`, scale `1.25`, position `1080x96`.
- Secondary Dell (serial `9TG463BF2MUL`): on the left, `1920x1080@60`, portrait rotated clockwise (`transform = 1`; `3` is counter-clockwise).
- The Dell's name (`DP-*`) changes between boots, so Hyprland matches it via `desc:`. The `scripts/configure_secondary.sh` script assigns it a black wallpaper dynamically.
- Waybar is on `HDMI-A-1` only; the Dell uses workspace `name:left`, while `1–10` are pinned to the main monitor.
- SDDM runs via `/usr/local/bin/sddm-labwc`: the startup script `/usr/local/bin/sddm-single-output` turns the Dell off by EDID. As a fallback, the `sddm-astronaut-single` theme hides the UI on every screen except `HDMI-A-1`. Configs: `/etc/sddm.conf.d/{10-wayland,theme}.conf` (see `system/linux-desktop/README.md` in dotfiles-base).

## Keyboard

Leave the Lofree in PC mode. Install `system/linux-desktop/keyd/default.conf`
as `/etc/keyd/default.conf` (see `system/linux-desktop/README.md`). The swap
happens once, in keyd, **before** Hyprland. Left to right:

| Physical key | Ctrl | Win / ⌥ | Alt / ⌘ | Space | Right Alt |
|---|---|---|---|---|---|
| Linux sees | Ctrl | Alt (Option) | Super (Command) | Space | AltGr |

`⌥` is the window-manager key; `⌘` is next to Space. The old shortcuts below
refer to the PC legends before the swap, the new ones to the Mac legends.

| Action | Before | Now |
|---|---|---|
| Focus / move window | Win + [Shift] + H/J/K/L | ⌥ + [Shift] + H/J/K/L |
| Swap windows / clipboard history | Win + Alt + H/J/K/L or C | ⌥ + ⌘ + H/J/K/L or C |
| Switch workspace / send window | Win + [Shift] + 1…0 or S | ⌥ + [Shift] + 1…0 or S |
| Send to Dell / main | Win + Shift + A/D | ⌥ + Shift + A/D |
| Close / float / fullscreen / split | Win + Q / F / Shift+F / comma | ⌥ + Q / F / Shift+F / comma |
| Group / next / previous | Win + G/N/P | ⌥ + G/N/P |
| Drag / resize / switch workspace | Win + left button / right button / wheel | ⌥ + left button / right button / wheel |
| Center / workspace overview | Win + Space / Tab | ⌥ + Space / Tab |
| EN ⇄ RU / switch windows | Alt + Space / Tab | ⌘ + Space / Tab |
| Ghostty / quick terminal / app menu | Win + T / Shift+T / R | ⌥ + T / Shift+T / R |
| Copy / paste / cut | Win + C/V/X | ⌘ + C/V/X |
| Line / document edges | Win + ←/→ / ↑/↓ | ⌘ + ←/→ / ↑/↓ |
| Word motion in zsh / pane focus in tuios | Alt + ←/→ / Alt + Shift + arrows | ⌥ + ←/→ / ⌥ + Shift + arrows |
| Em dash | Win + Shift + minus | ⌥ + Shift + minus |
| Yazi / Pi prompt preview | Win + E / Alt + E | ⌘ + E / ⌥ + E |
| Ghostty tabs (9 = last) | Alt + 1…9 | ⌘ + 1…9 |
| Window screenshot / OBS / agent control on / off | Win + Print / F1 / F12 / Esc | ⌥ + Print / F1 / F12 / Esc |
| tuios window mode | Alt + Esc | ⌥ + Esc (also Ctrl+A, then Esc) |

Hyprland passes ⌥+Esc through to the focused app while also revoking agent
control. In tuios, use `i` or `Enter` to return to terminal mode.

Caps Lock remains Hyper (Mod3); Ctrl+Space still opens Walker. This is not a
blanket Command→Ctrl remap. Alt shortcuts bound by Hyprland take precedence
over applications, including games. See the live cheatsheet for the full WM list.

## Keybinding cheatsheet

Descriptions live right in `hl.bind()` via the local `bind()` helper, and
`scripts/keybindings-cheatsheet.py` reads the active binds from `hyprctl binds -j`.
No separate hand-maintained list of shortcuts is needed.

- `Hyper+H` (`Caps Lock+H`) — search all shortcuts via Rofi.
- `Hyper+Shift+H` — which-key style category menu.
- `Hyper+Ctrl+H` — show/hide the visual keyboard map in imv; `Esc` or `Q` close it immediately.
- Keyboard icon in Waybar: left click — search, middle click — categories, right click — show/hide the map.

## Checking the Lua config

```sh
luac -p ~/.config/hypr/hyprland.lua
Hyprland --verify-config --config ~/.config/hypr/hyprland.lua
```

Once the session is already running on Lua:

```sh
hyprctl reload
hyprctl configerrors
```

To go back to the fallback, rename `hyprland.lua` so that no file with that exact name exists, and restart the session.
