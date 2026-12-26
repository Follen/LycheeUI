local S=dofile("tests/stubs.lua");S.Install()
local function read(path)
 local f=assert(io.open(path,"rb"))
 local s=f:read("*a");f:close()
 return s:gsub("\\","/")
end
local function embed(path,id,ns)
 for file in read(path.."/embeds.xml"):gmatch('<Script file="([^"]+)"') do
  assert(loadfile(path.."/"..file))(id,ns)
 end
end
local function open(path,id,compiled,expectedHeight)
 local ns={debugStyles=true,reducedMotion=true}
 for line in read(path.."/"..id..".toc"):gmatch("[^\r\n]+") do
  if line:match("embeds%.xml$") then embed(path.."/Libs/LycheeUI",id,ns)
  elseif line:match("%.lua$") then assert(loadfile(path.."/"..line))(id,ns) end
 end
 local ui,button,frame=ns.ui,ns.button,ns.frame
 local function size(w) ui:FlushLayouts();assert(button:GetWidth()==w,"width "..button:GetWidth().." wanted "..w) end
 local stats=ui:GetStyleStats()
 assert(stats.available==compiled)
 if compiled then
  assert(stats.compiled>=6 and stats.parsed==0,"precompile misses "..stats.parsed)
 else assert(stats.compiled==0 and stats.parsed>=4) end
 assert(button:GetHeight()==expectedHeight)
 size(160)
 assert(button.fill.color==ui.Theme.surfaceLow)
 button:Fire("OnClick","LeftButton")
 assert(button.fill.color==ui.Theme.demoAccent)
 button:Fire("OnEnter")
 assert(button.fill.color==ui.Theme.primary)
 button:Fire("OnMouseDown","LeftButton")
 assert(button.fill.color==ui.Theme.primaryPressed)
 button:Fire("OnMouseUp","LeftButton");button:Fire("OnLeave")
 frame:SetWidth(300);size(118);assert(ns.color:GetWidth()==80)
 frame:SetWidth(318);size(118);assert(ns.color:GetWidth()==104)
 frame:SetWidth(380);size(160);assert(ns.color:GetWidth()==104)
 ns.color:Fire("OnClick","LeftButton")
 assert(button.fill.color==ui.Theme.demoAccent and button.fill.color[3]==1)
 ns.color:Fire("OnClick","LeftButton")
 assert(button.fill.color[3]==.7)
 ns.SetLabelTone("muted")
 assert(ns.label.color[1]==ui.Theme.muted[1])
 assert(ui:GetStyleStats().parsed>stats.parsed)
 frame:Hide();assert(ui:IsHiding());frame:Show();assert(not ui:IsHiding())
 return ns
end
if arg[1]=="source" then
 embed(".","LycheeUI",{})
 open("examples/LycheeDemo","LycheeDemo",false,36)
 print("Source without generator or embedded copy passed")
 return
end
local a=open(arg[1],"LycheeDemo",arg[2]=="static",36)
if arg[3] then
 local b=open(arg[3],"SecondDemo",true,40)
 assert(a.LycheeUI==b.LycheeUI and a.ui~=b.ui)
 assert(a.ui.Theme.demoAccent~=b.ui.Theme.demoAccent)
 assert(a.button:GetHeight()==36 and b.button:GetHeight()==40)
 b.ui:SetColors({demoAccent={1,.3,.4,1}})
 assert(a.button.fill.color[3]==.7 and b.button.fill.color[3]==.4)
 local L=a.LycheeUI
 local function probe(addon,aliases,enabled)
  local context=L:CreateContext({addon=addon,utilities=aliases,styleStats=true,compiled=enabled,
    themeDefaults={demoAccent={.8,.1,.2,1}}})
  local C=context.C
  local p=CreateFrame("Frame",nil,UIParent);p:SetSize(400,200)
  C.Container(p,"demo")
  local btn=C.Button(p,"Test",96,nil,{classes={"action","selected:hover:bg-accent selected:pressed:bg-accent-pressed","@360/demo:w-160"}})
  local before=context:GetStyleStats().compiled
  C.Classes(p,"bg-canvas rounded-xl border border-line shadow-md")
  assert((context:GetStyleStats().compiled>before)==context:GetStyleStats().available)
  return btn,context:GetStyleStats()
 end
 local u=a.ui.utilities
 local alt,s=probe("LycheeDemo",{action=u.action,chip=u.chip,["h-36"]="h-48"})
 assert(s.parsed>0 and s.compiled>0 and alt:GetHeight()==48)
 local named,t=probe("LycheeDemo",{action=u.action,chip="h-28",mine="h-42"})
 assert(t.parsed>0 and named:GetHeight()==28)
 local unaffected,v=probe("LycheeDemo",{action=u.action,chip=u.chip,mine="h-48"})
 assert(v.compiled>0 and unaffected:GetHeight()==36)
 local bypass,x=probe("LycheeDemo",u,false)
 assert(not x.available and x.compiled==0 and bypass:GetHeight()==36)
 local stale,y=probe("Other",u)
 assert(not y.available and y.compiled==0 and stale:GetHeight()==36)
 assert(not L:RegisterCompiledStyles("LycheeDemo",L.StyleABI-1,{["action"]={}}))
 local f,z=probe("LycheeDemo",u)
 assert(not z.available and z.compiled==0 and f:GetHeight()==36)
 assert(a.button:GetHeight()==36 and b.button:GetHeight()==40)
end
print("Consumer states, container, colors, cold and dynamic paths passed",arg[2])
