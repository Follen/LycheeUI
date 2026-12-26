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

local other=L:CreateContext({liveColors=true,reducedMotion=true})
local function test(name,make)
 local context=L:CreateContext({liveColors=true,reducedMotion=true,clientAPI={GetTime=function()return 10 end}})
 local c=context.C
 local widget=make(c)
 local aux=other.C.Text(widget,"Outside","caption","text")
 local before=context:SetColors({primary={.32,.28,.13},text={.92,.9,.8}})
 widget:Release()
 widget:Release()
 local patch={}
 for k,v in pairs(context.Theme) do if type(v)=="table" and v[1] then patch[k]={.007,.035,.27,1} end end
 local after=context:SetColors(patch)
 assert(after==0,name.." kept "..tostring(after).." live bindings")
 local x=other.Theme.text[1]==.1 and .9 or .1
 other:SetColors({text={x,.4,.1}})
 assert(aux.color[1]==x,"lost foreign binding: "..name)
 print(name,before,after)
end
test("tokens",function(c)
 local b=c.Badge(parent,"Test",{classes="bg-primary label-muted",icon="mono-confirm"})
 return b
end)
test("badges",function(c) return c.BadgeGroup(parent,{"test",{text="Hi",tone="info",variant="outline"}}) end)
test("timers",function(c)
 local container=CreateFrame("Frame",nil,parent)
 local items={}
 for i=1,20 do
  local b=c.TimerBar(container)
  b:Start({name="x",duration=6})
  items[i]=b
 end
 function container:Release() for _,b in ipairs(items) do b:Release() end end
 return container
end)
test("ring",function(c) local ring=c.TimerRing(parent);ring:Start({duration=3});return ring end)
test("heatmap",function(c) return c.Heatmap(parent,{columns=16,rows=16}) end)
test("action",function(c) local a=c.ActionSlot(parent);a:SetItem(135812,4,"Q",nil,false,{badge="tag"});return a end)
test("strip",function(c) local s=c.IconStrip(parent,3);s:SetItems({"guild","fire"},{{badge="!"}});return s end)
test("slot",function(c) return c.IconSlot(parent,"fire") end)
test("gradient",function(c) return c.GradientPicker(parent) end)
test("settings",function(c) local a=c.MultiSelect(parent,{{value=1,label="One"}});a:Open();return a end)
test("popup",function(c) return c.Popover(parent) end)
test("messages",function(c) local q=c.NotificationQueue(parent);q:Push("Test");return q end)
test("key",function(c) return c.KeyRecorder(parent) end)
test("list",function(c)
 local list=c.VirtualList(parent,160,140,44)
 list:SetItems({1,2,3},function(row,key) row.title:SetText(tostring(key)) end)
 return list
end)
