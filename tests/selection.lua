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

local render=function(row,key) ui:SetText(row.title,key) end
local ids={}
for i=1,120 do ids[i]=i end
for _,make in ipairs({C.List,C.VirtualList}) do
 local list=make(parent,320,192)
 list:SetItems(ids,render);list:Select(2)
 local row=list.rows[2]
 assert(row.mark:GetHeight()==30 and row.mark:GetWidth()==3 and row.mark:IsShown())
 local title,mark=select(2,row.title:GetPoint()),select(2,row.mark:GetPoint())
 assert(title-mark-row.mark:GetWidth()==11 and select(2,row.meta:GetPoint())==title)
 list:Select(3);assert(not row.mark:IsShown() and select(2,row.title:GetPoint())==title)
 list:SetStyle({selectionMotion=true})
 assert(list.indicator.mark:GetHeight()==30 and not list.rows[3].mark:IsShown())
 list:SetPixelOffset(64,false);assert(list.indicator.mark:GetHeight()==30)
 list:SetStyle({singleLine=true});assert(list.indicator.mark:GetHeight()==18)
 list:SetStyle({singleLine=false})
 list:SetRowHeightResolver(function(key) return key==3 and 104 or 32 end)
 list:Select(3);assert(list.indicator.mark:GetHeight()==36)
 list:Select(2);assert(list.indicator.mark:GetHeight()==15)
 list:SetStyle({markHeight=17});assert(list.indicator.mark:GetHeight()==17)
 list:SetStyle({selectionMotion=false})
 for _,r in ipairs(list.rows) do assert(r.mark:GetHeight()==17) end
end
local custom=L:CreateContext({theme={selectionMarkHeight=14,listTextInset=23}})
local fixed=custom.C.List(parent,320,128)
assert(fixed.rows[1].mark:GetHeight()==14 and select(2,fixed.rows[1].title:GetPoint())==23)
for _,reduce in ipairs({true,false}) do
 local ctx=L:CreateContext({reducedMotion=reduce,liveColors=true,theme={match={.1,.8,.4,1}}})
 local c,t=ctx.C,ctx.Theme
 local nav=c.Navigation(parent,"Menu",140)
 local choices={{value=1,label="First"},{value=2,label="Second"},{value=3,label="Disabled",disabled=true}}
 local chip=c.ChipGroup(parent,choices,{value=1})
 local toggle=c.ToggleButton(parent,"Toggle")
 local seg=c.Segmented(parent,320,choices)
 local flat=c.Segmented(parent,320,choices,nil,{selectionMotion=false})
 local first=seg.buttons[1]
 nav:SetActive(true);toggle:SetValue(true);seg:SetValue(1);flat:SetValue(1);ctx.Motion:Tick(1)
 local function verify()
  for _,b in ipairs({first,nav,toggle,chip.buttons[1],flat.buttons[1]}) do
   assert(b.label.color[1]==t.selectedText[1] and b.label.color[2]==t.selectedText[2])
   if first~=b then assert(b.fill.color==t.selected) end
  end
  assert(seg.selection.fill.color==t.selected and not seg.buttons[3]:IsEnabled())
 end
 verify()
 local writes=ctx:SetColors({match={1,.08,.4,1}})
 assert(writes==0);verify()
 ctx:SetColors({selectedText={.8,.9,1,1},selected={.2,.1,.62,1}})
 assert(t.selectedHover[3]>.62 and t.selectedPressed[3]>t.selectedHover[3]);verify()
 first:Fire("OnEnter");first:Fire("OnMouseDown");ctx.Motion:Tick(1);verify()
 first:Fire("OnMouseUp");first:Fire("OnLeave");ctx:ResetColors();verify()
 seg:Hide();seg:Show();ctx.Motion:Tick(1);assert(seg.selection:IsShown())
 ctx:Hide();assert(ctx.Motion:Count()==0)
end
local node=getmetatable(parent)
function node:SetVertexColor(a,b,c,d) self.vertex={a,b,c,d or 1} end
function node:SetAlpha(a) self.alpha=a end
local split=L:CreateContext()
local l=split.C.List(parent,220,128)
l:SetItems(ids,render);l:Select(1);split.Motion:Tick(.3)
assert(split.Client.splitAlpha==true)
local fill=l.rows[1].selected
for _,r in ipairs(fill.regions) do
 assert(r:GetAlpha()==1 and select(4,r:GetVertexColor())==1)
end
fill:SetAlpha(.4);fill:SetColor({.1,.4,.8,.5})
for _,r in ipairs(fill.regions) do assert(r:GetAlpha()==.2 and select(4,r:GetVertexColor())==1) end
print("selection size, live selection tokens, reuse and separate alpha channels passed")
