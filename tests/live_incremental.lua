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
local keys={"brand","surfaceHigh","field","primary","secondaryContainer","onSecondaryContainer","selected","text","surfaceLow","selectedText","selectedHover","floatingSurface","floatingHover","rowHover","inputSurface","violet500","primaryPressed","accent","bg","surface","modalScrim","hover","good","glowColor","surfaceHighest","danger500","secondaryPressed","pressed"}
local function check(ini,defaults)
 local ctx=L:CreateContext({theme=ini,themeDefaults=defaults,liveColors=true})
 local patch={}
 for k,v in pairs(ini) do patch[k]=v end
 for i=1,1200 do
  local new={}
  for j=1,math.random(1,5) do
   local k=keys[math.random(#keys)]
   if math.random()<.35 then new[k]=false;patch[k]=ini[k]
   else
    local value={math.random(),math.random(),math.random()}
    if math.random()<.5 then value[4]=math.random() end
    patch[k]=value;new[k]=value
   end
  end
  ctx:SetColors(new)
  local a,b=ctx:SetColors(new)
  assert(a==0 and b==0)
  local reference=L.ResolveTheme(patch,defaults)
  for k,v in pairs(ctx.Theme) do
   if type(v)=="table" then
    for c=1,4 do
     if v[c]~=reference[k][c] then error(i.." "..k.." "..c.." "..tostring(v[c]).." vs "..tostring(reference[k][c])) end
    end
   end
  end
 end
end
math.randomseed(996)
check({},{})
check({primary={.5,.25,.6},accent={.4,.2,.4},modalScrimAlpha=.85},{secondaryContainer={.9,.3,.6},onSecondaryContainer={1,1,0}})
check({surfaceLow={.85,.4,.2},field={1,.2,0}},{positivePressed={.4,.2,.1},selected={1,.9,.1,.2},good={.2,.4,.8}})

local live=L:CreateContext({liveColors=true})
local color={.1,.2,.3,1}
local batch={primary=color}
local previous=live.Theme.primary
live:SetColors(batch)
color[1]=.35
live:SetColors({text={.2,.3,.4}})
assert(previous[1]==.1)
assert(not pcall(live.SetColors,live,{primary=color,text={1,1,1,1,0}}))
assert(previous[1]==.1)
live:SetColors(batch)
assert(previous[1]==.35)
live:SetColors({accent={.35,.2,.3}})
color[1]=.4
live:SetColors(batch)
assert(live.Theme.accent[1]==.35)
live:SetColors({accent=false})
assert(live.Theme.accent[1]==.4)
local function burst()
 for j=1,2000 do
  color[3]=j/2001
  live:SetColors(batch)
  assert(live:SetColors(batch)==0)
 end
end
burst()
collectgarbage("collect");collectgarbage("stop")
local mem=collectgarbage("count")
burst()
local used=collectgarbage("count")-mem
collectgarbage("restart")
assert(used<1,used)
print("3600 palette comparisons and 4000 warm writes",used)
