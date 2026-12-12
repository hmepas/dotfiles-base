Name = "agent-cc"
NamePretty = "Claude Code"
Icon = "utilities-terminal"
Action = "lua:Run"
HideFromProviderlist = true

function GetEntries(query)
    return { { Text = "Claude Code: " .. query } }
end

function Run(value, args, query)
    local quoted = "'" .. query:gsub("'", "'\\''") .. "'"
    os.execute("agent-launch cc " .. quoted .. " >/dev/null 2>&1 &")
end
