-- Run against a worktree or the extracted candidate.
local S=dofile("tests/stubs.lua");S.Install()
local root=(arg[1] or ".").."/"
local xml=assert(io.open(root.."embeds.xml"))
local manifest=xml:read("*a");xml:close()
local ns={}
local n=#S.nodes
for name in manifest:gmatch('<Script file="([^"]+)"') do assert(loadfile(root..name))("Examples",ns) end
local L=ns.LycheeUI
assert(n==#S.nodes and L.version>=20101 and ns.LycheeWidgetTools==nil)
local ui=L:CreateContext({addon="Examples",theme={imageSize=50,slotBorder=3},reducedMotion=true})
local C,T=ui.C,ui.Theme
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(400,400)
local checks=0
local function check(v,msg)
 checks=checks+1
 if not v then error(msg or "scenario failed",2) end
end
local function near(a,b) return math.abs(a-b)<1e-6 end
local function click(b)
 b:Fire("OnEnter");b:Fire("OnMouseDown","LeftButton");b:Fire("OnMouseUp","LeftButton")
 b:Fire("OnClick","LeftButton");b:Fire("OnLeave")
end
local function bad(fn) check(not pcall(fn),"invalid input accepted") end
local function counter(t,name)
 local n=0;local old=t[name]
 t[name]=function(...) n=n+1;return old(...) end
 return function() return n end
end
do
 local b=C.Button(host,"Fit",80,nil,{classes="w-$viewportWidth h-[30] rounded-$fieldRadius"})
 check(b:GetWidth()==T.viewportWidth and b:GetHeight()==30 and b.radius==T.fieldRadius)
 local s=C.SearchBox(host,"viewportWidth","Search");s:SetWidth(240)
 check(s.placeholder:GetWidth()==240-2*T.editInset-T.compactHeight)
 local badge=C.Badge(host,"12345");local w=badge:GetWidth()
 ui:SetFont(nil,1.25);check(badge:GetWidth()>w,"badge did not follow font size");ui:SetFont(nil,1)
 ui:RegisterAtlas(900,400,200,{banner={100,50,200,100}})
 local img=C.Image(host,{sprite="banner",round=true})
 local l,r,t,bottom=img.icon:GetTexCoord()
 check(img:GetWidth()==50 and l==.375 and r==.625 and t==.25 and bottom==.75)
 check(img.icon.mask and not img:SetSprite("banner"))
 img:SetFit("cover",1,0);l,r=img.icon:GetTexCoord();check(l==.5 and r==.75)
 img:SetFit("contain");check(img.icon:GetWidth()==50 and img.icon:GetHeight()==25)
 img:SetSize(100,40);check(img.icon:GetWidth()==80)
 local uv=counter(img.icon,"SetTexCoord")
 img:SetImage(12,100,100);img:SetImage(12,100,100)
 check(uv()==1 and img.icon:GetTexture()==12)
 img:SetTint("blue");check(not img:SetTint("blue"))
 img:SetImage(nil);check(not img.icon:IsShown() and img.icon:GetTexture()==nil)
 bad(function() img:SetSprite("not-found") end)
 local a=C.Avatar(host,{initials="A",status="good"})
 check(a.label:GetText()=="A" and a.status.color==T.good)
 a:SetPortrait(11);check(a.label:GetText()=="" and not a.back:IsShown() and a.image.icon.mask)
 a:SetStatus(nil);a:SetPortrait(nil,"B");check(not a.status:IsShown() and a.label:GetText()=="B")
 a:SetStatus("warning");check(a.status.color==T.warning and a.status:IsShown())
 local before=#S.nodes
 local slot=C.ActionSlot(host,{size=40})
 check(#S.nodes-before==6 and select(2,slot.edge:GetDrawLayer())<select(2,slot.back:GetDrawLayer()))
 slot:SetItem(21,4,"F","blue",true)
 check(slot.image:GetWidth()==34 and slot.image.icon.desaturated and slot.quantity:GetText()=="4" and slot.keycap:GetText()=="F")
 check(not slot:SetItem(21,4,"F","blue",true))
 slot:SetItem(33);check(not slot.quantity:IsShown() and not slot.keycap:IsShown() and not slot.image.icon.desaturated and slot.color==T.outline)
 slot:SetItem(nil);check(not slot.image.icon:IsShown())
end
do
 local m=C.Meter(host,{width=100,height=10,reverse=true,threshold=0})
 check(not m.fill:IsShown() and near(m.marker._x,99))
 m:SetValue(25,100,75)
 check(m.fill._x==75 and m.preview._w==50 and m._previewColor==T.good)
 check(not m:SetValue(25,100,75))
 m:SetWidth(200);check(m.preview._w==100)
 m:SetValue(50,100,25);check(m._previewColor==T.danger and m.fill._w==50)
 m:SetThreshold(nil);m:SetValue(100,100)
 check(not m.marker:IsShown() and not m.preview:IsShown() and m.fill._w==200)
 local v=C.Meter(host,{vertical=true,height=50,value=.5});check(v.fill._h==25)
 local data={.01,.99,.4,.6,.2}
 local p=C.RangePlot(host,{capacity=2,height=100})
 check(p:SetValues(data)==2 and p.parts[1]._h==98 and p.parts[2]._high==.6)
 check(p:SetValues(data)==0);p:SetValues({});check(not p.parts[1]:IsShown())
 p:SetValues(data);check(p.parts[1]:IsShown())
 local chart=C.ColumnChart(host,{capacity=2,height=100,values=data})
 check(chart.parts[1]._h==99 and chart.parts[2]._h==60)
 chart:SetValues({0,10},0,10);check(not chart.parts[1]:IsShown() and chart.parts[2]._h==100)
 local heat=C.Heatmap(host,{columns=3,rows=2})
 check(heat:SetValues({1,.5})==2 and heat:SetValues({1,.5})==0)
 check(heat:SetCell(1,0) and not heat:SetCell(1,0))
 bad(function() heat:SetCell(7,1) end)
 local line=C.Timeline(host,{lanes=2,capacity=3,width=100,start=10,finish=20})
 local events={{start=0,finish=12},{start=15,finish=25,lane=2,color="danger"},{start=26,finish=33}}
 line:SetIntervals(events)
 check(near(line.parts[1]._w,20) and line.parts[2]._w==50 and not line.parts[3]:IsShown())
 line:SetWindow(20,30);check(not line.parts[1]:IsShown() and line.parts[3]:IsShown())
 line:SetIntervals({});line:SetWindow(5,25);check(not line.parts[2]:IsShown())
 bad(function() line:SetIntervals({{start=1,finish=4,lane=3}}) end)
end
do
 local changes=0
 local function change() changes=changes+1 end
 local items={{value=1,label="one",color="good"},{value=2,label="two",color="blue"},{value=3,label="three",disabled=true,color="danger"}}
 local chips=C.ChipGroup(host,items,{value=1,width=220,onChange=change})
 check(chips:IsSelected(1) and chips:GetHeight()==T.chipHeight)
 chips:SetWidth(150);check(chips:GetHeight()==2*T.chipHeight+T.controlGap)
 click(chips.buttons[2]);click(chips.buttons[2]);click(chips.buttons[3])
 check(chips:IsSelected(2) and changes==1)
 chips:SetValue(1);check(changes==1 and chips:IsSelected(1))
 local sw=C.SwatchGroup(host,items,{multiple=true,onChange=change})
 click(sw.buttons[1]);click(sw.buttons[2]);click(sw.buttons[1])
 check(changes==4 and not sw.buttons[1].check:IsShown() and sw.buttons[2].check:IsShown())
 local built,freed=0,0
 local function build(page) built=built+1;page.Release=function() freed=freed+1 end end
 for _,item in ipairs(items) do item.build=build end
 local tabs=C.Tabs(host,items,{onChange=change})
 check(built==1 and tabs.value==1)
 click(tabs.buttons[2]);tabs:SetValue(1);click(tabs.buttons[3])
 check(built==2 and changes==5 and tabs.value==1 and not tabs.pages[2]:IsShown())
 tabs:Release();tabs:Release();check(freed==2 and not tabs:SetValue(2))
 local fold=C.Disclosure(host,"Section",{build=build,bodyHeight=120})
 check(not fold.body:IsShown() and built==2)
 click(fold.toggle);fold.body:SetHeight(132);check(fold:GetHeight()==T.sectionHeight+T.controlGap+132)
 click(fold.toggle);click(fold.toggle);check(built==3)
 local pages=C.Pagination(host,{pages=3,onChange=change})
 click(pages.prev);click(pages.next);pages:SetValue(3);click(pages.next)
 check(pages.value==3 and changes==6 and not pages.next:IsEnabled())
 pages:SetValue(1,0);check(pages.value==0 and not pages.prev:IsEnabled())
end
do
 local saved
 local input=C.ValidatedInput(host,{hint="H",live=true,value="x",validate=function(s) if #s<2 then return "short" end end,onCommit=function(s) saved=s end})
 input.box:SetText("a");input.box:Fire("OnEnterPressed")
 check(not saved and input.dirty and input.error=="short")
 input.box:Fire("OnEscapePressed");check(input.box:GetText()=="x" and input.help:GetText()=="H")
 input.box:SetText("OK");input.box:Fire("OnEnterPressed");check(saved=="OK" and not input.dirty)
 input:SetValue("fresh");check(saved=="OK" and not input.dirty)
 local row=C.FormRow(host,"Limit",function(p) return C.NumberStepper(p) end,{detail="Scale"})
 row.control:SetWidth(100);check(row.label:GetWidth()==row:GetWidth()-100-T.controlGap)
 local d=C.Delta(host,{inverse=true});d:SetValue(30,20)
 check(d.label:GetText()=="+10" and d.label._color==T.danger)
 local dialog=C.ConfirmDialog(host,{accept="Yes",cancel="No"})
 local answer
 local function save(v) answer=v end
 dialog:Open("Title","1",save);dialog.accept:Fire("OnMouseDown")
 dialog:Open("Next","2",save);dialog.accept:Fire("OnClick")
 check(answer==nil and dialog:IsShown() and dialog.scrim:IsShown())
 click(dialog.accept);check(answer and not dialog:IsShown() and not dialog.handler)
 dialog:Open("Again","3",save);click(dialog.close);check(answer==false)
 local state=C.StateView(host);state:SetState("loading","Busy")
 check(not state.action)
 state:SetState("error","Oops","Retry?","Go",save);click(state.action);check(answer==state)
 state:SetState("success","Done");check(not state.handler and not state.action:IsShown())
 state:Clear();check(not state:IsShown())
 local sk=C.Skeleton(host,{widths={1,.5},width=200});sk:SetWidth(120);check(sk.stripes[2]:GetWidth()==60)
end
do
 local paints,drops=0,0
 local grid=C.VirtualGrid(host,{columns=3,width=128,height=100,cellHeight=24,gap=2,
  render=function(c,i) c.data=i;paints=paints+1 end,
  recycle=function(c,i) check(c.data==i);c.data=nil;drops=drops+1 end})
 grid:SetCount(10000)
 local initial=paints
 check(initial==15 and grid:GetCell(15))
 grid:SetPixelOffset(16);check(paints==initial)
 grid:Fire("OnMouseWheel",-1);check(paints==initial+3 and drops==3 and not grid:GetCell(1))
 local seed=12345
 for pass=1,350 do
  seed=seed*16807%2147483647
  if pass%31==0 then grid:SetHeight(24+seed%270)
  elseif pass%17==0 then grid:SetCount(seed%75)
  elseif pass%23==0 then grid:SetCount(1000000)
  else grid:SetPixelOffset(seed%math.max(1,grid.maxOffset+1)) end
  local first=math.floor(grid.pixelOffset/grid.pitch)*grid.columns+1
  local last=math.min(grid.count,first+grid.capacity-1)
  check(first==grid.first and last==grid.last)
  for i=first,last do
   local cell=grid:GetCell(i)
   check(cell and cell.data==i and cell:IsShown(),"stale grid binding "..i)
   check(near(cell._gridY-grid.origin*grid.pitch,-math.floor((i-1)/grid.columns)*grid.pitch))
  end
  for _,cell in pairs(grid.cells) do check(not cell:IsShown() or cell.index and cell.index>=first and cell.index<=last) end
 end
 grid:SetCount(999);grid:EnsureVisible(999);check(grid:GetCell(999) and not grid:RefreshItem(1))
 grid:Clear();check(grid.maxOffset==0 and grid.count==0 and paints==drops)
 grid:Release();grid:SetCount(30);check(grid.count==0 and not grid.render and not grid.recycle)
 local flex=C.VirtualGrid(host,{width=218,minWidth=40,gap=4,render=function() end})
 flex:SetCount(12);check(flex.columns==5);flex:SetWidth(110);check(flex.columns==2)
end
do
 local result
 local function select(k) result=k end
 local tableView=C.DataTable(host,{{key="a",label="A",width=30,sortable=true},{key="b",label="B",width=70}},
  {rows={{a=1,b="test"},{a=2,b="ok"}},onSort=select})
 local label=tableView.grid:GetCell(1).labels.b
 check(label:GetText()=="test");local width=label:GetWidth()
 tableView:SetWidth(610);check(label:GetWidth()>width)
 click(tableView.header.buttons[1]);check(result=="a");tableView:Release()
 local tree=C.Tree(host,{items={{key="x",label="x",children={{key="y",label="y"}}}},onSelect=select})
 click(tree.grid:GetCell(1).button);check(tree.grid.count==2)
 click(tree.grid:GetCell(2).button);check(result=="y")
 tree:Toggle("x");check(tree.grid.count==1 and not tree.flat[2]);tree:Release()
 local palette=C.CommandPalette(host,{items={{key=1,label="A"},{key=2,label="B"},{key=3,label="BB",disabled=true}},onSelect=select})
 local button=palette.grid:GetCell(1).button
 button:Fire("OnMouseDown");palette.search.box:SetText("B")
 button:Fire("OnClick");check(result=="y")
 palette.search.box:Fire("OnEnterPressed");check(result==2 and palette.grid.count==2)
 palette.search.box:SetText("BB");palette.search.box:Fire("OnEnterPressed");check(result==2)
 palette:Clear();check(palette.grid.count==0 and #palette.flat==0);palette:Release()
 local log=C.LogView(host,{height=60,rowHeight=30,capacity=4})
 log:AppendBatch({"a","b","c","d"});check(log.grid.pixelOffset==60)
 log.grid:SetPixelOffset(30);log:Append("e");check(log.grid.pixelOffset==0 and log.grid:GetCell(1).label:GetText()=="b")
 log:AppendBatch({"q","r","s","t","u"});check(log.count==4 and log.grid:GetCell(1).label:GetText()=="r")
 log:Release();check(not next(log.lines) and not next(log.colors))
end
local weak=setmetatable({},{__mode="v"})
local function lease()
 local token={};weak[1]=token
 local function capture() return token end
 local t=C.Tree(host,{items={{key=1,label="x",payload=token}},onSelect=capture})
 t:Release()
 local g=C.VirtualGrid(host,{render=capture,recycle=capture,owner=token})
 g:SetCount(12);g:Release()
 local f=C.DataTable(host,{{key="name",label="Name",width=20}},{format=capture,onSort=capture,rows={{name="A"}}})
 f:Release()
 local dialog=C.ConfirmDialog(host);dialog:Open("","",capture);dialog:Hide()
 local inputs=#ui.inputs
 local edit=C.ValidatedInput(host,{validate=capture,onCommit=capture});edit:Release();edit:Release()
 local palette=C.CommandPalette(host,{match=capture,onSelect=capture});palette:Release()
 check(#ui.inputs==inputs,"dead EditBoxes stayed in the focus registry")
 local fold=C.Disclosure(host,"title",{onChange=capture,build=capture});fold:Release()
 local pick=C.ChipGroup(host,{{value=1,label="A"}},{onChange=capture});pick:Release()
 local view=C.StateView(host);view:SetState("error","x","y","Retry",capture);view:Release()
end
lease();collectgarbage("collect");collectgarbage("collect")
check(weak[1]==nil,"released views retained data")
do
 local g=C.VirtualGrid(host,{width=200,height=100,columns=1,cellHeight=20,gap=0,render=function() end})
 g:SetCount(300);g:EnsureVisible(6)
 check(g.pixelOffset==20 and g:GetCell(2) and g:GetCell(6))
 g:SetCount(300,"end");check(g:GetCell(300));g:Release()
 local log=C.LogView(host,{height=200,rowHeight=20,capacity=500})
 local render=counter(log.grid,"render")
 for i=1,100 do log:Append(i) end
 check(render()==100 and log.grid:GetCell(100).label:GetText()=="100","append repainted old rows")
 log.grid:SetPixelOffset(0);log:AppendBatch({101,102,103})
 check(render()==111,"append disturbed the history viewport")
 local commands={}
 for i=1,100 do commands[i]={key=i,label="command "..i} end
 local p=C.CommandPalette(host,{items=commands})
 p.grid:SetPixelOffset(1200)
 local edits=counter(p.grid,"render")
 p.search.box:SetText("command")
 check(edits()==p.grid.capacity,"filter repainted two viewports")
 p:Release()
 local a={key="a",label="A",children={{key="b",label="B",children={{key="c",label="C"}}}}}
 local t=C.Tree(host,{items={a,{key="z",label="Z"}}})
 local b=t.grid:GetCell(1).button
 b:Fire("OnEnter");b:Fire("OnClick")
 check(b._inside and t.flat[2].key=="b")
 t:Toggle("b");t:Toggle("a")
 check(t.flat[2].key=="z" and not t:Toggle("b"))
 t:Toggle("a");check(t.flat[3].key=="c" and t.flat[4].key=="z")
 local colors={}
 for i=1,16 do colors[i]={value=i,color="blue"} end
 local nodes=#S.nodes
 local sw=C.SwatchGroup(host,colors)
 for i=1,16 do click(sw.buttons[i]) end
 check(#S.nodes-nodes==65,"swatches grew on interaction")
 local square=C.IconButton(host,"go-left",32,nil,{classes="rounded-none bg-card hover:bg-hover label-content icon-tint"})
 check(#square.fill.regions==1,"rounded-none materialized hidden corners")
 local button=C.Button(host,"change",84,nil,{classes="bg-card hover:bg-hover"})
 local record=button.styleController.records.surface
 C.Classes(button,"bg-selected hover:bg-card")
 check(button.styleController.records.surface==record and button.fill.color==T.selected)
 button:Fire("OnEnter");check(button.fill.color==T.surfaceLow)
 C.Classes(button,"rounded-none");check(not button.styleController.records.surface)
end
local function ephemeral(motion)
 local n=#S.nodes
 local temp=CreateFrame("Frame")
 weak[2]=temp
 S.nodes[n+1]=nil
 motion:Reveal(temp,"CENTER",nil,"CENTER",1,2,3,4,.1)
 motion:Tick(.2)
 motion:Rect(temp,10,2,40,50,0);motion:Rect(temp,15,8,30,42,.1)
 motion:Tick(.2)
end
local animated=L:CreateContext()
ephemeral(animated.Motion);collectgarbage("collect");collectgarbage("collect")
check(not weak[2],"idle motion retained an external region")
assert(loadfile("examples/workbench.lua"))("Examples",ns)
local demo=ns.BuildWorkbench(ui,host)
demo.pages.gallery.grid:EnsureVisible(10000)
check(demo.pages.gallery.grid:GetCell(10000))
click(demo.buttons[2]);demo.pages.history:Update(82,64)
click(demo.buttons[3]);demo.pages.settings.edit.box:SetText("示例");check(demo.pages.settings.edit:Commit())
demo:Release();check(demo.pages.gallery.grid.released)
check(ui.Motion:Count()==0 and not ui.Motion.running)
print("Scenarios passed",checks,"checks")
