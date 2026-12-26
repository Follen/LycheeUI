local stamp=dofile("docs/experiments/counter.lua")
local S,N,heap=dofile("docs/experiments/stub-runtime.lua")
local root=(arg[1] or ".").."/"
local mode=arg[2] or "dynamic"
local sheet=arg[3] or "dist/compile-experiment/unique/static/StyleBench/Generated/Styles.lua"
local processTime=arg[4]=="cpu"
if processTime then io.stdout:setvbuf("no") end
local ns={}
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(800,640)
local function test(group,phase,n,fn)
 local before=heap()
 local nodes=#S.nodes
 collectgarbage("stop")
 local t=stamp()
 local start=collectgarbage("count")
 for j=1,n do fn(j) end
 local temp=collectgarbage("count")-start
 local time=stamp()-t
 collectgarbage("restart")
 local kept=heap()-before
 if phase=="warm" then assert(#S.nodes==nodes and temp<4,group.." unexpected extra heap "..temp) end
 print(("%s,%s,%d,%.4f,%.4f,%.4f,%d"):format(group,phase,n,time*1e6/n,temp,kept,#S.nodes-nodes))
 if processTime and (phase=="warm" or phase=="swap") then
  local calls=n*2
  heap()
  print("BEGIN",group,phase,calls)
  assert(io.read("*l")=="go")
  for j=1,calls do fn(j) end
  print("END")
  assert(io.read("*l")=="ok")
 end
end
local function init()
 local xml=assert(io.open(root.."embeds.xml"))
 for file in xml:read("*a"):gmatch('<Script file="([^"]+)"') do assert(loadfile(root..file))("StyleBench",ns) end
 xml:close()
end
test("addon","library",1,init)
test("addon","startup",1,function()
 if mode=="static" then assert(loadfile(sheet))("StyleBench",ns) end
 assert(loadfile("dist/compile-experiment/source/unique/StyleBench/Main.lua"))("StyleBench",ns)
end)
local C=ns.ui.C
local function measure(name,array)
 local n=#array
 local function hover(i)
  local item=array[(i-1)%n+1]
  item:Fire("OnEnter")
  item:Fire("OnLeave")
 end
 test(name,"first",n,hover)
 test(name,"warm",n*40,hover)
end
test("styled","open",1,ns.Open)
assert(#ns.buttons==240 and ns.buttons[240]:GetWidth()==335)
measure("styled",ns.buttons)
local function buttons(name,options)
 local entries={}
 test(name,"open",240,function(i) entries[i]=C.Button(host,"Go",130,nil,options) end)
 measure(name,entries)
end
buttons("plain")
buttons("rounded",{radius=8})
for _,kind in ipairs({"List","VirtualList"}) do
 local rows,lists,keys={},{},{}
 for j=1,100 do keys[j]=j end
 local function paint(item,key) ns.ui:SetText(item.title,"Unit") end
 test(kind,"open",24,function(i)
  local list=C[kind](host,360,400,40)
  list.clip.mouseOver=true;list:SetItems(keys,paint)
  lists[i]=list
  for j=1,10 do rows[#rows+1]=list.rows[j] end
 end)
 assert(rows[1]._hitVisible)
 measure(kind,rows)
 assert(rows[1].hover.regions[1])
 if kind=="VirtualList" then
  for i,list in ipairs(lists) do list:SetPixelOffset(40,false);list:SetPixelOffset(0,false) end
  test(kind,"swap",2400,function(i)
   local list=lists[(i-1)%24+1]
   list:SetPixelOffset((math.floor((i-1)/24)%2)*40,false)
   local row=list.rows[2];row:Fire("OnEnter");row:Fire("OnLeave")
  end)
 end
end
