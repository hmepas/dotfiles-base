Name = "agent-pi"
NamePretty = "Pi"
Icon = "utilities-terminal"
Action = "lua:Run"
HideFromProviderlist = true

function GetEntries(query)
    return { { Text = "Pi: " .. query } }
end

function Run(value, args, query)
    local quoted = "'" .. query:gsub("'", "'\\''") .. "'"
    os.execute("agent-launch pi " .. quoted .. " >/dev/null 2>&1 &")
end
