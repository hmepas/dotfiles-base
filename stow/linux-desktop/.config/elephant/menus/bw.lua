Name = "bw"
NamePretty = "Bitwarden"
Icon = "com.bitwarden.desktop"
HideFromProviderlist = true
History = false
Cache = false -- Elephant's built-in cache would run at startup, before unlock.

-- Without %VALUE% Elephant pipes the UUID and window address to stdin. Neither the
-- query nor anything from the vault is interpolated into a shell command.
local helper = 'python3 "${XDG_CONFIG_HOME:-$HOME/.config}/walker/scripts/bw.py" '
local actions = {
    password = helper .. "password",
    username = helper .. "username",
    totp = helper .. "totp",
    fields = helper .. "fields",
    type = helper .. "type",
    sync = helper .. "sync",
    lock = helper .. "lock",
}

local function read(command)
    local pipe = io.popen(command)
    if not pipe then return "" end
    local result = pipe:read("*a")
    pipe:close()
    return result or ""
end

function GetEntries(query)
    -- Never prompt on a keystroke. Keep the unlock action visible even if
    -- the user already typed a search after the prefix.
    if read("rbw unlocked 2>/dev/null && printf ok") ~= "ok" then
        setState({})
        return { {
            Text = "Bitwarden · разблокировать",
            Subtext = "Enter → системный диалог pinentry",
            Keywords = { query },
            Actions = { unlock = helper .. "unlock" },
        } }
    end

    -- Reuse only sanitized search metadata while typing, in memory. An
    -- empty query refreshes it on the next visit (including after rbw sync).
    local cached = state()
    local rows = cached[2]
    if query == "" or not rows or os.time() - tonumber(cached[1]) >= 15 then
        rows = read(helper .. "list")
        setState({ tostring(os.time()), rows })
    end
    local entries = jsonDecode(rows)
    if not entries or #entries == 0 then
        setState({})
        return { {
            Text = entries and "В Bitwarden нет логинов" or "Ошибка чтения Bitwarden",
            Subtext = "Enter → синхронизировать хранилище",
            Keywords = { query },
            Actions = { retry = helper .. "sync" },
        } }
    end
    for _, entry in ipairs(entries) do
        entry.Actions = actions
    end
    return entries
end
