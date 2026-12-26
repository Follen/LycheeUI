return function(addon,ns,prefix,overrides)
 prefix=prefix or ""
 local xml=assert(io.open(prefix.."embeds.xml","rb"))
 local source=xml:read("*a")
 xml:close()
 for file in source:gmatch('<Script file="([^"]+)"') do
  local name=file:match("([^/\\]+)%.lua$")
  local override=overrides and overrides[name]
  local chunk=type(override)=="function" and override or assert(loadfile(override or prefix..file))
  chunk(addon,ns)
 end
 return ns.LycheeUI
end
