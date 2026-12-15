# Bitwarden in Walker: recovering an `rbw` session

`Ctrl+Space` → `bw ` searches **the local `rbw` cache**, not Bitwarden Desktop.
The two clients use separate sessions. If search works but recent logins are
missing or passwords are out of date, check sync from a terminal first:

```bash
rbw sync && echo 'Sync successful'
```

If sync succeeds, reopen Walker and type `bw ` (including the trailing space).
An empty query reloads the list. No need to restart Walker. If the network or
server is down, restore connectivity and retry before resetting the session.

## `rbw sync` fails with `missing field access_token`

Example from `rbw` 1.15.0:

```text
rbw sync: failed to sync database from server: failed to parse JSON: missing field `access_token` at line 1 column 25
```

This is a [known session refresh issue](https://github.com/doy/rbw/issues/32).
`rbw unlocked` only checks whether the local vault is unlocked. With an existing
cache, `rbw login` may skip authentication. To force a fresh login, move the
old cache aside first.

**Before you start:** make sure you can access your master password and second
factor without relying on `rbw`. Close Walker and avoid running other `rbw`
commands during recovery. Don't run `rbw purge`: the procedure below keeps the
old cache so you can roll back.

Paste the entire block into a terminal (Arch Linux, Bash or Zsh, default `rbw`
profile). Enter your master password and 2FA code only in the pinentry dialog.
This leaves your configuration, device registration, Bitwarden Desktop and
cloud vault intact.

```bash
(
  set -eu
  umask 077
  if [ -n "${RBW_PROFILE:-}" ]; then
    echo 'Aborting: a non-default rbw profile is active.' >&2
    exit 1
  fi
  cd "${XDG_CACHE_HOME:-$HOME/.cache}"
  if [ ! -d rbw ] || [ -L rbw ]; then
    echo 'Aborting: the rbw cache directory is missing or is a symlink.' >&2
    exit 1
  fi
  backup=$(mktemp -d "$PWD/.rbw-backup.XXXXXXXX")
  echo "Backup directory: $backup"
  rbw stop-agent
  mv -T rbw "$backup/old"

  if rbw login && rbw sync; then
    echo "Sync successful. Previous cache: $backup/old"
  else
    rbw stop-agent
    if [ -d rbw ]; then mv -T rbw "$backup/failed"; fi
    mv -T "$backup/old" rbw
    echo 'Previous cache restored. Run rbw unlock to access it.' >&2
    exit 1
  fi
)
```

- **Sync succeeded:** open `bw ` and check a recently updated login. The backup
  contains session data. Don't commit or share it. Once you've verified the
  new cache, you can delete the specific backup directory printed above.
- **Login or sync failed:** the block restores the previous cache, which may
  still be out of date. If the official Bitwarden server explicitly requires
  device registration, replace `if rbw login && rbw sync; then` with
  `if rbw register && rbw login && rbw sync; then` on the next attempt. Enter
  personal API credentials only in pinentry, never on the command line.
- **You interrupted recovery:** if the printed backup directory still contains
  `old`, stop the agent (`rbw stop-agent`), move any new `rbw` cache directory
  aside, move `old` back to its original location as `rbw`, then run `rbw unlock`.

See the [README](../README.md#bitwarden-in-walker) for initial setup and keyboard shortcuts.
