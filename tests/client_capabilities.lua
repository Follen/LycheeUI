-- Optional native methods vary between client builds. Simulate both sides.
local S=dofile("tests/stubs.lua");S.Install()
local ns={}
local root=(arg[1] or ".").."/"
local xml=assert(io.open(root.."embeds.xml"))
for file in xml:read("*a"):gmatch('<Script file="([^"]+)"') do
 assert(loadfile(root..file))("ClientTests",ns)
end
xml:close()
local ui=ns.LycheeUI:CreateContext({reducedMotion=true})
local C=ui.C
local parent=CreateFrame("Frame",nil,UIParent)
parent.CreateMaskTexture=false
local icon=C.GameIcon(parent,32)
assert(not icon.mask)
local texture=C_Texture
C_Texture=nil
assert(ui:SetGameAtlas(icon,"plain") and icon.atlas=="plain")
C_Texture={GetAtlasInfo=function() return nil end}
assert(not ui:SetGameAtlas(icon,"missing",111) and icon.texture==111 and not icon.atlas)
assert(not ui:SetGameAtlas(icon,"missing") and not icon.texture)
C_Texture=texture
icon.SetAtlas=false
assert(not ui:SetGameAtlas(icon,"not-supported",222) and icon.texture==222)
icon.SetAtlas=nil
assert(ui:SetGameAtlas(icon,"known") and icon.atlas=="known" and icon.texCoords[1]>.2)

GetCursorPosition,IsMouseButtonDown=nil,nil
local header=C.TableHeader(parent,{{key="x",label="X",width=1,sortable=true},{key="y",label="Y",width=1}})
header:Layout(200)
local changes=0
local slider=C.Slider(parent,100,0,100,1,function() changes=changes+1 end,{commitOnRelease=true})
slider.slider:Fire("OnMouseDown","LeftButton")
assert(not slider:IsDragging())
local x,held=25,true
GetCursorPosition=function() return x,0 end
header.handles[1]:Fire("OnMouseDown","LeftButton")
assert(not header.drag and not header:GetScript("OnUpdate"))
header.buttons[1]:Fire("OnClick")
assert(header.state.sortKey=="x")
slider.slider:Fire("OnMouseDown","LeftButton")
assert(slider:IsDragging() and not slider.slider:GetScript("OnUpdate"))
x=65
slider.slider:Fire("OnMouseUp","LeftButton")
assert(slider:GetValue()==65 and changes==1 and not slider:IsDragging())
slider.slider:Fire("OnMouseDown","LeftButton")
slider:Hide()
assert(not slider:IsDragging() and changes==1)
slider:Show()

IsMouseButtonDown=function() return held end
header.handles[1]:Fire("OnMouseDown","LeftButton")
x=x+8;header:Fire("OnUpdate")
assert(header.drag and header.columns.x.width==108)
held=false;header:Fire("OnUpdate")
assert(not header.drag and not header:GetScript("OnUpdate") and header.state.widths.x==.54)
held=true
slider.slider:Fire("OnMouseDown","LeftButton")
x=82;slider.slider:Fire("OnUpdate")
assert(slider:GetValue()==82 and changes==1)
held=false;slider.slider:Fire("OnUpdate")
slider.slider:Fire("OnMouseUp","LeftButton")
assert(changes==2 and not slider:IsDragging() and not slider.slider:GetScript("OnUpdate"))
local L=ns.LycheeUI
local toc=assert(io.open(root.."LycheeUI.toc"));local interfaces=toc:read("*l");toc:close()
local latest=assert(interfaces:match("^## Interface: (%d+)"))
assert(latest=="120107" and L:GetClientProduct(tonumber(latest))=="retail")
local readme=assert(io.open("README.md"))
assert(readme:read("*a"):match("## Interface: (%d+)")==latest);readme:close()
local expected={[120107]="retail",[120105]="retail",[120100]="retail",[16001]="forever",
 [50504]="classic",[11509]="classic-era",[20506]="anniversary",[38002]="titan"}
for raw in interfaces:gmatch("%d+") do
 local number=tonumber(raw)
 local gate=L:CreateClientGate({GetBuildInfo=function() return "v","build",nil,number end})
 assert(gate.interface==number and gate.product==expected[number] and gate.listed)
 expected[number]=nil
end
assert(not next(expected))
local retail=L:CreateContext({clientAPI={
 GetBuildInfo=function() return "12.1.7","build","date",120107 end,
 GetPhysicalScreenSize=function() return 2560,1440 end,
 GetTime=function() return 123 end,
 GetCursorPosition=function() return 10,20 end,
 IsMouseButtonDown=function() return false end,
 C_Texture={GetAtlasInfo=function() return nil end},
}})
local other=L:CreateContext({clientAPI={}})
local a,b=retail.Client,other.Client
assert(a.product=="retail" and a.version=="12.1.7" and a.listed and a:Now()==123)
assert(a:Has("drag") and a:Has("atlasInfo") and a:Has("screenSize") and not a:Has("preciseTime"))
assert(b.product=="unknown" and not b.listed and not b:Has("drag") and not b:Has("screenSize"))
assert(not b:Now() and not b:Has("mask",nil) and not b:Has("atlas",nil))
assert(not retail:SetGameAtlas(icon,"missing",334) and icon.texture==334)
assert(other:SetGameAtlas(icon,"unchecked"))
local anchor=other.C.Button(parent,"anchor",80)
other:OpenMenu(anchor,{{label="A",value=1}},nil,{cursor=true})
assert(other:IsMenuOpen(anchor) and select(2,other:GetMenu():GetPoint())==anchor)
other:CloseMenu()
local sum=0
other.Motion:Start(anchor,function(dt) sum=sum+dt;return true end)
other.Motion.driver:Fire("OnUpdate",.06)
assert(sum==.06 and other.Motion:Count()==0)
assert(ui.Client:Has("drag") and not b:Has("cursor"))
local lang={STANDARD_TEXT_FONT="native",ACCEPT="Accept localized",CANCEL="Dismiss"}
local composed=L:CreateContext({clientAPI=lang})
local modal=composed.C.ConfirmDialog(parent)
assert(composed.Theme.font=="native" and composed.fontPath=="native")
assert(modal.accept.label:GetText()==lang.ACCEPT and modal.cancel.label:GetText()==lang.CANCEL)
local custom=L:CreateContext({clientAPI=lang,theme={font="product"}})
assert(custom.Theme.font=="product" and custom.fontPath=="product")
local manual=custom.C.ConfirmDialog(parent,{accept="Done",cancel="Back"})
assert(manual.accept.label:GetText()=="Done" and manual.cancel.label:GetText()=="Back")
local derived=L:CreateContext({clientAPI={GameFontNormal={GetFont=function() return "fallback",12 end}}})
assert(derived.fontPath=="fallback" and other.Theme.font==ui.Theme.font)
print("Client Gate passed: 8 interfaces, isolated adapters, font, labels, clock and cursor fallback")
