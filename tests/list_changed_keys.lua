-- Run from LycheeUI: lua tests/list_changed_keys.lua
local S=dofile("tests/stubs.lua");S.Install()
local manifest=assert(io.open("embeds.xml","r"));local xml=manifest:read("*a");manifest:close()
local private={}
for file in xml:gmatch('<Script file="([^"]+)"') do assert(loadfile(file))("ListChangedKeys",private) end

local checks=0
local function check(value,message) checks=checks+1;assert(value,message) end
local function recorder(ctx,labels)
 local calls,keys=0,{}
 local function render(row,key)
  calls=calls+1
  keys[key]=(keys[key] or 0)+1
  ctx:SetText(row.title,labels and labels[key] or ("Item "..tostring(key)))
 end
 local function reset() calls=0;keys={} end
 local function stats() return calls,keys end
 return render,reset,stats
end

local ctx=LycheeUI2:CreateContext({reducedMotion=true})
local parent=CreateFrame("Frame",nil,UIParent);parent:SetSize(400,300)

-- 1. Backward compatibility (omitting changedKeys) + cache hit skip + dirty key redraw
do
 local labels={[1]="One",[2]="Two",[3]="Three",[4]="Four",[5]="Five",[6]="Six"}
 local render,reset,stats=recorder(ctx,labels)
 -- height=120, rowHeight=40 => capacity=3, visible=4 (rows 1..4)
 local list=ctx.C.List(parent,300,120,40)
 local ids={1,2,3,4,5,6}
 list:SetItems(ids,render)
 local calls,keys=stats()
 check(calls==4 and keys[1]==1 and keys[2]==1 and keys[3]==1 and keys[4]==1,"initial SetItems renders all visible rows")

 -- Omitting changedKeys keeps full 10001 behavior
 reset();list:SetItems(ids,render)
 calls,keys=stats()
 check(calls==4 and keys[1]==1 and keys[2]==1 and keys[3]==1 and keys[4]==1,"SetItems without changedKeys rerenders all visible rows")

 -- changedKeys empty table skips all already-shown, non-rebound visible rows
 reset();list:SetItems(ids,render,{})
 calls=stats()
 check(calls==0,"SetItems with empty changedKeys skips all unchanged visible rows")

 -- changedKeys dirty subset redraws only the dirty visible key
 labels[2]="Two-Updated"
 reset();list:SetItems(ids,render,{[2]=true})
 calls,keys=stats()
 check(calls==1 and keys[2]==1 and not keys[1] and not keys[3] and not keys[4],"SetItems with changedKeys redraws only dirty visible keys")
 check(list.rows[2].title:GetText()=="Two-Updated","dirty row receives updated text")

 -- Offscreen dirty key does not trigger visible redraws
 reset();list:SetItems(ids,render,{[6]=true})
 calls=stats()
 check(calls==0,"offscreen dirty keys do not redraw unchanged visible rows")

 -- Direct list:Refresh(false, changedKeys) redraws only dirty visible keys
 labels[3]="Three-Updated"
 reset();list:Refresh(false,{[3]=true})
 calls,keys=stats()
 check(calls==1 and keys[3]==1 and list.rows[3].title:GetText()=="Three-Updated","Refresh(false, changedKeys) redraws only dirty visible keys")

 -- Direct list:Refresh() without changedKeys redraws all visible rows
 reset();list:Refresh()
 calls=stats()
 check(calls==4,"Refresh() without changedKeys redraws all visible rows")

 -- Direct list:Refresh(true, changedKeys) keeps positionOnly semantics
 reset();list:Refresh(true,{[1]=true,[2]=true})
 calls=stats()
 check(calls==0,"Refresh(true, changedKeys) still skips non-rebound rows in positionOnly mode")

 -- Selection updates still apply when changedKeys skips row rendering
 list:Select(2,false)
 reset();list:SetItems(ids,render,{})
 calls=stats()
 check(calls==0 and list.rows[2].selected:IsShown() and not list.rows[1].selected:IsShown(),"selection presentation remains intact when render is skipped")

 -- Reordering / rebinding forces render even with empty changedKeys
 reset();list:SetItems({99,1,2,3,4,5},render,{})
 calls,keys=stats()
 check(calls==4 and keys[99]==1 and keys[1]==1 and keys[2]==1 and keys[3]==1,"rebound visible rows always render even when changedKeys is empty")

 -- Re-establishing baseline {1,2,3,4,5,6}
 list:SetItems(ids,render)

 -- Manually hiding a currently bound visible row forces redraw via not wasShown
 list.rows[2]:Hide()
 labels[2]="Two-Reshown"
 reset();list:Refresh(false,{})
 calls,keys=stats()
 check(list.rows[2]:IsShown() and calls==1 and keys[2]==1 and list.rows[2].title:GetText()=="Two-Reshown","newly shown row always renders even when key is not in changedKeys")

 -- Growing item count: previously visible rows stay skipped, newly shown row renders
 list:SetItems({1,2},render)
 reset();list:SetItems({1,2,3},render,{})
 calls,keys=stats()
 check(calls==1 and keys[3]==1 and not keys[1] and not keys[2],"appended visible row renders while unchanged rows are skipped")

 -- After Clear(), all visible rows must render even with empty changedKeys
 list:Clear()
 reset();list:SetItems({1,2,3},render,{})
 calls,keys=stats()
 check(calls==3 and keys[1]==1 and keys[2]==1 and keys[3]==1,"after Clear, SetItems renders every visible row even when changedKeys is empty")

 -- Switching render function automatically falls back to full render
 local renderB,resetB,statsB=recorder(ctx,labels)
 resetB();list:SetItems({1,2,3},renderB,{[1]=true})
 local callsB,keysB=statsB()
 check(callsB==3 and keysB[1]==1 and keysB[2]==1 and keysB[3]==1,"changing render callback falls back to full render")

 -- Calling again with the same renderB re-enables changedKeys incremental refresh
 resetB();list:SetItems({1,2,3},renderB,{[2]=true})
 callsB,keysB=statsB()
 check(callsB==1 and keysB[2]==1,"unchanged new render callback resumes changedKeys incremental refresh")

 list:Release()
end

-- 2. Variable-height list via SetRowHeightResolver falls back to full render
do
 local render,reset,stats=recorder(ctx)
 local list=ctx.C.List(parent,300,120,40)
 list:SetRowHeightResolver(function(key) return key%2==0 and 50 or 30 end)
 list:SetItems({1,2,3,4,5},render)
 reset();list:SetItems({1,2,3,4,5},render,{[1]=true})
 local calls,keys=stats()
 check(calls>=3 and keys[1]==1 and keys[2]==1 and keys[3]==1,"variable-height SetRowHeightResolver SetItems falls back to full render")

 reset();list:Refresh(false,{[1]=true})
 calls,keys=stats()
 check(calls>=3 and keys[1]==1 and keys[2]==1 and keys[3]==1,"variable-height SetRowHeightResolver Refresh falls back to full render")
 list:Release()
end

-- 3. Variable-height list via SetRowTextResolver (flowText) falls back to full render
do
 local render,reset,stats=recorder(ctx)
 local list=ctx.C.List(parent,300,120,40)
 list:SetRowTextResolver(function(key) return "Flow line "..tostring(key) end)
 list:SetItems({1,2,3,4,5},render)
 ctx:FlushLayouts()
 reset();list:SetItems({1,2,3,4,5},render,{[1]=true})
 local calls,keys=stats()
 check(calls>=3 and keys[1]==1 and keys[2]==1 and keys[3]==1,"flowText variable-height SetItems falls back to full render")

 ctx:FlushLayouts()
 reset();list:Refresh(false,{[1]=true})
 calls,keys=stats()
 check(calls>=3 and keys[1]==1 and keys[2]==1 and keys[3]==1,"flowText variable-height Refresh falls back to full render")
 list:Release()
end

-- 4. Element-backed lists: elementHeights / rowElementKey fall back; plain fixed elementTemplate keeps incremental refresh
do
 local ui=LycheeUI2:CreateContext({
  reducedMotion=true,
  elementDefaults={
   fixedRow={template=true,slotKinds={root="box",label="text"}},
   tallRow={template=true,slotKinds={root="box",label="text"}},
  },
  elements={
   fixedRow={base={label={color="text"}}},
   tallRow={base={root={height=50}}},
  },
 })
 local host=CreateFrame("Frame",nil,UIParent);host:SetSize(400,300)

 -- 4a. elementHeights == true falls back to full render
 local renderA,resetA,statsA=recorder(ui)
 local tallList=ui.C.List(host,300,120,40)
 ui.C.Element(tallList,"tall.list",{rowTemplate="tallRow"})
 tallList:SetItems({1,2,3,4},renderA)
 resetA();tallList:SetItems({1,2,3,4},renderA,{[1]=true})
 local callsA,keysA=statsA()
 check(callsA>=3 and keysA[1]==1 and keysA[2]==1 and keysA[3]==1,"elementHeights SetItems falls back to full render")
 resetA();tallList:Refresh(false,{[1]=true})
 callsA,keysA=statsA()
 check(callsA>=3 and keysA[1]==1 and keysA[2]==1 and keysA[3]==1,"elementHeights Refresh falls back to full render")
 tallList:Release()

 -- 4b. rowElementKey set falls back to full render
 local renderB,resetB,statsB=recorder(ui)
 local mappedList=ui.C.List(host,300,120,40)
 ui.C.Element(mappedList,"mapped.list",{rowTemplate="fixedRow",rowElementKey=function(k,i) return tostring(k)..":"..tostring(i) end})
 mappedList:SetItems({1,2,3,4},renderB)
 resetB();mappedList:SetItems({1,2,3,4},renderB,{[1]=true})
 local callsB,keysB=statsB()
 check(callsB==4 and keysB[1]==1 and keysB[2]==1 and keysB[3]==1 and keysB[4]==1,"rowElementKey SetItems falls back to full render")
 resetB();mappedList:Refresh(false,{[1]=true})
 callsB,keysB=statsB()
 check(callsB==4 and keysB[1]==1 and keysB[2]==1 and keysB[3]==1 and keysB[4]==1,"rowElementKey Refresh falls back to full render")
 mappedList:Release()

 -- 4c. Fixed elementTemplate without height rules or rowElementKey preserves incremental refresh
 local renderC,resetC,statsC=recorder(ui)
 local fixedElemList=ui.C.List(host,300,120,40)
 ui.C.Element(fixedElemList,"fixed.list",{rowTemplate="fixedRow"})
 fixedElemList:SetItems({1,2,3,4},renderC)
 resetC();fixedElemList:SetItems({1,2,3,4},renderC,{[2]=true})
 local callsC,keysC=statsC()
 check(callsC==1 and keysC[2]==1 and not keysC[1] and not keysC[3] and not keysC[4],"fixed elementTemplate without height rules or rowElementKey keeps changedKeys skip")
 fixedElemList:Release()
 ui:Hide()
end

-- 5. Growing viewport with SetRowInitializer renders newly exposed rows while skipping unchanged ones
do
 local render,reset,stats=recorder(ctx)
 local list=ctx.C.List(parent,300,80,40)
 list:SetRowInitializer(function(row) row.tag=ctx.C.Text(row,"") end)
 list:SetItems({1,2,3,4,5,6},render)
 -- height=80, rowHeight=40 => capacity=2, visible=3 (rows 1..3)
 list:SetViewport(160)
 -- After SetViewport, rows 1..5 are bound and shown. Verify incremental refresh still works on enlarged pool.
 reset();list:SetItems({1,2,3,4,5,6},render,{[4]=true})
 local calls,keys=stats()
 check(calls==1 and keys[4]==1,"incremental refresh works across rows added by SetViewport")
 list:Release()
end

ctx:Hide()
print("LycheeUI list changedKeys: "..checks.." checks passed")
