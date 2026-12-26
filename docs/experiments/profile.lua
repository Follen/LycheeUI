-- Instrumentation is separate from CPU samples.
local S=dofile("tests/stubs.lua");S.Install()
local dir=(arg[1] or ".").."/"
local xml=assert(io.open(dir.."embeds.xml"))
local ns={}
for file in xml:read("*a"):gmatch('<Script file="([^"]+)"') do assert(loadfile(dir..file))("Bench",ns) end
xml:close()
local L=ns.LycheeUI
local ui=L:CreateContext({reducedMotion=true})
local C=ui.C
local p=CreateFrame("Frame",nil,UIParent);p:SetSize(400,400)
local ids={}
for i=1,10000 do ids[i]=i end
local paints=0
local function paint(row,key) paints=paints+1;ui:SetText(row.title,"item "..key) end
local list=C.List(p,400,400,40,nil,nil,{recycleRows=true})
list:SetItems(ids,paint)
local b=C.Button(p,"button",96,nil,{classes="rounded-md bg-card hover:bg-hover pressed:bg-selected label-content"})
local function profile(name,step,check)
 local calls={}
 local function hook()
  local info=debug.getinfo(2,"nS")
  if info.what~="Lua" then return end
  local key=(info.name or "?").." "..(info.short_src:match("[^/\\]+$") or "").."#"..info.linedefined
  calls[key]=(calls[key] or 0)+1
 end
 for i=1,100 do step(i) end
 local nodes=#S.nodes;paints=0
 debug.sethook(hook,"c")
 for i=1,100 do step(i) end
 debug.sethook()
 check()
 local keys={}
 for key in pairs(calls) do keys[#keys+1]=key end
 table.sort(keys,function(a,b) return calls[a]>calls[b] or calls[a]==calls[b] and a<b end)
 print(name,"operations",100,"paints",paints,"added UI objects",#S.nodes-nodes)
 for i=1,math.min(12,#keys) do print(keys[i],calls[keys[i]]) end
end
print("build",L.version)
local offset=0
profile("one row",function() offset=offset+40;list:SetPixelOffset(offset,false) end,function() assert(list.rows[1].title:GetText()=="item 201") end)
local dirty={[205]=true}
profile("one changed key",function() list:SetItems(ids,paint,dirty) end,function() assert(paints==100) end)
profile("hover cycle",function() b:Fire("OnEnter");assert(b.fill.color==ui.Theme.rowHighlight);b:Fire("OnLeave") end,function() assert(b.fill.color==ui.Theme.surfaceLow) end)
profile("new context",function() assert(L:CreateContext().C.Button) end,function() end)
