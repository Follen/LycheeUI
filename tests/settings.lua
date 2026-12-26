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
local api={}
local ui=L:CreateContext({clientAPI=api,reducedMotion=true})
local other=L:CreateContext({clientAPI={},reducedMotion=true})
local C=ui.C
local function click(b)
 b:Fire("OnMouseDown","LeftButton")
 b:Fire("OnMouseUp","LeftButton")
 b:Fire("OnClick","LeftButton")
end
local function hide(u) u:Hide() end
local function resume(u) u:Resume() end
local a=C.Button(UIParent,"Open",120)
local b=other.C.Button(UIParent,"Open",120)
do
 local closes=0
 local p=C.Popover(a,{width=210,onClose=function() closes=closes+1 end})
 local p2=other.C.Popover(b)
 a:SetScale(2)
 function a:GetLeft() return 800 end
 function a:GetBottom() return 12 end
 function a:GetTop() return 52 end
 assert(p:Open() and p:IsShown() and p.catcher:IsShown())
 local point,anchor,relative,x=p:GetPoint()
 assert(point=="BOTTOMLEFT" and anchor==a and relative=="TOPLEFT" and x==-90)
 assert(p:GetScale()==2 and p2:Open())
 click(p.catcher)
 assert(not p:IsShown() and not p.catcher:IsShown() and p2:IsShown() and closes==1)
 p:Toggle();a:Hide();assert(not p:IsShown() and not p:Open())
 a:Show();p:Open()
 local replacement=C.Popover(a)
 replacement:Open()
 assert(not p:IsShown() and closes==3)
 hide(ui);assert(not replacement:IsShown() and p2:IsShown() and not p:Open())
 resume(ui);replacement:Release();p:Release();p2:Release()
 assert(not p:Open())
end
do
 local q=C.NotificationQueue(UIParent,{capacity=2,duration=2})
 local pinned=C.NotificationQueue(a,{duration=0})
 q:Push("First","a");q:Push("Next","b");q:Push("Updated","b")
 assert(q:Count()==2 and q.notice.text:GetText()=="First")
 q:Push("Last","c")
 assert(q:Count()==2 and q.notice.text:GetText()=="Updated")
 pinned:Push("Stay")
 assert(ui.Motion:Count()==1)
 q.notice.mouseOver=true;ui.Motion:Tick(3);q.notice.mouseOver=false
 assert(q:Count()==2)
 ui.Motion:Tick(1)
 hide(ui);ui.Motion:Tick(5)
 assert(not q.notice:IsShown() and ui.Motion:Count()==0)
 resume(ui);ui.Motion:Tick(1.1)
 assert(q:Count()==1 and q.notice.text:GetText()=="Last")
 q:Hide();assert(ui.Motion:Count()==0)
 q:Show();assert(ui.Motion:Count()==1)
 click(q.notice.close)
 assert(q:Count()==0 and not q.notice:IsShown() and ui.Motion:Count()==0)
 assert(pinned:Count()==1)
 pinned:Push("Timed",nil,1);pinned:Dismiss();q:Push("Also timed",nil,1)
 assert(ui.Motion:Count()==1)
 ui.Motion:Tick(1.1);assert(q:Count()==0 and pinned:Count()==0 and ui.Motion:Count()==0)
 q:Release();pinned:Release();assert(not q:Push("Released"))
end
print("settings: overlays OK")


do
 local items={{value="red",label="Red",selected=true},{value="locked",label="Red 2",disabled=true},
  {value="blue",label="Blue",keywords="海洋[蓝]"}, {value="green",label="Green"}}
 local seen={}
 local f=C.MultiSelect(UIParent,items,{rows=2,onChange=function(k,v) seen[#seen+1]={k,v} end})
 assert(f:IsSelected("red") and f.label:GetText()=="Red")
 assert(#ui.inputs==0)
 click(f);assert(f.expanded and f.search.box:HasFocus() and f.list.rows[1].check:IsShown())
 click(f.list.rows[2]);assert(#seen==0 and not f:IsSelected("locked"))
 f.search.box:UserType("[蓝]")
 assert(f.list.rows[1].title:GetText()=="Blue")
 click(f.list.rows[1])
 assert(f.expanded and seen[1][1]=="blue" and seen[1][2] and f:IsSelected("red"))
 assert(f:GetValues()[2]=="blue" and f.list.rows[1].check:IsShown())
 f.search.box:UserType("nonexistent")
 assert(f.empty:IsShown())
 f.search.box:Fire("OnEnterPressed");assert(#seen==1)
 click(f.search.clear)
 local row=f.list.rows[1]
 row:Fire("OnMouseDown","LeftButton");f.search.box:UserType("GrEEn")
 row:Fire("OnMouseUp","LeftButton");row:Fire("OnClick","LeftButton")
 assert(#seen==1 and not f:IsSelected("green"))
 click(f.search.clear)
 f.search.box:Fire("OnKeyDown","DOWN")
 f.search.box:Fire("OnEnterPressed")
 assert(#seen==2 and seen[2][1]=="blue" and not seen[2][2])
 f.search.box:Fire("OnEscapePressed")
 assert(not f.expanded and not f.search.box:HasFocus())
 f:SetValue("green",true);assert(f:IsSelected("green") and #seen==2)
 assert(not pcall(f.SetItems,f,{{value=1},{value=1}}))
 assert(f:IsSelected("green") and not items[4].selected)
 click(f)
 local many={}
 for i=1,1000 do many[i]={value=i,label=tostring(i)} end
 f:SetItems(many)
 f.list:Fire("OnMouseWheel",-1)
 assert(f.list.rows[1].title:GetText()=="3")
 click(f.list.rows[1])
 assert(f:IsSelected(3))
 local nodes=#S.nodes
 for i=1,20 do f.list:Fire("OnMouseWheel",-1) end
 assert(f.list.rows[1].title:GetText()=="43" and #S.nodes==nodes)
 hide(ui);assert(not f.expanded and not f.search.box:HasFocus())
 resume(ui);f:Release();f:Release()
 assert(#ui.inputs==0 and not f:Open())
 local icons=C.IconPicker(a,{{value="star",sprite="favorite-on"},{value="file",texture=123}},
  {value="star"})
 assert(icons.value=="star")
 click(icons);click(icons.list.rows[2])
 assert(not icons.expanded and icons.value=="file" and icons.preview.texture:GetTexture()==123)
 icons:SetValue("star");assert(icons.preview.texture:GetTexture()~=123)
 icons:Release();assert(#ui.inputs==0)
end
print("settings: selection OK")

do
 local changes=0
 local f=C.KeyRecorder(a,{value="Q",onChange=function() changes=changes+1 end})
 local g=other.C.KeyRecorder(b)
 local second=C.KeyRecorder(a)
 api.IsControlKeyDown=function() return true end
 click(f.record);click(g.record)
 assert(f:IsRecording() and g:IsRecording())
 f:Fire("OnKeyDown","LSHIFT");f:Fire("OnKeyDown","RALT");f:Fire("OnKeyUp","RALT")
 f:Fire("OnKeyDown","K")
 assert(f:GetValue()=="CTRL-SHIFT-K" and changes==1 and not f:IsRecording() and g:IsRecording())
 g:Fire("OnKeyDown","LALT");g:Fire("OnKeyDown","Z")
 assert(g:GetValue()=="ALT-Z")
 click(f.record);f:Fire("OnKeyDown","ESCAPE")
 assert(changes==1 and f:GetValue()=="CTRL-SHIFT-K")
 click(f.record);click(second.record)
 assert(second:IsRecording() and not f:IsRecording())
 second:Hide();assert(not second:IsRecording())
 click(f.clear);assert(f:GetValue()==nil and changes==2)
 f:SetValue("F1");click(f.record);f:Fire("OnKeyDown","DELETE")
 assert(f:GetValue()==nil and changes==3)
 click(f.record);hide(ui);f:Fire("OnKeyDown","X")
 assert(not f:IsRecording() and changes==3)
 resume(ui);f:Start();f:Release();assert(not f:IsRecording() and not f:Start())
 g:Release();second:Release()
end
print("settings: key recording OK")

do
 local changes=0
 local f=C.ColorPicker(UIParent,{value={0,1,0,.5},onChange=function(c)
  changes=changes+1;c[1]=42
 end})
 local box=f.field.box
 assert(box:GetText()=="#00FF0080")
 f.channels[1].slider:SetValue(255)
 assert(f:GetValue()[1]==1 and box:GetText()=="#FFFF0080" and changes==1)
 box:SetFocus();box:UserType("#bad");box:Fire("OnEnterPressed")
 assert(box:HasFocus() and changes==1 and box:GetText()=="#bad")
 box:Fire("OnEscapePressed");assert(box:GetText()=="#FFFF0080")
 box:SetFocus();box:UserType("0000ff");box:Fire("OnEnterPressed")
 assert(box:GetText()=="#0000FF80" and changes==2 and f:GetValue()[4]==.5)
 box:SetFocus();box:UserType("#D00D0000");box:Fire("OnEnterPressed")
 assert(f:GetValue()[4]==0 and changes==3 and f.channels[2]:GetValue()==13)
 f:SetValue("primary")
 assert(not pcall(f.SetValue,f,{0,0,0/0}) and changes==3)
 f:Release();assert(#ui.inputs==0)
 local g=C.GradientPicker(a,{from={1,0,0},to={0,0,1},onChange=function(left,right,axis)
  changes=changes+1
 end})
 local r,green,blue,alpha=g:Sample(.25)
 assert(r==.75 and green==0 and blue==.25 and alpha==1)
 click(g.ends.buttons[2])
 assert(g.editor.field.box:GetText()=="#0000FFFF")
 g.editor.channels[2].slider:SetValue(255)
 local left,right=g:GetValue()
 assert(left[2]==0 and right[2]==1 and changes==4)
 click(g.swap);click(g.direction)
 local start,finish,axis=g:GetValue()
 assert(axis=="VERTICAL" and start[2]==1 and finish[1]==1 and changes==6)
 g:SetWidth(410)
 assert(not pcall(g.SetValue,g,"primary","text","wrong"))
 local nodes=#S.nodes
 for i=10,100 do g.editor.channels[3].slider:SetValue(i) end
 assert(#S.nodes==nodes)
 g:Release();assert(#ui.inputs==0)
end
print("settings: color and gradient OK")

do
 local groups={{value="A",items={{value=1},{value=2},{value=3}}},{value="B"},{value="C",items={{value=4}}}}
 local moves={}
 local x,y=0,0
 api.GetCursorPosition=function() return x,y end
 local f=C.ReorderList(UIParent,groups,{height=320,onMove=function(...) moves[#moves+1]={...} end})
 local rows=f.list.rows
 local function position(key,g,i)
  local group,index=f:GetPosition(key)
  assert(group==g and index==i,"unexpected order of "..key)
 end
 click(rows[2].down);position(1,"A",2)
 assert(moves[1][1]==1 and moves[1][2]=="A" and moves[1][3]==2 and moves[1][5]==1)
 assert(groups[1].items[1].value==1)
 click(rows[4].down);position(3,"B",1)
 click(rows[5].up);position(3,"A",3)
 local count=#moves
 assert(f:Move(3,"A",1) and not f:Move(3,"A",4))
 assert(#moves==count)
 position(3,"A",1)
 f.list:SetScale(1.5)
 local function point(at)
  x,y=30,(f.list:GetTop()-f.list.rowHeight*at)*f.list:GetEffectiveScale()
 end
 local source=rows[2]
 point(1.5);source:Fire("OnDragStart","LeftButton")
 point(4.2);ui.Motion:Tick(.02)
 assert(f.marker:IsShown())
 source:Fire("OnDragStop","LeftButton")
 assert(not f.marker:IsShown() and #moves==count+1)
 position(3,"B",1)
 assert(f:GetItems()[2].items[1].value==3)
 source=rows[2];source:Fire("OnDragStart","LeftButton")
 x=-1;source:Fire("OnDragStop","LeftButton")
 position(2,"A",1)
 source:Fire("OnDragStart","LeftButton");point(2.8)
 source:Fire("OnDragStop","LeftButton")
 position(2,"A",2)
 source:Fire("OnDragStart","LeftButton");point(6.5)
 hide(ui);source:Fire("OnDragStop","LeftButton")
 position(1,"A",1);assert(not f.marker:IsShown() and ui.Motion:Count()==0)
 resume(ui)
 f:SetHeight(120)
 point(1.5);source=rows[2];source:Fire("OnDragStart","LeftButton")
 point(2.98);ui.Motion:Tick(.5)
 assert(f.list.pixelOffset>0)
 api.IsMouseButtonDown=function() return false end
 ui.Motion:Tick(.01)
 position(1,"C",1)
 local committed=#moves
 source:Fire("OnDragStop","LeftButton")
 assert(#moves==committed and ui.Motion:Count()==0)
 api.IsMouseButtonDown=nil
 local current=f:GetItems()
 assert(not pcall(f.SetItems,f,{{value=1,items={{value=1},{value=1}}}}))
 assert(current[3].items[1].value==1)
 f:SetItems(groups);source=rows[2]
 source:Fire("OnDragStart","LeftButton")
 f:Release();assert(not f.marker:IsShown() and ui.Motion:Count()==0)
 local noCursor=other.C.ReorderList(b,groups,{height=80})
 noCursor:SetHeight(320)
 assert(noCursor.list.rows[7] and noCursor.list.rows[7].title:GetText()=="4")
 local first=noCursor.list.rows[2]
 first:Fire("OnDragStart","LeftButton")
 noCursor.list.rows[5].mouseOver=true
 first:Fire("OnDragStop","LeftButton")
 assert(noCursor:GetPosition(1)=="B")
 noCursor:Release()
end
print("settings: grouped reordering OK")

do
 assert(C.Snap(-12,10,2)==-10 and C.Snap(-13,10,2)==-13)
 assert(C.Snap(24,10,1,3)==23)
 local parent=CreateFrame("Frame",nil,UIParent);parent:SetSize(200,180)
 local buttons={}
 for i=1,4 do buttons[i]=C.Button(parent,"",40) end
 assert(C.RadialLayout(parent,buttons)==70)
 local _,_,_,x,y=buttons[2]:GetPoint()
 assert(math.abs(x-70)<.001 and math.abs(y)<.001)
 C.RadialLayout(parent,buttons,{radius=60,sweep=180,clockwise=false})
 local _,_,_,x2,y2=buttons[4]:GetPoint()
 assert(math.abs(x2)<.001 and math.abs(y2+60)<.001)
 assert(buttons[4]:GetNumPoints()==1)
end
print("settings: placement OK")

-- Exercise both native paths with an injected API. No client globals are needed.
do
 local created=0
 local client={CreateColor=function(...) created=created+1;return {...} end}
 local ctx=L:CreateContext({clientAPI=client,liveColors=true})
 local g=ctx.C.GradientPicker(UIParent,{alpha=false})
 assert(#g.editor.channels==3 and not g.preview:IsShown() and created==0)
 g.editor:SetAlpha(.5)
 g.editor:SetValue({1,0,0,.2})
 assert(g.editor.field.box:GetText()=="#FF0000" and g.editor:GetValue()[4]==1)
 assert(g.strips[1].fill[1]==ctx.Theme.primary[1] and g.strips[#g.strips].fill[3]==ctx.Theme.blue[3])
 g:Release()
 local proto=getmetatable(UIParent)
 function proto:SetGradientAlpha(axis,...) self.gradient={axis,...} end
 g=ctx.C.GradientPicker(UIParent,{axis="VERTICAL",from={1,0,0,.25}})
 assert(g.preview:IsShown() and g.preview.gradient[1]=="VERTICAL" and g.preview.gradient[5]==.25)
 g:Release()
 function proto:SetGradient(axis,a,b) self.native={axis,a,b} end
 g=ctx.C.GradientPicker(UIParent,{to={.5,1,0}})
 assert(g.preview.native[3][1]==.5 and g.preview.native[3][4]==1 and created>0)
 local picker=ctx.C.MultiSelect(UIParent,{{value="x",selected=true},{value="y"}})
 click(picker)
 local q=ctx.C.NotificationQueue(UIParent);q:Push("Hello")
 local key=ctx.C.KeyRecorder(UIParent)
 ctx:SetFont("otherFont",1.1)
 local old=picker.list.rows[1].title.color[2]
 ctx:SetColors({match={.1,.8,.6,1}})
 assert(picker.list.rows[1].title.color[2]==old)
 ctx:SetColors({selectedText={.1,.75,.6,1}})
 assert(picker.list.rows[1].title.color[2]==.75)
 click(key.record)
 hide(ctx);assert(not key:IsRecording() and not picker.expanded and ctx.Motion:Count()==0)
 resume(ctx);ctx.Motion:Tick(5);assert(q:Count()==0)
 q:Release();picker:Release();key:Release();g:Release()
 assert(#ctx.inputs==0 and ctx.Motion:Count()==0)
 proto.SetGradient,proto.SetGradientAlpha=nil,nil
end
print("settings: native fallback, live theme and lifecycle OK")

if arg[2] then
 local guide=assert(io.open(arg[2],"r"))
 local sample={}
 for block in guide:read("*a"):gmatch("```lua\n(.-)\n```") do sample[#sample+1]=block end
 guide:close()
 assert(#sample==2)
 local example=assert(loadstring(table.concat(sample,"\n")..[[
  return choices,icons,keys,order,color,bar,gradient,button,popup,tools,notices
 ]]))
 local choices,icons,keys,order,color,bar,gradient,button,popup,tools,notices=example("Example",ns)
 click(choices);click(choices.list.rows[2]);choices:Close()
 assert(notices.notice.text:GetText()=="pins, notes")
 color.channels[1].slider:SetValue(23);assert(bar.fill.fill[1]==23/255)
 click(button);assert(popup:IsShown())
 click(tools[3]);assert(not popup:IsShown())
 notices:Dismiss();assert(notices.notice.text:GetText()=="save")
 for _,widget in ipairs({choices,icons,keys,order,color,gradient,popup,notices}) do widget:Release() end
 print("settings: bilingual examples OK")
end
