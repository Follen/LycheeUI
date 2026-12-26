-- Probe delivery order separately from the installed client. Only the
-- EditBox stub changes. The library is loaded through its normal XML.
local S=dofile("tests/stubs.lua");S.Install()
local L=dofile("tests/load.lua")("Inputs",{},arg[1] and arg[1].."/" or "")
local make=CreateFrame
local mode
local function write(box,v)
 assert(not box.secureText,"wrote a borrowed input")
 box.writes=box.writes+1
 if box.reject then error("rejected text") end
 local s=tostring(v)
 box.text=box.limit and s:sub(1,box.limit) or s
 if mode=="sync" or mode=="both" then box:Fire("OnTextChanged",false) end
 if mode=="later" or mode=="both" then box.pending=true end
 if mode=="set" or mode=="both" then box:Fire("OnTextSet") end
end
local function flush(box)
 if box.pending then box.pending=nil;box:Fire("OnTextChanged",false) end
end
local function show(region,flag)
 region.shows=region.shows+1
 if flag then region:Show() else region:Hide() end
end
function CreateFrame(kind,...)
 local box=make(kind,...)
 if kind=="EditBox" then box.SetText=write;box.writes=0 end
 return box
end
local function checkInput(C)
 local changes,query,typed=0
 local search=C.SearchBox(UIParent,212,"Search",function(text,self,user)
  assert(self.box:GetText()==text)
  assert(self.clear:IsShown()==(text~="") and self.placeholder:IsShown()==(text==""))
  changes,query,typed=changes+1,text,user
  if text=="redirect" then self:SetValue("result") end
 end)
 local box=search.box
 local clear,hint=search.clear,search.placeholder
 local hooks=0
 box:HookScript("OnTextChanged",function() hooks=hooks+1 end)
 hint.SetShown,clear.SetShown=show,show
 hint.shows,clear.shows=0,0
 local function state(text,n)
  local function check()
   assert(box:GetText()==text and clear:IsShown()==(text~="") and hint:IsShown()==(text==""),mode.." display "..text)
   assert(changes==n,mode.." expected "..n.." callbacks, got "..changes)
  end
  check();flush(box);check()
 end
 state("",0)
 assert(search:SetValue("saved"));state("saved",0)
 assert(not search:SetValue("saved") and box.writes==1)
 search:SetValue("A");search:SetValue("B");state("B",0)
 box.limit=3;search:SetValue("longer");state("lon",0);box.limit=nil
 assert(hooks==((mode=="both" and 7) or (mode=="sync" and 4) or (mode=="later" and 3) or 0),mode.." native hooks must not be replayed")
 box:UserType("team");state("team",1);assert(query=="team" and typed)
 box:Fire("OnTextChanged",true);state("team",1)
 assert(hint.shows==1 and clear.shows==1,mode.." redundant visibility writes")
 clear:Fire("OnClick");state("",2);assert(query=="" and typed==false)
 clear:Fire("OnClick");state("",2)
 box:UserType("team");state("team",3)
 box:SetText("external");state("external",4);assert(query=="external" and not typed)
 box:SetText("external");state("external",4)
 search:SetValue("");state("",4)
 box:UserType("redirect");state("result",5)
 search:SetValue("fast");box:UserType("typed");state("typed",6);assert(query=="typed" and typed)
 box.reject=true
 assert(not pcall(search.SetValue,search,"oops"))
 box.reject=nil;box:UserType("ok");state("ok",7)
 search:SetValue("pending");search:Release();search:Release()
 flush(box);box:UserType("ignored")
 assert(changes==7 and box.SetText==write and not search:SetValue("closed"))
end
local function checkFields(C)
 for _,multi in ipairs({false,true}) do
  local field=C.Edit(UIParent,210,80,multi)
  assert(field.box.SetText==write and not field.box:GetScript("OnTextChanged"))
  field.clear=function() error("unrelated field member") end
  field:SetValue("initial");field:SetPlaceholder("Type")
  assert(field.box._lycheeText==nil,"a placeholder must not retain multiline contents")
  field.box:SetFocus();field.box:Fire("OnEscapePressed");assert(not field.box:HasFocus())
  assert(not field.placeholder:IsShown())
  field.box:SetText("");assert(field.placeholder:IsShown())
  field.box:UserType("new");flush(field.box);assert(not field.placeholder:IsShown())
  field:SetValue("");assert(field.placeholder:IsShown());field:Release()
 end
 local last,calls=nil,0
 local number=C.Number(UIParent,212,nil,function(text) last=text;calls=calls+1 end)
 number:SetPlaceholder("Enter number");number:SetValue(12);flush(number.box)
 assert(number.box:GetText()=="12" and calls==0 and not number.placeholder:IsShown())
 number.box:SetText("15");flush(number.box);assert(calls==1 and last=="15")
 number.box:UserType("");flush(number.box);assert(calls==2 and last=="" and number.placeholder:IsShown())
 number:Release()
 local validations,commits=0,0
 local entry=C.ValidatedInput(UIParent,{placeholder="Type",live=true,value="abc",
  validate=function(text) validations=validations+1;if #text<2 then return "short" end end,
  onCommit=function() commits=commits+1 end})
 local box=entry.box
 flush(box);assert(not entry.dirty and validations==0 and not entry.field.placeholder:IsShown())
 box:UserType("x");flush(box);assert(entry.error=="short" and entry.dirty and validations==1)
 entry:SetValue("");flush(box);assert(not entry.error and not entry.dirty and validations==1 and entry.field.placeholder:IsShown())
 box:UserType("x");entry:Revert();flush(box)
 assert(not entry.error and not entry.dirty and validations==2 and entry.field.placeholder:IsShown())
 box:SetText("saved");flush(box);assert(entry.dirty and validations==3 and not entry.error)
 assert(entry:Commit());assert(commits==1 and not entry.dirty)
 box.limit=3;entry:SetValue("clipped");flush(box)
 assert(entry.value=="cli" and not entry.dirty and commits==1 and validations==4)
 entry:Release();flush(box)
 assert(entry.value=="" and box:GetText()=="" and not entry.dirty and not entry.error)
 local picker=C.ColorPicker(UIParent,{mode="channels",value={0,1,0},alpha=false})
 local hex=picker.field.box
 local r,g,b=hex:GetTextColor()
 hex:SetFocus();hex:UserType("#zz");assert(hex._color==picker._ui._tokens.danger)
 hex:ClearFocus();flush(hex)
 local nr,ng,nb=hex:GetTextColor()
 assert(hex:GetText()=="#00FF00" and nr==r and ng==g and nb==b)
 picker:Release()
 local input=C.Edit(UIParent,218);input:SetPlaceholder("local")
 local borrowed=CreateFrame("EditBox",nil,UIParent)
 borrowed.secureText=true
 borrowed.GetText=function() error("read a borrowed input") end
 local lease=C.NativeInput(input,borrowed)
 assert(input.box==borrowed and not input:SetValue("must not write") and borrowed.SetText==write)
 lease:Release();input:SetValue("restored")
 assert(input.box:GetText()=="restored" and not input.placeholder:IsShown())
 input:Release()
end
local function checkOwnership(C)
 local notifications=0
 local field=C.SearchBox(UIParent,220,"Type",function() notifications=notifications+1 end)
 local box=field.box
 local original=box.SetText
 local wrapped=function(self,value) original(self,value) end
 box.SetText=wrapped
 field:SetValue("saved");flush(box)
 assert(notifications==0 and field.clear:IsShown())
 local borrowed=CreateFrame("EditBox",nil,UIParent)
 borrowed.secureText=true
 borrowed.GetText=function() error("read a borrowed search input") end
 local lease=C.NativeInput(field,borrowed)
 field.clear:Fire("OnClick")
 assert(not field:SetValue("skip") and box:GetText()=="saved")
 lease:Release()
 field.clear:Fire("OnClick");flush(box);assert(notifications==1)
 field:Release()
 assert(box.SetText==wrapped and box._lycheeEdit==nil)
 box:SetText("after release");flush(box)
 assert(box:GetText()=="after release" and notifications==1)
 local reentrant=C.SearchBox(UIParent,220,"Type",function(_,self)
  notifications=notifications+1
  self:Release()
 end)
 reentrant.box:SetText("discard");flush(reentrant.box)
 assert(reentrant.released and notifications==2)
end
local function checkSetText(ui)
 local count=0
 local field=ui.C.SearchBox(UIParent,220,"Type",function(text,self)
  count=count+1
  if text=="redirect" then self:SetValue("") end
 end)
 local box=field.box
 ui:SetText(box,"word");flush(box)
 ui:SetText(box,"word");assert(count==1 and box.writes==1)
 field.clear:Fire("OnClick");flush(box)
 ui:SetText(box,"word");flush(box)
 assert(count==3 and box:GetText()=="word" and field.clear:IsShown())
 ui:SetText(box,"redirect");flush(box)
 ui:SetText(box,"redirect");flush(box)
 assert(count==5 and field.placeholder:IsShown() and not field.clear:IsShown())
 field:Release()
 local plain=ui.C.Edit(UIParent,200)
 ui:SetText(plain.box,"old")
 plain.box:UserType("typed")
 ui:SetText(plain.box,"old")
 assert(plain.box:GetText()=="old")
 plain:Release()
 -- Repeated label writes keep the old cache and each kind of owner still
 -- receives its first invalidation, even if it is attached after creation.
 local label=ui.C.Text(UIParent,"initial")
 local invalidations=0
 local owner={Invalidate=function(_,reason)
  assert(reason=="text");invalidations=invalidations+1
 end}
 for i,key in ipairs({"_lycheeBoxLayout","_lycheeLayoutFields","_lycheeLayoutInputs"}) do
  label[key]=i==1 and owner or i==2 and {width=owner} or {[owner]=true}
  ui:SetText(label,i);ui:SetText(label,i)
  assert(invalidations==i)
  label[key]=nil
 end
end
local function checkLists(C)
 local palette=C.CommandPalette(UIParent,{items={{key=1,label="Red"},{key=2,label="Blue"}}})
 local f=palette.search
 for i=1,2 do
  f.box:UserType("Red");assert(palette.grid.count==1 and palette.flat[1].key==1)
  f.clear:Fire("OnClick");assert(palette.grid.count==2);flush(f.box);assert(palette.grid.count==2)
 end
 palette:Clear();flush(f.box);assert(palette.grid.count==0)
 palette:Release()
 local menu=C.MultiSelect(UIParent,{{value=1,label="Red"},{value=2,label="Blue"}})
 for i=1,2 do
  menu:Fire("OnClick");assert(menu.expanded)
  local search=menu.search
  assert(search.placeholder:IsShown() and not search.clear:IsShown())
  search.box:UserType("Blue");assert(menu.list.rows[1].title:GetText()=="Blue")
  menu:Close();flush(search.box)
  assert(search.box:GetText()=="" and search.placeholder:IsShown() and not search.clear:IsShown())
 end
 menu:Release()
end
for _,delivery in ipairs({"sync","later","none","set","both"}) do
 mode=delivery
 local ui=L:CreateContext({reducedMotion=true})
 checkInput(ui.C)
 checkFields(ui.C)
 checkOwnership(ui.C)
 checkSetText(ui)
 checkLists(ui.C)
 assert(#ui.inputs==0 and ui.Motion:Count()==0)
 -- Changing the declared product alone must not change delivery semantics.
 for _,toc in ipairs({120107,120105,120100,16001,50504,11509,20506,38002,99999}) do
  local context=L:CreateContext({clientAPI={GetBuildInfo=function() return "fixture","mock",nil,toc end},reducedMotion=true})
  assert(context.Client.interface==toc and context.Client.listed==(toc~=99999))
  checkInput(context.C)
  assert(#context.inputs==0 and context.Motion:Count()==0)
 end
 print("Input events passed",mode)
end
