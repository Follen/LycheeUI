-- Run against the source directory or an extracted runtime bundle.
local S=dofile("tests/stubs.lua")
S.Install()
local root=(arg[1] or ".").."/"
local xml=assert(io.open(root.."embeds.xml"))
local manifest=xml:read("*a")
xml:close()
local function embed(addon,primary)
 local ns={}
 for name in manifest:gmatch('<Script file="([^"]+)"') do
  assert(loadfile(root..name))(addon,ns)
 end
 local library=assert(ns.LycheeUI)
 return library,library:CreateContext({addon=addon,theme={primary=primary},reducedMotion=true})
end
local cold=#S.nodes
local L,a=embed("First",{.8,.1,.1,1})
local other,b=embed("Second",{.1,.7,.4,1})
assert(L==other and L==LycheeUI2 and a.C~=b.C)
assert(not L:GetSpriteInfo("scene-citadel") and not L:GetSpriteInfo("art-potion"))
assert(a:GetSpriteInfo("role-tank")=="Interface\\AddOns\\First\\Libs\\LycheeUI\\Media\\pictograms.tga")
assert(b:GetSpriteInfo("role-tank")=="Interface\\AddOns\\Second\\Libs\\LycheeUI\\Media\\pictograms.tga")
assert(rawget(a,"_spriteIds")==nil and rawget(b,"_spriteIds")==nil)
local path="Interface\\AddOns\\First\\Media\\Actions.tga"
local rects={off={0,0,32,32},on={32,0,32,32},wide={8,40,112,24}}
a:RegisterAtlas(path,128,64,rects)
rects.wide[1]=0
assert(not b:GetSpriteInfo("on") and not L:GetSpriteInfo("on"))
b:RegisterAtlas(12345,64,32,{on={0,0,64,32}},true)
a:RegisterAtlas(54321,32,32,{extra={0,0,32,32}})
local file,left,right,top,bottom,mono=a:GetSpriteInfo("wide")
assert(file==path and left==8/128 and right==120/128 and top==40/64 and bottom==1 and not mono)
assert(select(6,b:GetSpriteInfo("on")) and a:GetSpriteInfo("extra")==54321)
assert(not pcall(a.RegisterAtlas,a,path,16,16,{on={0,0,16,16}}))
assert(not pcall(a.RegisterAtlas,a,path,16,16,{home={0,0,16,16}}))
assert(not pcall(a.RegisterAtlas,a,path,16,16,{partial={0,0,1,1},bad={1,2,16,16}}))
assert(not pcall(a.RegisterAtlas,a,path,0,16,{bad={0,0,1,1}}))
assert(not a:GetSpriteInfo("partial") and a:GetSpriteInfo("on")==path)
assert(#S.nodes==cold and not a.Motion.driver and not b.Motion.driver)

local calls=0
local function clicked() calls=calls+1 end
local one=a.C.Button(UIParent,"OK",100,clicked,{variant="primary"})
local two=b.C.Button(UIParent,"OK",100,clicked,{variant="primary"})
assert(one.fill.color[1]==.8 and two.fill.color[1]==.1)
one:Fire("OnEnter");one:Fire("OnMouseDown");one:Fire("OnMouseUp");one:Fire("OnClick")
assert(calls==1 and two:GetInteractionState()=="rest")
local strip=a.C.IconStrip(UIParent,2,{items={"on","role-tank"}})
assert(strip.icons[1].texture==path and strip.icons[2].texture==a:GetSpriteInfo("role-tank"))
local toggle=a.C.IconToggle(UIParent,"off","on")
assert(toggle.icon.texture.texture==path and toggle.icon.texture.texCoords[1]==0)
toggle:Fire("OnClick")
assert(toggle:GetValue() and toggle.icon.texture.texCoords[1]==.25)
local slot=b.C.IconSlot(UIParent,"on",{count=2})
assert(slot.icon.texture==12345 and slot.label:GetText()=="2")
local icon=a.C.Sprite(UIParent,"wide",112,24)
assert(icon.texture==path and icon.texCoords[1]==left and icon.texCoords[4]==bottom)
local set,uv=icon.SetTexture,icon.SetTexCoord
local writes,coords=0,0
function icon:SetTexture(...) writes=writes+1;set(self,...) end
function icon:SetTexCoord(...) coords=coords+1;uv(self,...) end
for i=1,10000 do assert(not icon:SetSprite("wide")) end
assert(writes==0 and coords==0)
assert(icon:SetSprite("on") and writes==0 and coords==1)
assert(b:SetSprite(icon,"on") and icon.texture==12345 and writes==1)
assert(icon:SetSprite("on") and icon.texture==path and writes==2)
assert(icon:SetSprite("mono-home") and icon.texture==a:GetSpriteInfo("mono-home"))
assert(not a.Motion.driver and not b.Motion.driver)
print("Two embedded addons passed: independent themes, events, files, atlas names and UVs")
