Name = "agent-agy"
NamePretty = "Antigravity"
Icon = "utilities-terminal"
Action = "lua:Run"
HideFromProviderlist = true

function GetEntries(query)
    return { { Text = "Antigravity: " .. query } }
end

function Run(value, args, query)
    local quoted = "'" .. query:gsub("'", "'\\''") .. "'"
    os.execute("agent-launch agy " .. quoted .. " >/dev/null 2>&1 &")
end
