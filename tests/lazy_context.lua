local S=dofile("tests/stubs.lua");S.Install()
local ns={}
local L=dofile("tests/load.lua")("Host",ns)
local count=#S.nodes
local a=L:CreateContext({addon="One"})
local b=L:CreateContext({addon="Two",liveColors=true})
local c=L:CreateContext({addon="Three",liveColors=true})
local function cold(ui)
 for _,k in ipairs({"Motion","Theme","layouts","elements","nativeControls","OpenMenu","recipes"}) do assert(rawget(ui,k)==nil,k) end
 assert(not rawget(ui.C,"Button") and not rawget(ui.C,"Style"))
end
cold(a);cold(b)
a:Hide();a:Resume();a:SetFont("Other",1.1);cold(a)
assert(not a:GetMenu() and not a:IsMenuOpen())
assert(a:GetToken("media"):find("One") and b:GetToken("media"):find("Two"))
assert(b:GetToken("text")~=c:GetToken("text") and b:GetToken("text")~=a:GetToken("text"))
b:SetColors({primary={.2,.4,.6}})
assert(b:GetToken("primary")[1]==.2 and a:GetToken("primary")[1]~=.2 and c:GetToken("primary")[1]~=.2)
assert(c:GetToken("brand500")~=a:GetToken("brand500"))
cold(b)
assert(#S.nodes==count)
for _,ui in ipairs({a,b,c}) do
 local t=ui.Theme
 for key in pairs(L.Theme) do assert(rawget(t,key)~=nil,key) end
 assert(t==ui.Theme and ui:GetToken("text")==t.text)
end
assert(rawget(L,"SpriteIds")==nil and rawget(L,"Utilities")==nil)
local base=L:GetSpriteInfo("mono-confirm")
assert(base=="symbols.tga" and not L:GetSpriteInfo("mono-mono-confirm"))
local ui=a
local v=ui.C.Button(UIParent,"Go",120,nil,{classes="w-160 h-40 rounded-md label-content"})
assert(v:GetWidth()==160 and rawget(L,"Utilities")==nil)
assert(rawget(ui.C,"Row")==nil and rawget(ui.C,"NativeButton")==nil)
local catalog=L:GetUtilityCatalog()
assert(catalog.static["w-16"].width==16 and L.Utilities["alpha-50"].alpha==.5)
local n=0
for k,id in pairs(L.SpriteIds) do assert(L:GetSpriteInfo(k));n=n+1 end
assert(n==256 and L.SpriteIds["mono-confirm"]==L.SpriteIds.confirm+128)
local calls=0
local pack=setmetatable({},{__index=function(_,k) if k~="act" then return nil end;calls=calls+1;return {base={root={width=10}}} end})
L:RegisterCompiledStyles("Overrides",L.StyleABI,pack,{act="w-10"})
local other=L:CreateContext({addon="Overrides",utilities={act="w-15"}})
local obj=CreateFrame("Frame",nil,UIParent)
other.C.Classes(obj,"act")
assert(calls==0 and obj:GetWidth()==15)
print("Cold contexts, complete catalogs, private palettes and lazy override rejection passed")
