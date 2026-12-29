# Linux desktop: system-level setup (`/etc`, `/usr/local`)

Not stowed — stow only manages `~`. Apply these root-owned pieces with `sudo`.

## keyd — Option and Command

Install [keyd/default.conf](keyd/default.conf) **together with** the
[Hyprland bindings](../../stow/linux-desktop/.config/hypr/README.md#keyboard).
Keep the keyboard in PC mode. `keyd` swaps only Left Win and Left Alt, on all
matched keyboards, including in games and outside Hyprland. Don't also enable
an XKB `altwin` swap or `hid_apple.swap_opt_cmd`.

Run from the repository root (back up any existing local config first):

```bash
keyd check system/linux-desktop/keyd/default.conf &&
  sudo install -Dm644 system/linux-desktop/keyd/default.conf /etc/keyd/default.conf &&
  sudo systemctl enable keyd && sudo systemctl restart keyd
# Inside an existing Hyprland session:
hyprctl reload config-only
hyprctl configerrors
```

After editing, use `sudo systemctl restart keyd`, **not** `sudo keyd reload`.
On Arch's keyd 2.6.0 a successful hot reload can be followed by a delayed
[crash](https://github.com/rvaiya/keyd/issues/1320). If Option and Command
suddenly seem reversed, check `systemctl is-active keyd` and look for
`keyd-virtual-keyboard` in `hyprctl devices` before changing the WM bindings.

- Use modifier **layers**, not plain key aliases: Command (Super) + C/V/X
  emits Ctrl+Insert / Shift+Insert / Shift+Delete, not Ctrl+C in a terminal.
  Ghostty's Linux overlay maps Shift+Insert to the regular clipboard. Other
  clients must support the corresponding shortcuts.
- Option+Command+C passes through to Hyprland for clipboard history.
- Option+Shift+minus emits AltGr+minus for `—` via XKB `misc:typo`.
  Right Alt stays AltGr. Caps Lock is Hyper (Mod3) in Hyprland.

After an upgrade, reload Ghostty (`Ctrl+Shift+,`) for Command+1…9 tabs.
When rolling back, restore both configs, restart keyd and reload Hyprland.

## SDDM — Wayland greeter on labwc, session `hyprland-uwsm`

Principles:

- Greeter runs on Wayland (labwc as compositor), not X11.
- Login session: **Hyprland (uwsm)**. uwsm sources `~/.profile` with `sh`
  at login — keep `~/.profile` POSIX and never let it fail.
- Multi-monitor: the greeter shows only on the main monitor. The secondary
  output is switched off by EDID serial (its `DP-*` name changes between boots).
- Theme: `sddm-astronaut-theme` (AUR) as a base, no avatars.

`/etc/sddm.conf.d/10-wayland.conf`:

```ini
[General]
DisplayServer=wayland

[Wayland]
CompositorCommand=/usr/local/bin/sddm-labwc
```

`/etc/sddm.conf.d/theme.conf`:

```ini
[Theme]
Current=sddm-astronaut-theme

[Users]
# no avatars
DisableAvatarsThreshold=2
# cursor on the password input
RememberLastUser=true
```

`/etc/sddm.conf.d/nvidia.conf` (only with an NVIDIA GPU; no virtual keyboard /
software render):

```ini
[General]
InputMethod=
```

`/usr/local/bin/sddm-labwc` (wrapper: SDDM 0.21 drops arguments from
`CompositorCommand`):

```sh
#!/bin/sh
exec /usr/bin/labwc -s /usr/local/bin/sddm-single-output
```

`/usr/local/bin/sddm-single-output` (only with a secondary monitor; put its
EDID serial from `wlr-randr` in place of `<SERIAL>`):

```sh
#!/bin/sh
# Disable the secondary output in the SDDM/labwc greeter, resolved by EDID serial.
log=/tmp/sddm-single-output.log
: > "$log"
attempt=0
while [ "$attempt" -lt 50 ]; do
    state="$(/usr/bin/wlr-randr 2>>"$log")"
    secondary="$(printf '%s\n' "$state" | awk '/^[^ ]/{name=$1} /Serial: <SERIAL>/{print name; exit}')"
    if [ -n "$secondary" ]; then
        echo "disabling $secondary" >> "$log"
        /usr/bin/wlr-randr --output "$secondary" --off >>"$log" 2>&1
        exit $?
    fi
    attempt=$((attempt + 1))
    sleep 0.1
done
echo 'secondary output not found' >> "$log"
exit 0
```

On the current box a fork `sddm-astronaut-single` additionally hides the UI on
all but the main output (fallback if the script loses the race).

```bash
sudo chmod +x /usr/local/bin/sddm-labwc /usr/local/bin/sddm-single-output
sudo systemctl enable sddm
```

## Apple keyboard

`/etc/modprobe.d/hid_apple.conf` — F1..F12 by default, media keys via Fn:

```
options hid_apple fnmode=2
```

## Deliberately out of scope

Machine-specific, redo per hardware (an agent can tune them on the spot):

- Audio device tuning: PipeWire rnnoise filter, WirePlumber per-device rules,
  udev rules disabling onboard audio, USB headset revive service.
- GPU driver / `modprobe.d/nvidia.conf`, fan control, microcode.
- VPN / transparent proxy (sing-box, nftables, tproxy routing) — separate subsystem.
