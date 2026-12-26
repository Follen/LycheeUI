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

local x,y,down
local context=L:CreateContext({clientAPI={
 GetCursorPosition=function() return x,y end,
 IsMouseButtonDown=function() return down end
}})
local function close(a,b) return math.abs(a-b)<1e-8 end
local calls=0
local wheel=context.C.ColorWheel(parent,{size=200,onChange=function(c) calls=calls+1;c[1]=7 end})
local primaries={{1,0,0},{1,1,0},{0,1,0},{0,1,1},{0,0,1},{1,0,1}}
for i,c in ipairs(primaries) do
 wheel:SetHSV((i-1)*60+360,1,1,.4)
 assert(wheel.red==c[1] and wheel.green==c[2] and wheel.blue==c[3])
 wheel:SetValue(c)
 local h,s,v,a=wheel:GetHSV()
 assert(h==(i-1)*60 and s==1 and v==1 and a==1)
end
for r=0,10 do for g=0,10 do for b=0,10 do
 wheel:SetValue({r/10,g/10,b/10,.2})
 local h,s,v,a=wheel:GetHSV()
 wheel:SetHSV(305,.1,.9)
 wheel:SetHSV(h,s,v,a)
 assert(close(wheel.red,r/10) and close(wheel.green,g/10) and close(wheel.blue,b/10) and wheel.opacity==.2)
end end end
assert(not pcall(wheel.SetHSV,wheel,0/0,1,1))
assert(not pcall(wheel.SetHSV,wheel,180,0/0,1))
assert(calls==0 and not wheel:GetScript("OnUpdate"))
wheel:SetValue({0,0,0,.8})
wheel:SetScale(1.25)
x,y,down=2,2,true
wheel:Fire("OnMouseDown","LeftButton")
assert(not context._wheelDrag and not wheel:GetScript("OnUpdate"))
x,y=125,250
wheel:Fire("OnMouseDown","LeftButton")
assert(wheel.hue==90 and wheel.saturation==1 and wheel.brightness==1 and wheel.opacity==.8 and calls==1)
assert(wheel.red==.5 and context._wheelDrag==wheel)
collectgarbage("collect");collectgarbage("stop")
local kb=collectgarbage("count")
for i=1,12000 do wheel:Fire("OnUpdate",.01) end
local churn=collectgarbage("count")-kb
collectgarbage("restart");assert(calls==1 and churn<1,churn)
x,y=-500,125;wheel:Fire("OnUpdate",.01)
assert(wheel.hue==180 and wheel.saturation==1 and calls==2)
down=false;wheel:Fire("OnUpdate",.01)
assert(not wheel:GetScript("OnUpdate") and not context._wheelDrag)
down=true;wheel:Fire("OnMouseDown","LeftButton")
x,y=125,125;wheel:Fire("OnMouseDown","LeftButton")
assert(wheel.saturation==0 and wheel.hue==180)
context:Hide()
assert(not wheel:GetScript("OnUpdate") and not context._wheelDrag)
context:Resume();wheel:Release()
assert(not wheel.change and not wheel:IsShown())
local edited=0
local picker=context.C.ColorPicker(parent,{width=400,value={1,0,0,.25},onChange=function(c) edited=edited+1;c[4]=0 end})
assert(picker.mode=="wheel" and picker.wheel and not picker.channelGroup)
local normal=picker:GetHeight()
picker:SetWidth(220);assert(picker:GetHeight()>normal)
picker:SetWidth(400);assert(picker:GetHeight()==normal)
picker.brightness:SetValue(128);picker.opacity:SetValue(204)
assert(picker.hex=="#800000CC" and picker.wheel.opacity==.8 and edited==2)
picker:SetMode("channels");picker.channels[2].slider:SetValue(255)
assert(picker.hex=="#80FF00CC")
local group=picker.channelGroup
picker:SetMode("wheel");assert(not group:IsShown() and picker.wheel.brightness==1)
picker:SetMode("channels");assert(group==picker.channelGroup and edited==3)
picker:SetMode("wheel");picker:Release()
picker.brightness:SetValue(16);assert(edited==3 and not picker.wheel.input)
local g=context.C.GradientPicker(parent,{width=360,alpha=false})
local height=g:GetHeight()
g:SetWidth(220);assert(g:GetHeight()>height)
g:SetWidth(360);assert(g:GetHeight()==height)
assert(not g.editor.opacity and g.editor.mode=="wheel")
g:SelectEnd(2);g.editor.brightness:SetValue(0)
assert(g.colors[2][1]==0 and g.colors[2][2]==0 and g.colors[2][3]==0 and g.colors[2][4]==1)
g:Release()
print(("Color wheel: 1331 round trips, input, gradient and lifecycle. 12000 stationary samples %.3f KiB"):format(churn))

local created,draws,logs=0,0,0
local proto=getmetatable(UIParent)
local function update(c,r,g,b,a) c[1],c[2],c[3],c[4]=r,g,b,a end
function context.Client.api.CreateColor(...)
 created=created+1
 return {SetRGBA=update,...}
end
function proto:SetGradient(axis,a,b)
 self.a,self.b=a,b
 draws=draws+1
end
local painted=context.C.GradientPicker(parent,{from={0,0,1,1},onInput=function(r,g,b,a,r2,g2,b2,a2,axis,f)
 assert(f.axis==axis and f.preview.a[1]==r and f.preview.b[2]==g2)
 logs=logs+1
end})
assert(created==2 and draws==1)
painted:SetWidth(256);painted:SetWidth(312);painted:SetWidth(312)
assert(created==2 and draws==1)
local w=painted.editor.wheel
local entry=painted.editor.field.box
local fmt=string.format
local formats=0
string.format=function(...) formats=formats+1;return fmt(...) end
for i=1,500 do w.input(.2+i/1000000,.2,.8,.3,w) end
assert(created==2 and draws==501 and formats==1 and logs==500)
string.format=fmt
painted:SelectEnd(2)
w.input(0,1,0,1,w)
assert(painted.preview.b[2]==1 and created==2 and logs==501)
local a,b=painted:GetValue()
a[1]=.9;b[1]=.5
assert(painted.colors[1][1]~=.9 and painted.colors[2][1]~=.5)
painted:Release()
local n=0
function context:Color(...) n=n+1 end
entry:SetText("INVALID");entry:Fire("OnEditFocusLost")
assert(n==0 and not painted.input and entry:GetText()=="INVALID")
print("Gradient: 501 input samples, 2 endpoint objects, no native redraw on resize, hex formatting deduplicated")
