-- Optional real-version integration test. Pass two extracted runtime folders.
-- lua tests/embedded_upgrade.lua <earlier build> <2.0.1>
if not arg[1] then print("Pass a previous preview directory to test upgrade order");return end
local S=dofile("tests/stubs.lua");S.Install()
local old,fresh=arg[1],arg[2] or "."
local function embed(root,addon)
 local xml=assert(io.open(root.."/embeds.xml"))
 local src=xml:read("*a");xml:close()
 local ns={}
 for file in src:gmatch('<Script file="([^"]+)"') do
  assert(loadfile(root.."/"..file))(addon,ns)
 end
 assert(not ns.LycheeUILoad and not ns.LycheeWidgetTools)
 return ns.LycheeUI
end
local oldLock=assert(io.open(old.."/.lock"))
local oldVersion=tonumber(oldLock:read("*a"):match('"loadVersion"%s*:%s*(%d+)'))
oldLock:close()
assert(oldVersion==20000 or oldVersion==20001 or oldVersion==20100 or oldVersion==20101 or oldVersion==20102 or oldVersion==20103 or oldVersion==20104)
local function session(first,second,ascending)
 _G.LycheeUI2=nil
 local initial=embed(first,"Original")
 assert(initial.version==(ascending and oldVersion or 20105))
 local ui=initial:CreateContext({addon="Original",liveColors=oldVersion>=20102})
 local before=oldVersion>=20102 and ui.C.Text(UIParent,"before","body","primary")
 local anchor=ui.C.Button(UIParent,"Before",100)
 local oldContext=getmetatable(ui)
 local pending=0
 ui.Motion:Start(anchor,function() pending=pending+1;return true end)
 local current=embed(second,"Next")
 assert(current==initial and current.version==20105 and current.versionString=="2.0.1")
 assert(getmetatable(ui)==oldContext and ui.C.Button and ui.Motion:IsRunning(anchor))
 assert((ui.C.VirtualGrid~=nil)==(not ascending or oldVersion>=20100))
 ui.Motion:Tick(1);assert(pending==1)
 anchor:Fire("OnEnter");anchor:Fire("OnLeave")
 if before then
  local late=ui.C.Text(UIParent,"after","body","primary")
  ui:Color(before,ui.Theme.good)
  ui:SetColors({primary={.11,.22,.33,1}})
  assert(late.color[1]==.11 and before.color[1]==ui.Theme.good[1],"old live color registry split")
  local slot=ui.C.ActionSlot(UIParent,{glow={preset="halo",color="primary"}})
  slot:Release()
 end
 local prior=ui.C.Sprite(UIParent,"role-tank",24)
 assert(prior:GetTexture():find("Original",1,true))
 local after=current:CreateContext({addon="Next",clientAPI={}})
 local query,count=nil,0
 local search=after.C.SearchBox(UIParent,200,"Search",function(text) query=text;count=count+1 end)
 search.box.SetText=function(box,text) box.text=text end
 search:SetValue("seed");search.box:Fire("OnTextChanged",false)
 assert(count==0 and search.clear:IsShown() and not search.placeholder:IsShown())
 search.clear:Fire("OnClick")
 assert(count==1 and query=="" and not search.clear:IsShown() and search.placeholder:IsShown())
 search.box:Fire("OnTextChanged",false)
 assert(count==1 and query=="" and not search.clear:IsShown() and search.placeholder:IsShown())
 search:Release()
 assert(after.Client.product=="unknown" and after.C.VirtualGrid and after.C.Image)
 assert(after:GetSpriteInfo("role-tank"):find("Next",1,true))
 local cells=after.C.VirtualGrid(UIParent,{columns=1,render=function(c,i) c.value=i end})
 cells:SetCount(20000,"end");assert(cells:GetCell(20000).value==20000)
 cells:Release();ui:Hide();after:Hide()
 assert(ui.Motion:Count()==0 and after.Motion:Count()==0)
end
session(old,fresh,true);session(fresh,old,false)
print("Embedded "..oldVersion.." and 20105 passed both orders with live contexts, pending motion and search input")
