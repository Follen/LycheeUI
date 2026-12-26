-- Run from the checkout, optionally against a different extracted runtime.
local S=dofile("tests/stubs.lua");S.Install()
local dir=(arg[1] or ".").."/"
local f=assert(io.open(dir.."embeds.xml"))
local ns={}
for name in f:read("*a"):gmatch('<Script file="([^"]+)"') do assert(loadfile(dir..name))("Regression",ns) end
f:close()
local ui=ns.LycheeUI:CreateContext()
local C,T,M=ui.C,ui.Theme,ui.Motion
local parent=CreateFrame("Frame",nil,UIParent);parent:SetSize(480,360)
local failed,passed=0,0
local function test(name,fn)
 local ok,message=pcall(fn)
 if not ok then failed=failed+1;print(name,message) else passed=passed+1 end
 M:StopAll()
end
test("override suppresses native overlay",function()
 local b=C.Button(parent,"Save",120,nil,{classes="bg-card hover:bg-hover pressed:bg-accent rounded-lg"})
 local before=#S.nodes
 for i=1,200 do
  b:Fire("OnEnter")
  assert(not rawget(b.hover,"regions") and not M.jobs[b.hover],"hidden hover materialized")
  b:Fire("OnMouseDown")
  assert(not M.jobs[b.hover] and not b.hover:IsShown())
  b:Fire("OnMouseUp");b:Fire("OnLeave")
  M:Tick(.25)
 end
 assert(#S.nodes<=before+1,"expected at most the shared motion driver")
 assert(M:Count()==0 and not M.running)
 local press=C.Button(parent,"Action",90,nil,{classes="bg-card pressed:bg-accent"})
 press:Fire("OnEnter");assert(press.hover:IsShown() and M.jobs[press.hover])
 press:Fire("OnMouseDown");assert(not press.hover:IsShown() and not M.jobs[press.hover])
 press:Fire("OnMouseUp");assert(press.hover:IsShown())
 press:Fire("OnLeave");assert(not press.hover:IsShown())
end)
test("static palette backgrounds",function()
 for _,name in ipairs({"text","muted","dim","brand","primary","good","warning","blue","onPrimary","surface","surfaceLow","surfaceHigh","secondaryContainer"}) do
  local b=C.Button(parent,"",100,nil,{classes="bg-"..name.." hover:bg-brand pressed:bg-primary"})
  assert(b.fill:IsShown() and b.fill:GetAlpha()==1 and b.fill.color==T[name],name.." background hidden")
  b:Fire("OnEnter");M:Tick(.2);assert(b.fill:IsShown() and b.fill.color==T.brand)
  b:Fire("OnMouseDown");M:Tick(.2);assert(b.fill:IsShown() and b.fill.color==T.primary)
  b:Fire("OnMouseUp");b:Fire("OnLeave");M:Tick(.2);assert(b.fill.color==T[name])
 end
end)
test("recycled row hover",function()
 local items={}
 for i=1,30 do items[i]={key=i,label="item "..i} end
 for _,view in ipairs({C.Tree(parent,{items=items,height=100,rowHeight=25}),
                       C.CommandPalette(parent,{items=items,height=150,rowHeight=25})}) do
  local g=view.grid
  local cell=g:GetCell(1)
  local b=cell.button
  b:Fire("OnEnter");assert(b._inside and b.hover:IsShown())
  g:SetPixelOffset(200)
  assert(cell.index~=1 and not b._inside and not b.hover:IsShown() and not M.jobs[b.hover],"stale pointer on another row")
  b:Fire("OnEnter");g:RefreshItem(cell.index);assert(b._inside)
  view:Release()
 end
 local p=C.CommandPalette(parent,{items=items})
 local first=p.grid:GetCell(1).button;first:Fire("OnEnter")
 p.search.box:SetText("item 2")
 assert(first.targetKey==2 and not first._inside,"query replacement retained hover")
 p:Release()
end)
test("transactional tree updates",function()
 local a={key="a",label="A",children={{key="c",label="C"},{key="b",label="duplicate"}}}
 local b={key="b",label="B"}
 local t=C.Tree(parent,{items={a,b}})
 local function intact()
  assert(#t.flat==2 and t.flat[1]==a and t.flat[2]==b and not t.flat[3] and not t.flat[4])
  assert(not t.lookup.c and t.lookup.b==b and not t.open.a and t.grid.count==2)
 end
 assert(not pcall(t.Toggle,t,"a"));intact()
 a.children[2].key="c";assert(not pcall(t.Toggle,t,"a"));intact()
 a.children[2].key=nil;assert(not pcall(t.Toggle,t,"a"));intact()
 assert(not pcall(t.SetItems,t,{{key="z"},{key="z"}}));intact()
 a.children[2].key="d";assert(t:Toggle("a") and #t.flat==4);t:Toggle("a");intact()
 t:Release()
end)
test("missing desaturation API",function()
 local tex=parent:CreateTexture()
 tex.SetDesaturated=false;tex.IsDesaturated=false
 ui:SetIconState(tex,false,true);assert(tex:GetAlpha()==T.iconHoverAlpha)
 ui:SetIconState(tex,true,false);assert(tex:GetAlpha()==1)
 local raw=parent:CreateTexture();raw.IsDesaturated=false
 ui:SetIconState(raw,false,false);assert(raw.desaturated==true)
 ui:SetIconState(raw,true,false);assert(raw.desaturated==false)
end)
test("stopped spins release textures",function()
 local weak=setmetatable({},{__mode="v"})
 local function spin()
  local n=#S.nodes
  local owner=CreateFrame("Frame")
  local tex=owner:CreateTexture()
  weak[1],weak[2]=owner,tex
  S.nodes[n+2]=nil;S.nodes[n+1]=nil
  M:Spin(tex,true);M:Tick(.1);M:Spin(tex,false)
 end
 spin();collectgarbage("collect");collectgarbage("collect")
 assert(not weak[1] and not weak[2],"bound texture retained after stopping")
 local one,two=parent:CreateTexture(),parent:CreateTexture()
 M:Spin(one,true);M:Spin(two,true);M:Tick(.1)
 parent:Hide();assert(not M.running and one.rotation==0 and two.rotation==0)
 parent:Show()
end)
print("Interaction regressions",passed,"passed",failed,"failed")
assert(failed==0)
