-- lua docs/experiments/feedback.lua   (offline only)
assert(not _G.CreateFrame)
local S=dofile("tests/stubs.lua")
S.Install()
local old=dofile("docs/experiments/v1.lua")
local ns={}
local f=assert(io.open("embeds.xml"))
for file in f:read("*a"):gmatch('<Script file="([^"]+)"') do assert(loadfile(file))("Feedback",ns) end
f:close()
local function exercise(lib)
    local ctx=lib:CreateContext({reducedMotion=true})
    local count=#S.nodes
    local square=ctx.C.Panel(UIParent,"surface",0)
    print(lib.version,"square panel textures",#S.nodes-count)
    assert(#square.regions==(lib.version>=20000 and 1 or 7))
    local commits=0
    local b=ctx.C.Button(UIParent,"X",90,function() commits=commits+1 end)
    b:SetActive(true)
    b:Fire("OnEnter")
    local hover=b.hover:IsShown()
    b:Fire("OnMouseDown")
    local pressed=b.hover:IsShown() and b.hover.color==ctx.Theme.pressed
    b:SetAvailable(false)
    b:Fire("OnEnter")
    b:SetAvailable(true)
    b:Fire("OnMouseUp")
    b:Fire("OnClick")
    print(lib.version,"selected hover",hover,"pressed",pressed,"stale commit",commits,"stale hover",not not b._inside)
    if lib.version>=20000 then assert(hover and pressed and commits==0 and not b._inside) end
    b:SetActive(false)
    b:Fire("OnEnter")
    local calls=0
    local refresh=b.RefreshStyle
    b.RefreshStyle=function(self,...) calls=calls+1;return refresh(self,...) end
    for i=1,10000 do b:Fire("OnEnter") end
    print(lib.version,"10000 duplicate enters, repaints",calls)
    if lib.version>=20000 then assert(calls==0) end
end
local function trial(lib)
    local ctx=lib:CreateContext()
    local M=ctx.Motion
    local panel={color=ctx.Theme.text}
    function panel:SetColor(color) self.color=color end
    local a,b=ctx.Theme.primary,ctx.Theme.text
    local function run(n)
        for i=1,n do
            M:Color(panel,i%2==1 and a or b,.1)
            M:Tick(.007)
        end
    end
    run(400)
    collectgarbage("collect");collectgarbage("stop")
    local before=collectgarbage("count")
    local start=os.clock()
    run(10000)
    local elapsed=(os.clock()-start)*1000
    local cost=collectgarbage("count")-before
    collectgarbage("restart")
    M:StopAll()
    assert(M:Count()==0 and panel.color==b and not M.driver:GetScript("OnUpdate"))
    return elapsed,cost
end
exercise(old)
exercise(ns.LycheeUI)
local function median(values) table.sort(values);return values[4] end
local v={old,ns.LycheeUI}
local elapsed={{},{}}
local costs={{},{}}
for r=1,7 do
    for i=1,2 do
        local k=(i+r)%2+1
        elapsed[k][r],costs[k][r]=trial(v[k])
    end
end
for k,lib in ipairs(v) do
    print(lib.version,"10000 retargets: median ms",median(elapsed[k]),"GC paused KiB",median(costs[k]))
    if lib.version>=20000 then assert(costs[k][4]<16) end
end

-- One changed visible key in the same 10k dataset as the original experiment.
local function rows(lib,patch)
    local ctx=lib:CreateContext({reducedMotion=true})
    local list=ctx.C.List(UIParent,344,400,40)
    local ids,data={},{}
    for i=1,10000 do ids[i]=i;data[i]=tostring(i) end
    local hits=0
    local function paint(row,k) hits=hits+1;ctx:SetText(row.title,data[k]) end
    list:SetItems(ids,paint)
    local dirty={[6]=true}
    local function run(n)
        for i=1,n do
            data[6]=i%2==0 and "A" or "B"
            if patch then list:PatchContent(dirty,paint) else list:SetItems(ids,paint,dirty) end
        end
    end
    run(200)
    local times={}
    for r=1,7 do
        hits=0
        local before=os.clock()
        run(10000)
        times[r]=(os.clock()-before)*1000
        assert(hits==10000 and list.rows[6].title:GetText()=="A")
    end
    print(lib.version,patch and "PatchContent" or "SetItems","10000 updates: median ms",median(times))
end
rows(old,false)
rows(ns.LycheeUI,true)
local ctx=ns.LycheeUI:CreateContext()
local bar=ctx.C.ProgressBar(UIParent)
local ring=ctx.C.ProgressRing(UIParent)
local icon=ctx.C.Sprite(UIParent,"role-tank",18)
bar:SetValue(.44);ring:SetValue(.44)
local nodes=#S.nodes
local function unchanged()
    for i=1,10000 do
        assert(not bar:SetValue(.44) and not ring:SetValue(.44) and not icon:SetSprite("role-tank"))
    end
end
unchanged()
collectgarbage("collect");collectgarbage("stop")
local memory=collectgarbage("count")
unchanged()
local delta=collectgarbage("count")-memory
collectgarbage("restart")
assert(delta<1 and nodes==#S.nodes and not ctx.Motion.driver)
print("30000 unchanged updates: GC paused KiB",delta,"objects",#S.nodes-nodes,"driver",ctx.Motion.driver~=nil)
