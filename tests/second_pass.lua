-- Run in a fresh Lua 5.1 process, optionally against an extracted build.
local S=dofile("tests/stubs.lua");S.Install()
local dir=(arg[1] or ".").."/"
local xml=assert(io.open(dir.."embeds.xml"))
local ns={}
for file in xml:read("*a"):gmatch('<Script file="([^"]+)"') do
 assert(loadfile(dir..file))("LibraryTest",ns)
end
xml:close()
local L=ns.LycheeUI
local ui=L:CreateContext()
dofile("tests/fixtures/animation.lua")(S)
local C,T=ui.C,ui.Theme
local parent=CreateFrame("Frame",nil,UIParent);parent:SetSize(480,300)

for _,widget in ipairs({C.IconSlot(parent,"find"),C.ActionSlot(parent)}) do
 local spec={preset="halo",color={1,0,0}}
 assert(widget:SetGlow(spec))
 spec.color[2]=.5
 assert(widget:SetGlow(spec) and widget._glow.color[2]==.5)
 assert(not widget:SetGlow({preset="halo",color={1,.5,0}}))
 assert(widget:SetGlow("proc") and not widget:SetGlow("proc"))
 local first=widget._glow
 first:Stop()
 assert(widget:SetGlow("proc") and first.active and widget._glow==first)
 assert(widget:ClearGlow() and not widget:ClearGlow())
 first:Release()
 assert(widget:SetGlow(true) and widget._glow~=first and widget._glow.active)
end
local strip=C.IconStrip(parent,2)
local extras={{glow={preset="halo",color={1,0,0}}}}
assert(strip:SetItems({"find"},extras)>0 and strip:SetItems({"find"},extras)==0)
extras[1].glow.color[3]=.9
assert(strip:SetItems({"find"},extras)>0 and strip:SetItems({"find"},extras)==0)
local single=C.Edit(parent,"viewportWidth")
single:SetPlaceholder("Search")
local multi=C.Edit(parent,"viewportWidth","fieldHeight",true)
multi:SetPlaceholder("Enter")
assert(single.placeholder:GetWidth()==T.viewportWidth-2*T.editInset and multi.box:GetWidth()==single.placeholder:GetWidth())
assert(multi.box:GetHeight()==T.fieldHeight-20)
local choice=C.ChoiceTrigger(parent,"viewportWidth")
assert(choice.label:GetWidth()==T.viewportWidth-T.choiceReserve)
print("Second pass: glow updates, captured width and height tokens")
