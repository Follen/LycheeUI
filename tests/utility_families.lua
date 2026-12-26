-- Numeric runs can occur on either side of the same state block. Compare
-- binding against plain parsing, including conditional and conflicting fields.
local S=dofile("tests/stubs.lua");S.Install()
local L=dofile("tests/load.lua")("NumericFamilies",{})
local plain=L.CompileUtilities({})
local ui=L:CreateContext({styleStats=true,reducedMotion=true,liveTokens=true})
local C=ui.C
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(640,480)
local a,b=C.Button(host,"A",80),C.Button(host,"B",70)
local function same(actual,expected,path)
 if type(expected)~="table" then assert(actual==expected,path);return end
 assert(type(actual)=="table",path)
 for k,v in pairs(expected) do same(actual[k],v,path.."."..k) end
 for k in pairs(actual) do assert(expected[k]~=nil,path.." extra "..k) end
end
local seed=51207
local function random(n) seed=seed*48271%2147483647;return seed%n end
local bodies={
 "rounded-md bg-card label-content hover:bg-field selected:bg-selected",
 "label-muted bg-card hover:label-content selected:hover:bg-accent pressed:bg-field",
 "bg-accent hover:bg-accent-hover pressed:bg-accent-pressed rounded-sm w-101",
 "bg-field hover:bg-selected h-43 label-content selected:w-125 selected:h-37",
 "bg-card hover:bg-field @200:w-145 @max-300:selected:h-38 label-content",
 "bg-card hover:bg-selected min-w-90 max-w-280 selected:rounded-lg",
 "rounded-sm bg-card hover:alpha-75 label-content disabled:alpha-25",
 "bg-card hover:bg-field selected:bg-selected bg-field h-42 w-150",
}
for i=1,1024 do
 local target=i%2==0 and a or b
 local body=bodies[1+(math.floor((i-1)/16)%#bodies)]
 local axis="w-"..(64+random(232))..(i%13==0 and ".5" or "").." h-"..(28+random(37))
 if i%9==0 then axis=axis.." rounded-"..random(18) end
 if i%11==0 then axis=axis.." w-116" end
 local sep=i%7==0 and "\t" or " "
 local text=i%4<2 and axis..sep..body or body..sep..axis
 local words=text
 if i%5==0 then words={};for word in text:gmatch("%S+") do words[#words+1]=word end end
 C.Classes(target,words)
 local actual=ui.elements[target].compiledClass
 same(actual,plain(words),"case "..i)
 if i%64==0 then
  target:Fire("OnEnter");target:SetActive(true)
  target:Fire("OnLeave");target:SetActive(false)
  collectgarbage("collect")
 end
end
local stable="rounded-md label-content bg-card hover:bg-field selected:bg-selected"
C.Classes(a,"w-135 h-46 "..stable)
C.Classes(b,stable.." w-184 h-51")
assert(a:GetWidth()==135 and b:GetWidth()==184 and a:GetHeight()==46 and b:GetHeight()==51)
assert(not pcall(C.Classes,a,"w-16500 h-46 "..stable))
assert(not pcall(C.Classes,b,stable.." w-184 h-16500"))
assert(not pcall(C.Classes,a,"w-139 h-41 "..stable.." missing-word"))
assert(not pcall(C.Classes,b,stable.." hover:bg-$noSuchToken w-101 h-48"))
C.Classes(a,"w-136 h-41 "..stable)
a:Fire("OnEnter");assert(a.fill.color==ui.Theme.surfaceHigh);a:Fire("OnLeave")
-- Aliases shadow the usual numeric utility. No shared parser may ignore them.
local custom=L:CreateContext({utilities={["w-200"]="w-198 hover:w-196"},reducedMotion=true})
local c=custom.C.Button(host,"alias",100)
custom.C.Classes(c,"w-200 h-42 "..stable)
assert(c:GetWidth()==198);c:Fire("OnEnter");assert(c:GetWidth()==196)
-- Coalesce native geometry, never bypass custom methods or clamps.
local f=CreateFrame("Frame",nil,host)
local calls=0
f:HookScript("OnSizeChanged",function() calls=calls+1 end)
C.Classes(f,"w-128 h-40")
assert(calls==1 and f:GetWidth()==128 and f:GetHeight()==40)
local width,height=f.SetWidth,f.SetHeight
local customCalls=0
function f:SetWidth(value) customCalls=customCalls+1;width(self,value) end
function f:SetHeight(value) customCalls=customCalls+1;height(self,value) end
C.Classes(f,"w-153 h-47")
assert(customCalls==2 and f:GetWidth()==153 and f:GetHeight()==47)
f.SetWidth,f.SetHeight=nil,nil
C.Classes(f,"w-140 h-56 min-w-164 max-h-51")
assert(f:GetWidth()==164 and f:GetHeight()==51)
for _,prop in ipairs({"width","height","basis","minHeight","radius"}) do
 for _,v in ipairs({-1,-math.huge,math.huge,0/0}) do assert(not L.ValidateStyleValue(prop,v,ui.Theme)) end
 assert(L.ValidateStyleValue(prop,0,ui.Theme))
end
print("1024 seeded utility families agree with unshared parsing, aliases and custom setters")
