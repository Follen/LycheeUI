local S=dofile("tests/stubs.lua");S.Install()
local ns={}
local path=(arg[1] or ".").."/"
local f=assert(io.open(path.."embeds.xml"))
for file in f:read("*a"):gmatch('<Script file="([^"]+)"') do assert(loadfile(path..file))("StyleRuntime",ns) end
f:close()
local ui=ns.LycheeUI:CreateContext({reducedMotion=true})
local C,T=ui.C,ui.Theme
local parent=CreateFrame("Frame",nil,UIParent);parent:SetSize(360,320)
local a=C.Button(parent,"A",100,nil,{classes="rounded-none bg-card hover:bg-hover"})
local b=C.Button(parent,"B",100,nil,{classes="rounded-none bg-selected hover:bg-card"})
local setter=a.fill.SetColor
local nested=false
function a.fill:SetColor(value)
 if value==T.rowHighlight and not nested then
  nested=true;b:Fire("OnEnter")
 end
 setter(self,value)
end
a:Fire("OnEnter")
assert(nested and a.fill.color==T.rowHighlight and b.fill.color==T.surfaceLow)
assert(#a.fill.regions==1 and #b.fill.regions==1)
a:Fire("OnLeave");b:Fire("OnLeave")
assert(a.fill.color==T.surfaceLow and b.fill.color==T.selected)
-- A failure during application must not leak fields into a later write.
local broken=CreateFrame("Frame",nil,parent);broken:SetSize(80,12)
local fail=true
local original=broken.SetWidth
function broken:SetWidth(value)
 if fail then fail=false;error("forced failure") end
 return original(self,value)
end
assert(not pcall(C.Classes,broken,"w-[123]"))
local good=CreateFrame("Frame",nil,parent);good:SetSize(90,14)
C.Classes(good,"h-[26]");assert(good:GetWidth()==90 and good:GetHeight()==26)
C.Classes(broken,"w-[123]");assert(broken:GetWidth()==123)
-- An evicted definition remains usable on a live controller, while unique
-- historical width strings should not cause unbounded retained growth.
local function churn(first)
 for i=first,first+599 do
  C.Classes(good,"w-["..i.."] h-[26]")
  assert(good:GetWidth()==i)
 end
 collectgarbage("collect");collectgarbage("collect")
 return collectgarbage("count")
end
local first=churn(500)
local last=churn(1200)
C.Classes(good,"w-[300] hover:w-[301]")
good:Fire("OnEnter");assert(good:GetWidth()==301)
good:Fire("OnLeave");assert(good:GetWidth()==300)
a:Fire("OnEnter");assert(a.fill.color==T.rowHighlight)
a:Fire("OnLeave");assert(a.fill.color==T.surfaceLow)
print(("600 additional dynamic classes, retained delta %.2f KiB"):format(last-first))
assert(last-first<100,"dynamic utility rules retained previous generations")
-- Same-shape changes must not turn the first class into a new baseline.
local view=CreateFrame("Frame",nil,parent);view:SetSize(87,50)
C.Classes(view,"w-[100]");C.Classes(view,"w-[120]");assert(view:GetWidth()==120)
C.Classes(view,"h-[40]");assert(view:GetWidth()==87 and view:GetHeight()==40)
C.ReleaseElement(view);assert(view:GetHeight()==50)
print("Style runtime passed nested writes, failure recovery, eviction, baseline restore")
