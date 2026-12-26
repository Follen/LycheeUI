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
local ui=L:CreateContext({reducedMotion=true})
local C,T=ui.C,ui.Theme
local parent=CreateFrame("Frame",nil,UIParent);parent:SetSize(480,300)
local b=C.Button(parent,"Role",96,nil,{
 classes=[[bg-card selected:bg-selected hover:bg-hover hover:selected:bg-tint
           pressed:bg-field selected:pressed:bg-accent disabled:bg-canvas selected:disabled:bg-danger]]
})
local function check(value)
 assert(b.fill.color==value and b.fill:IsShown())
end
check(T.surfaceLow)
b:Fire("OnEnter");check(T.rowHighlight)
b:SetActive(true);check(T.brand)
b:Fire("OnMouseDown");check(T.primary)
b:Fire("OnMouseUp");check(T.brand)
b:Fire("OnLeave");check(T.selected)
b:SetAvailable(false);check(T.danger)
b:SetAvailable(true);check(T.selected)
b:SetActive(false);check(T.surfaceLow)
assert(not b._lycheeGroup)
for _,bad in ipairs({"hover:hover:w-80","disabled:pressed:bg-hover","blah:bg-card","checked::hover:w-40","group-hover:group-disabled:w-40","group-disabled/p:group-pressed/p:w-40"}) do
 assert(not pcall(C.Classes,b,bad),bad)
end
C.Container(parent,"pane")
C.Classes(b,"w-80 @400/pane:selected:hover:w-[135] @max-399/pane:selected:hover:w-100")
b:SetActive(true);b:Fire("OnEnter");ui:FlushLayouts();assert(b:GetWidth()==135)
parent:SetWidth(270);ui:FlushLayouts();assert(b:GetWidth()==100)
b:Fire("OnLeave");ui:FlushLayouts();assert(b:GetWidth()==80)
-- Implicit event owner for a raw frame. The nested condition by itself
-- requires a hover listener, even without a standalone hover rule.
local raw=CreateFrame("Frame",nil,parent)
C.Classes(raw,"w-80 selected:hover:w-100 selected:hover:pressed:w-120")
C.SetElementState(raw,"selected",true)
raw:Fire("OnEnter");assert(raw:GetWidth()==100)
raw:Fire("OnMouseDown");assert(raw:GetWidth()==120)
raw:Fire("OnLeave");assert(raw:GetWidth()==80)
local source=C.Group(C.Button(parent,"Group",120),"outer")
local inner=CreateFrame("Frame",nil,source)
local child=C.Button(inner,"Leaf",120,nil,{
 classes="label-content group-hover/outer:label-subtle group-selected/outer:label-tint group-hover/outer:pressed:label-danger"
})
local function color(expected) assert(child.label._color==expected) end
color(T.text)
source:Fire("OnEnter");color(T.muted)
child:Fire("OnEnter");child:Fire("OnMouseDown");color(T.danger)
child:Fire("OnMouseUp");child:Fire("OnLeave");color(T.muted)
source:Fire("OnLeave");source:SetActive(true);color(T.brand)
source:SetActive(false);color(T.text)
C.SetGroupState(source,"selected",true);color(T.brand)
C.SetGroupState(source,"selected",false);color(T.text)
C.Classes(child,"label-content");assert(not next(source._lycheeGroup.clients))
source:Fire("OnEnter");color(T.text)
local leaf=C.Button(inner,"Plain",70,nil,{classes="bg-card group-hover:bg-hover"})
inner:Fire("OnEnter");assert(leaf.fill.color==T.rowHighlight)
inner:Hide();assert(leaf.fill.color==T.surfaceLow)
local other=CreateFrame("Frame",nil,parent)
leaf:SetParent(other);C.RefreshGroups(leaf)
assert(not next(inner._lycheeGroup.clients))
other:Fire("OnEnter");assert(leaf.fill.color==T.rowHighlight)
leaf.styleController:Release()
assert(not next(other._lycheeGroup.clients))
local named=C.Button(other,"Child",90,nil,{classes="bg-card"})
local requested="bg-card group-hover/missing:bg-accent"
assert(not pcall(C.Classes,named,requested))
C.Group(other:GetParent(),"missing")
C.Classes(named,requested)
other:GetParent():Fire("OnEnter")
assert(named.fill.color==T.primary or named.fill.color==T.accent)
local configured=L:CreateContext({reducedMotion=true,recipes={
 button={states={["selected:hover"]={label={color="good"}}}}
}})
local alt=configured.C.Button(parent,"Test",95)
alt:SetActive(true);alt:Fire("OnEnter");assert(alt.label._color==configured.Theme.good)
print("Compound selectors, named groups, native source events, conditions and recipes passed")
