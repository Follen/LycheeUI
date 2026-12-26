-- Only for offline regression experiments run at the root of the Git checkout.
-- Read the frozen baseline from Git, never from a consumer addon's installed files.
local function read(path)
    local pipe = assert(io.popen("git show f77b5b7:" .. path, "r"))
    local data = pipe:read("*a")
    pipe:close()
    assert(#data > 0, "Missing baseline f77b5b7:" .. path)
    return data
end
local ns = {}
local saved = _G.LycheeUI
_G.LycheeUI = nil
for file in read("embeds.xml"):gmatch('<Script file="([^"]+)"') do
    assert(loadstring(read(file), "@"..file))("Baseline", ns)
end
_G.LycheeUI = saved
assert(ns.LycheeUI.version == 10002)
return ns.LycheeUI
