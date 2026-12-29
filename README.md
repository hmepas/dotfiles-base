# hmepas / dotfiles-base

Base dotfiles needed everywhere: Mac, Linux (desktop and remote SSH).
Context/platform-specific dotfiles are in other repos.
Neovim has its own repo as well.

## Design

- **GNU Stow** for symlinks. No profile autodetection.
- **Shell modules** (`.zshrc.local/*.zsh`) are distributed across stow packages and automatically collected into a single directory in `~` via stow-folding.
- **Secrets — never in the repo.** `.gitignore` + `gitleaks` + pre-commit hook. Automation via Bitwarden is a separate iteration.

---

## Installation

### Base (required everywhere)

```bash
# 1. brew + stow
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
brew install stow gitleaks git

# 2. Clone
git clone https://github.com/hmepas/dotfiles-base.git
cd dotfiles-base

# 3. Packages (Mac: the obi tap must be trusted before bundle)
brew tap hmepas/formulae && brew trust --tap hmepas/formulae
brew bundle --file=packages/Brewfile

# 4. Base symlinking
stow -t ~ -d stow shell term git bin-common

# `bin-common` also installs `~/bin/btw` (requires Node.js and Pi).
# It is safe to leave stowed on SSH hosts where it is not used.

# 5. Shared agent skills (Claude, Codex, Pi)
./scripts/setup-agent-skills.sh

# 6. TPM for tmux plugins
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
# Inside tmux: prefix + I
```

`setup-agent-skills.sh` stows the personal `xlsx` and `zk` skills from this
repository into `~/.agents/skills` and links them into Claude. Pi and Codex
read the shared directory directly. For xlsx dependencies:

```bash
poetry -C "$HOME/.agents/skills/xlsx/scripts" install
```

On every host using the `claude` package, also install `pi` and `agent-skills`,
including Macs, Linux desktops, and headless hosts. Use `--no-folding` so
application state stays outside this repository:

```bash
stow --no-folding -t ~ -d stow claude pi
./scripts/setup-agent-skills.sh
for ext in ask-user background-terminals file-search subagents keenable; do
  npm --prefix "stow/pi/.pi/agent/extensions/$ext" ci --omit=dev --ignore-scripts || break
done
```

Pi gets `ask-user`, `background-terminals`, `file-search`, `subagents`, and
prompt templates (`/coding`, `/nc`, `/wt`, `/ocr`, `/rnd`). In the editor,
template names at the start of a line expand on send. Use `Alt+E` to preview
and edit them first. The zk skill uses `~/zk`.
Existing installations: compare and back up conflicting files before stowing.
See [Pi setup and current settings](docs/pi.md) for migration and the remaining
Mac/Linux differences.

### Pi: Keenable extension (optional)

Included in the `pi` package stowed above; install its dependencies:

```bash
npm ci --prefix ~/.pi/agent/extensions/keenable
```

Run `/reload` in Pi. See the [extension README](stow/pi/.pi/agent/extensions/keenable/README.md) for credentials and the `web-tools` prerequisite for fetch.

### Any GUI host (Mac or Linux desktop)

Adds cross-platform GUI terminal configs (WezTerm, Ghostty) and zsh key
bindings for the sequences they send (`.zshrc.local/keybinding.zsh`).
Skip on headless / remote-SSH hosts.

```bash
stow -t ~ -d stow term-gui
```

Ghostty config is split: `term-gui` ships the shared `~/.config/ghostty/config`,
which optionally includes `macos.conf` (from `macos-common`) and `linux.conf`
(from `linux-desktop`). Without an OS package Ghostty still works with the
shared part only.

Ghostty renders Cyrillic with a bold Hack face so latin `c` and cyrillic `с` never
look alike (iTerm2 did this via "Non-ASCII font"). Ghostty matches fonts by family
name only, so the bold face has to exist as its own family. Generate it once per Mac
(needs the `font-hack-nerd-font` cask and `uv`; writes `~/Library/Fonts/HackNFMBold-Regular.ttf`):

```bash
./scripts/make-hack-nfm-bold-family.py
```

### Any Mac

```bash
defaults write -g NSWindowShouldDragOnGesture -bool true # to move windows with ctrl-cmd
stow --no-folding -t ~ -d stow macos-common
stow -t ~ -d stow hammerspoon macos-obi
./scripts/install-macos-tools.sh # build /Applications/NvimOpen.app and ~/bin/pih
```

Window management is obi-wm (bar + tiling WM, no yabai, SIP stays on), same setup on
personal and work Macs. `brew bundle` installs it from the trusted `hmepas/formulae` tap
(base step 3).
`macos-obi` provides `~/.config/obi/config.toml` and the hotkey helper scripts in
`~/.config/obi/scripts/`; Hammerspoon calls the obi binary directly (no `yabai` symlink needed).

```bash
brew services start obi
```

- grant Accessibility to `obi.app` (and Location, for the wifi widget name);
- System Settings → Desktop & Dock → "Displays have separate Spaces" on;
- menu bar set to auto-hide (obi draws in the strip it leaves free);
- Hammerspoon setup: [its README](stow/hammerspoon/.hammerspoon/README.md).

Existing Macs after the `macos-obi-scripts` → `macos-obi` rename:
`stow -D -t ~ -d stow macos-obi-scripts` before pulling (or `rm ~/.config/obi/scripts`
after), back up a local `~/.config/obi/config.toml` and remove it, then
`stow -t ~ -d stow macos-obi`.
AppleScripts moved from `macos-common` (`~/.config/skhd/applescripts`) to `hammerspoon`:
`rm -r ~/.config/skhd` (only stow links there) and re-stow `macos-common`.

`macos-common` also installs Pi's `mac-paste-image.ts`. If you already have a
local copy, see [Pi migration](docs/pi.md#установка-и-обновление) before stowing.

Existing Macs after the Ghostty split: `stow -R --no-folding -t ~ -d stow term-gui macos-common`
(adds `~/.config/ghostty/macos.conf`; without it Ghostty loses the Mac bits).
`start-colima` moved from `bin-common` to `macos-common` as `colima-start`:
after pull remove the dangling link (`rm ~/bin/start-colima`) and re-stow.
`keybinding.zsh` moved from `macos-common` to `term-gui`: likewise
`rm ~/.zshrc.local/keybinding.zsh` before re-stowing.

`colima-start` exists per OS (Mac: `macos-common`, Linux desktop: `linux-desktop`),
SSH hosts get none.

### Personal Mac (on top of base)

```bash
brew bundle --file=packages/Brewfile.personal
./scripts/set-iina-defaults.sh # set IINA as the default video player
stow -t ~ -d stow macos-personal
```

`set-iina-defaults.sh` changes video file associations for the current user.
Run it manually after installing IINA and duti; it does not run at shell startup.
It also assigns `.ts` files to IINA, including TypeScript files with that extension.

### Work Mac (on top of base)

```bash
brew bundle --file=packages/Brewfile.work
```

### Arch Linux (base, any host incl. SSH)

```bash
sed 's/#.*//' packages/arch/pkglist.txt | xargs sudo pacman -S --needed
stow -t ~ -d stow shell term git bin-common
```

### Linux desktop — Arch + Hyprland (on top of Arch base + term-gui)

Skip on headless / remote-SSH hosts. Shares `shell`, `term`, `git`,
`bin-common` with SSH Linuxes, so anything desktop-only (Wayland, Bitwarden
agent, linuxbrew, GUI) goes to `linux-desktop`, never to base packages.

```bash
# Packages
sed 's/#.*//' packages/arch/pkglist.desktop.txt     | xargs sudo pacman -S --needed
sed 's/#.*//' packages/arch/pkglist.desktop.aur.txt | xargs paru -S --needed
sed 's/#.*//' packages/flatpak.linux-desktop.txt    | xargs flatpak install -y flathub
brew bundle --file=packages/Brewfile.linux-desktop   # linuxbrew, optional

# Dotfiles. --no-folding: apps write extra files into their config dirs,
# keep those out of the repo.
stow -t ~ -d stow term-gui
stow --no-folding -t ~ -d stow linux-desktop

# Post-steps
systemctl --user daemon-reload
systemctl --user enable --now elephant.service          # walker backend
systemctl --user enable --now snappy-switcher.service   # Super+Tab, restart on monitor loss
./scripts/set-mpv-defaults.sh                    # mpv for all video/*
git clone https://github.com/familyfriendlymikey/mpv-cut ~/.config/mpv/scripts/mpv-cut
```

Don't run `gh auth setup-git` (it writes into the stowed `~/.gitconfig`, i.e.
into this repo). Put the helper into `~/.gitconfig-local` instead:

```ini
[credential "https://github.com"]
	helper =
	helper = !/usr/bin/gh auth git-credential
```

Install the [system keyd config](system/linux-desktop/README.md) together with
Hyprland: it swaps **left** Win/Alt to give `Ctrl | Alt (Option) | Super (Command) | Space`.
See the [shortcut table](stow/linux-desktop/.config/hypr/README.md#keyboard) and
[SDDM setup](system/linux-desktop/README.md#sddm--wayland-greeter-on-labwc-session-hyprland-uwsm).

#### Bitwarden in Walker

`Ctrl+Space` → `bw ` (including the space) searches login names, usernames,
folders and hosts. `rbw` is separate from Bitwarden Desktop: on a fresh machine
run `rbw config set email <email>`, `rbw register` (official cloud), then
`rbw unlock` and `rbw sync`. Keep the account config out of Git. When locked,
press Enter in Walker and unlock through pinentry, never the search box.

| Key | Action |
|---|---|
| Enter / Shift+Enter / Ctrl+Enter | Copy password / username / current TOTP |
| Ctrl+O | Pick a field by label (including custom fields, URLs and notes); Enter copies it |
| Ctrl+P | Type password without clipboard or Return; check the target first |
| Ctrl+S / Ctrl+L | Sync / lock `rbw` (not Desktop) |

Copies are marked sensitive for cliphist and Elephant and expire after 20 s
unless replaced. Other apps can still read the clipboard. Typing checks the
Hyprland window, **not** the focused field or site; prefer Bitwarden's
origin-aware browser autofill on the web.

Stale passwords or a missing `access_token` on `rbw sync`?
See [rbw session recovery with backup and rollback](docs/rbw.md).

When upgrading an existing desktop, install `rbw`, repeat the `linux-desktop`
Stow command above, then restart `elephant.service` and relaunch Walker (or
log out and back in). Leave the built-in Elephant `bitwarden` provider disabled:
the `menus:bw` menu unlocks on demand.

#### What lives where

| Thing | Where |
|---|---|
| Hyprland (`~/.config/hypr`: Lua config, cheatsheet scripts; its own README) | `stow/linux-desktop/.config/hypr` |
| Neovim | `dotfiles-nvim` repo |
| waybar, walker + elephant, rofi, swaync, snappy-switcher, yazi, fontconfig, portals | `stow/linux-desktop/.config` |
| Ghostty Linux overlay (`linux.conf`, `ctrl-ru.conf` Ctrl+cyrillic fix) | `stow/linux-desktop/.config/ghostty` |
| `~/bin`: screenshot-edit (hyprshot → satty), lvsk-calendar-popup (waybar clock), watch-pb, find_cp, smart-mpv | `stow/linux-desktop/bin` |
| zsh: linuxbrew, fnm, Bitwarden SSH agent | `stow/linux-desktop/.zshrc.local` |

**Principles (not stored as files)**

- Theming: dark everywhere, Catppuccin Mocha. GTK via `nwg-look`
  (`catppuccin-mocha-lavender-standard+default`, Adwaita icons/cursor, Adwaita
  Sans 11, hintslight + rgb); it writes gtk-3/4 `settings.ini`, `.gtkrc-2.0`,
  `xsettingsd.conf` itself. Qt via `qt6ct`: Fusion + `darker` palette +
  `fusion-fixes.qss`, Papirus-Dark icons, Roboto 9 / Hack Nerd Font Mono 9,
  native dialogs through `xdgdesktopportal`.
- Fonts: Hack Nerd Font Mono for terminals, Symbols Nerd Font as fallback.
- SSH agent on desktop = Bitwarden (flatpak); base `.zshrc` never sets
  `SSH_AUTH_SOCK`, so SSH hosts keep the forwarded agent.
- Steam games run on Proton-GE (`proton-ge-custom-bin`); per-game launch
  options/HDR notes: `stow/linux-desktop/.config/hypr/GAMERUN.md`.
- Generated or app-owned files are not stored: `mimeapps.list` (use
  `set-mpv-defaults.sh`), `btop.conf`, superfile themes, elephant docs,
  `brew services` units, completion dumps.
- Machine-specific stuff (audio device tuning, GPU, VPN, local LLM scripts,
  games) stays out of this repo.

### Secrets

See `SECRETS.md` (to be created as part of BW.md PRD). In the first iteration — manually place keys in `~`, mode `600`.

---

## Update

```bash
cd dotfiles-base
git pull
./scripts/stow-sync
```

Existing links reflect edits immediately. `stow-sync` (Python 3) detects packages
with at least one matching file or directory link in `$HOME`, previews both
folding modes, then asks before applying. Use `./scripts/stow-sync -n` for
preview only. It doesn't remove stale links or install unlinked packages.

## Unstow

```bash
stow -D -t ~ -d stow <package>
```

## Risk-free testing

```bash
stow -n -v -t ~ -d stow shell   # dry-run, shows what will be symlinked
```

---

## Structure

| Path | Description |
|---|---|
| `packages/Brewfile` | Common for any Mac |
| `packages/Brewfile.personal` | Personal Mac |
| `packages/Brewfile.work` | Work Mac |
| `packages/arch/` | Arch Linux — pacman + paru |
| `stow/claude/` | Shared Claude instructions, any agent host |
| `stow/pi/` | Shared Pi extensions (incl. optional Keenable search/fetch) and prompt templates, same hosts as Claude |
| `stow/agent-skills/` | Personal zk and xlsx skills shared by agents |
| `docs/pi.md` | Pi setup, Mac settings snapshot, remaining Linux convergence |
| `docs/rbw.md` | Bitwarden CLI sync diagnostics and session recovery for Walker |
| `stow/shell/` | `.zshrc`, `.profile`, common zsh modules |
| `stow/term/` | `.tmux.conf`, `starship.toml`, `tuios/config.toml` |
| `stow/term-gui/` | Cross-platform GUI terminals (WezTerm, Ghostty) — any Mac or Linux desktop |
| `stow/linux-desktop/` | Linux-only desktop utilities, including `smart-mpv`; skip on SSH/headless hosts |
| `stow/git/` | `.gitconfig`, global `git/ignore` |
| `stow/bin-common/` | Cross-platform scripts, including the Pi-powered `btw` helper |
| `stow/macos-common/` | Any Mac: macfeh, pgcli, neovide, mac-only bin scripts and Pi clipboard extension |
| `stow/macos-personal/` | Personal Mac: yc, gemini, ass aliases |
| `stow/macos-obi/` | obi-wm config and hotkey helper scripts → `~/.config/obi/`. Any Mac |
| `stow/hammerspoon/` | Hammerspoon config for obi-wm and its AppleScripts (alt-d notifications, alt-i menu), see its README |
| `stow/linux/` | Arch (coming later) |
| `tools/macos/` | Compiled macOS Swift tools (`NvimOpen.app`, `pih`), installed via `scripts/install-macos-tools.sh` |
| `scripts/` | helper utilities |
| `.gitleaks.toml` | secret scanner rules |
| `.pre-commit-config.yaml` | pre-commit hooks |
