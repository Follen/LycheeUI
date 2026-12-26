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

for _,embedded in ipairs({true,false}) do
 local addon=embedded and {LycheeUI=L} or {}
 assert(loadfile("examples/quickstart.lua"))("Demo",addon)
 assert(addon.status.label:GetText()=="Ready" and not addon.action.active)
 addon.action:Fire("OnEnter")
 addon.action:Fire("OnClick","LeftButton")
 assert(addon.action.active and not addon.action._selectionDot and addon.status.label:GetText()=="Active")
 addon.ui.Motion:Tick(.5)
 assert(addon.status.tone=="brand" and addon.action.fill.color==addon.ui.Theme.selectedHover)
 addon.action:Fire("OnMouseDown","LeftButton")
 addon.ui.Motion:Tick(.5)
 assert(addon.action.fill.color==addon.ui.Theme.selectedPressed)
 addon.action:Fire("OnMouseUp","LeftButton")
 addon.action:Fire("OnClick","LeftButton");addon.action:Fire("OnLeave")
 assert(not addon.action.active and addon.status.tone=="success")
 addon.box:Hide();assert(addon.ui:IsHiding())
 addon.box:Show();assert(not addon.ui:IsHiding())
end
local host={LycheeUI=L}
assert(loadfile("examples/teams.lua"))("Example",host)
local rows={[42]={name="One"},[52]={name="Two"}}
local keys={42,52}
host.ShowTeams(keys,rows)
rows[42].name="New";host.ShowTeams(keys,rows,{[42]=true})
host.HideTeams()
host.ShowTeams(keys,rows)
host.HideTeams()
print("Both READMEs and Agent examples run through click, state changes, refresh and reopen")
