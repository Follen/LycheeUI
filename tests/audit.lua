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

local strip=C.IconStrip(parent,2)
local rows={"fire",{sprite="frost",count=7}}
strip:SetItems(rows);strip:SetItems({"fire"});strip:SetItems(rows)
assert(strip._stacks[2]:IsShown() and strip._stacks[2]:GetText()=="7")
local slot=C.IconSlot(parent,"find")
slot:Clear();assert(slot:SetItem("find") and slot.name=="find" and slot.icon:IsShown())
local ctx=L:CreateContext({liveColors=true,reducedMotion=true})
local tex=parent:CreateTexture()
L._VertexColor(tex,ctx.Theme.rowHover)
ctx.C.Classes(tex,"w-40")
ctx:SetColors({rowHover={1,0,0,.5}})
assert(tex:GetAlpha()==.5)
ctx.C.Classes(tex,"opacity-75")
ctx:SetColors({rowHover={1,0,0,.3}})
assert(tex:GetAlpha()==.75)
local heat=ctx.C.Heatmap(parent,{columns=16,rows=16,hot="primary",cold="surfaceHigh"})
local calls=0
local write=heat.parts[1].SetColorTexture
local function paint(t,...) calls=calls+1;write(t,...) end
for _,t in ipairs(heat.parts) do t.SetColorTexture=paint end
ctx:SetColors({primary={1,.2,0,1},surfaceHigh={.1,0,.1,1}})
assert(calls==256,calls)
local h=ctx.C.Glow(slot,{preset="halo",color={1,0,0}})
for i=1,100 do assert(not h:Update({preset="halo",color={1,0,0,1}})) end
local spec={color={1,0,0}}
spec.color[2]=.5
assert(h:Update(spec));spec.color[2]=.2
assert(h:Update(spec))
assert(h:Update({color=ctx.Theme.primary}) and h.color==ctx.Theme.primary)
ctx:SetColors({primary={1,.5,0,1}})
assert(h.color[2]==.5)
h:Release()
local weak=setmetatable({},{__mode="v"})
local function signal(index)
 local value={x=index};weak[index]=value
 return function() error(value.x) end
end
local field=C.Number(parent,120,32,signal("field"))
field:Release();field.box:SetText("123")
local slider=C.Slider(parent,200,0,100,1,signal("slider"))
slider:Release();slider.slider:SetValue(23)
local seg=C.Segmented(parent,200,{{1,"a"},{2,"b"}},signal("seg"))
seg:Release();seg.buttons[1]:Fire("OnClick")
local anchor=C.Button(parent,"test",120)
local hook
for i=1,120 do
 local tip=C.Popover(anchor,{onClose=signal("pop")})
 tip:Release()
 assert(not next(anchor._lycheePopovers))
 hook=hook or anchor:GetScript("OnHide")
 assert(hook==anchor:GetScript("OnHide"))
end
local pop=C.Popover(anchor)
local other=ctx.C.Popover(anchor)
assert(pop:Open() and other:Open())
anchor:Disable();anchor:Fire("OnDisable")
assert(not pop:IsVisible() and not other:IsVisible() and not next(anchor._lycheePopovers))
anchor:Enable()
for _,name in ipairs({"MultiSelect","IconPicker","ColorPicker","GradientPicker"}) do
 local options={onChange=signal(name)}
 local f
 if name=="MultiSelect" or name=="IconPicker" then
  f=C[name](parent,{{value=1,sprite="home",label="one"}},options)
  assert(f:Open())
  local list=f.list
  local before=list.Refresh
  local refreshes=0
  function list:Refresh(...) refreshes=refreshes+1;return before(self,...) end
  f.search.box:UserType("o")
  assert(refreshes==1,refreshes)
  f:Release()
  assert(not f.search._picker and not list.picker)
 else
  f=C[name](parent,options);f:Release()
 end
end
local function register()
 local value={}
 weak.temporary=value
 C.Element(value,"temp")
 collectgarbage("collect")
 assert(ui.elements[value].target==value)
end
register()
collectgarbage("collect");collectgarbage("collect")
assert(not next(weak),next(weak))
local b=C.Button(parent,"hover",120)
local label=b.label
for i=1,100 do
 C.Element(b,"test"..i,{classes="text-muted"})
 assert(ui.elements[b].fallbackSlots==b._lycheeStyleController.options.slots)
end
assert(b.label==label)
local list=C.VirtualList(parent,200,120,40)
C.Element(list,"rows",{rowTemplate="row"})
local ids={1,2,3,4,5,6,7,8}
local function render(row,key) ui:SetText(row.title,key) end
list:SetItems(ids,render)
local rekey=C.RekeyElement
local n=0
C.RekeyElement=function(...)n=n+1;return rekey(...)end
list:SetPixelOffset(40);assert(n==1,n)
C.RekeyElement=rekey
local normal=C.List(parent,200,120,40)
normal:SetItems(ids,render);normal:Select(1)
normal.clip.mouseOver=true
local row=normal.rows[1]
row:Fire("OnEnter");assert(row.selected.color==T.selectedHover)
row:Fire("OnMouseDown");assert(row.selected.color==T.selectedPressed)
row:Fire("OnMouseUp");row:Fire("OnClick","LeftButton");row:Fire("OnLeave")
assert(row.selected.color==T.selected)
local changes=0
local select=ui.Motion.Selection
function ui.Motion:Selection(...)changes=changes+1;return select(self,...)end
normal:SetItems(ids,render,{[2]=true})
assert(changes==2,changes)
print("Audit regression: slot reuse, theme, alarms, release, one-pass filtering and dirty rows passed")
