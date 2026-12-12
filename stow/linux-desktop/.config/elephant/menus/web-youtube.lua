Name = "web-youtube"
NamePretty = "YouTube"
Icon = "applications-internet"
Action = "lua:Run"
HideFromProviderlist = true

function GetEntries(query)
    return { { Text = "YouTube: " .. query } }
end

function Run(value, args, query)
    local encoded = query:gsub("[^%w%-%._~]", function(c) return string.format("%%%02X", c:byte()) end)
    os.execute("xdg-open 'https://www.youtube.com/results?search_query=" .. encoded .. "' >/dev/null 2>&1 &")
end
