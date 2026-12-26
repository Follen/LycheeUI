local root,mode=arg[1].."/",arg[2]
assert(_VERSION=="Lua 5.1","Use Lua 5.1 to match the addon runtime")
STANDARD_TEXT_FONT="Fonts\\FRIZQT__.TTF"
local ns={}
local xml=assert(io.open(root.."embeds.xml","rb"))
for name in xml:read("*a"):gmatch('<Script file="([^"]+)"') do
 assert(loadfile(root..name))("LycheeUI",ns)
end
xml:close()
local L=ns.LycheeUI

local function Quote(s)
 return '"'..s:gsub('[%z\1-\31\\"]',function(c)
  if c=='"' or c=='\\' then return '\\'..c end
  return ('\\u%04x'):format(c:byte())
 end)..'"'
end
local function JSON(v)
 if type(v)=="string" then return Quote(v) end
 if type(v)=="number" then return ("%.17g"):format(v) end
 if type(v)=="boolean" then return tostring(v) end
 if type(v)~="table" then error("non-data field: "..type(v)) end
 local list,keys={},{}
 for k in pairs(v) do keys[#keys+1]=k end
 if #keys>0 and #keys==#v and v[1]~=nil then
  for i=1,#v do list[i]=JSON(v[i]) end
  return "["..table.concat(list,",").."]"
 end
 table.sort(keys,function(a,b) return tostring(a)<tostring(b) end)
 for _,k in ipairs(keys) do list[#list+1]=Quote(tostring(k))..":"..JSON(v[k]) end
 return "{"..table.concat(list,",").."}"
end
local function unhex(s)
 return (s:gsub("%x%x",function(h) return string.char(tonumber(h,16)) end))
end
local directory,defaults={},{}
local function input(line)
 local op,k,v=line:match("^(%a)\t(%x*)\t?(.*)$")
 assert(op,"invalid record")
 return op,unhex(k),unhex(v)
end
local function loadConfig()
 for line in io.lines() do
  if line=="." then break end
  local op,key,value=input(line)
  if op=="u" then directory[key]=value
  elseif op=="n" then defaults[key]=assert(tonumber(value))
  elseif op=="s" then defaults[key]=value
  elseif op=="b" then defaults[key]=value=="true"
  elseif op=="c" then
   local color={}
   for field in value:gmatch("[^,]+") do color[#color+1]=assert(tonumber(field)) end
   defaults[key]=color
  else error("unexpected configuration") end
 end
end
loadConfig()
local valid,err,theme=L:ValidateTheme(defaults,defaults)
assert(valid,err)
local text={slotKinds={root="text"}}
local texture={slotKinds={root="texture"}}
local badge={slotKinds={root="roundedBox",surface="surface",label="text",icon="texture"}}
local builtins={
 Text=text,GameIcon=texture,Icon=texture,Sprite=texture,
 Badge=badge,Tag=badge,ToggleButton=L.ComponentRecipes.button,IconToggle=L.ComponentRecipes.iconButton,
 ChoiceTrigger=L.ComponentRecipes.button
}
local function definition(name)
 return builtins[name] or L.ComponentRecipes[name:sub(1,1):lower()..name:sub(2)]
end
local function api()
 local ui=L:CreateContext()
 local registry,cache,methods={},{},{}
 local function add(name,fn,signature,receiver)
  if not name:match("^[A-Z]") or type(fn)~="function" then return end
  local info=debug.getinfo(fn,"S")
  local file=info.source:sub(2)
  if not cache[file] then
   local lines={}
   for line in io.lines(file) do lines[#lines+1]=line end
   cache[file]=lines
  end
  local line=info.linedefined
  local arguments=cache[file][line]:match("function%s*[^%(]*%(([^%)]*)%)")
  assert(arguments,"cannot read signature for "..name.." at "..file..":"..line)
  if signature=="widget" then arguments=arguments:gsub("^[%a_][%w_]*%s*,%s*","") end
  local params={}
  for arg in arguments:gmatch("[^,%s]+") do params[#params+1]=arg end
  if receiver then
   local sep=cache[file][line]:match("function%s+[^%(]+:") and ":" or "."
   local id=receiver..sep..name
   methods[id]={arguments=table.concat(params,", "),file=file:sub(#root+1):gsub("\\","/"),line=line}
   return
  end
  local def=definition(name)
  registry[name]={arguments=table.concat(params,", "),lastLine=info.lastlinedefined,kind=signature,slots=def and def.slotKinds,
   file=file:sub(#root+1):gsub("\\","/"),line=line}
 end
 assert(ui.C.Button and ui.C.Box and ui.C.Container and ui.C.NativeFrame and ui.C.Element)
 for name,fn in pairs(ui.C) do add(name,fn,"method") end
 for name,fn in pairs(L.WidgetFactories) do add(name,fn,"widget") end
 -- Force lazy API tables to load. The CLI runs this only for metadata queries.
 assert(ui.OpenMenu and ui.Motion)
 for name,fn in pairs(L) do
  if not name:match("^Attach") and name~="CreateComponents" and name~="CreateMotion" then add(name,fn,nil,"L") end
 end
 for name,fn in pairs(L.Context) do
  if not rawget(ui,name) then add(name,fn,nil,"ui") end
 end
 for name,fn in pairs(ui) do add(name,fn,nil,"ui") end
 for name,fn in pairs(ui.Motion) do add(name,fn,nil,"ui.Motion") end
 for name,fn in pairs(getmetatable(ui.Client)) do add(name,fn,nil,"ui.Client") end
 return registry,methods
end
if mode=="catalog" then
 local combinations,utilities={},L:GetUtilityCatalog()
 local function visit(start,key)
  for i=start,#utilities.states do
   local name=utilities.states[i]
   local state=L._ParseState(key~="" and key..":"..name or name)
   if state then combinations[#combinations+1]=state;visit(i+1,state) end
  end
 end
 visit(1,"")
 utilities.combinations=combinations
 local components,methods=api()
 print(JSON({components=components,methods=methods,abi=L.StyleABI,version=L.versionString,build=L.version,tokens=L:GetThemeSchema(defaults),
  typography=L:GetTypographySchema(defaults),utilities=utilities,aliases=directory,
  properties=L.StyleProperties,slots=L.StyleSlotKinds,recipes=L.ComponentRecipes,sprites=L.SpriteIds,
  elements=L.ElementDefinitions,materials=L:GetMaterialSchema()}))
 return
end
local compile=L.CompileUtilities(directory)
local function query(key,targets)
 local ok,rule=pcall(compile,key)
 if not ok then return {error=tostring(rule):gsub("^.-:%d+: ","")} end
 local passed,reason=L.ValidateStyleRule(rule,theme)
 if not passed then return {error=reason} end
 local errors
 for target in targets:gmatch("[A-Za-z][A-Za-z0-9]*") do
  local def=definition(target)
  if def then
   local valid,reason=L.ValidateStyleRule(rule,theme,def)
   if not valid then errors=errors or {};errors[target]=reason end
  end
 end
 local predicates
 local function record(row)
  for name in pairs(row.states or {}) do
   local _,terms=L._ParseState(name)
   if terms and #name<=192 then
    local plan={}
    for i,t in ipairs(terms) do plan[i]={state=t.state,group=t.group} end
    predicates=predicates or {};predicates[name]=plan
   end
  end
  for _,child in ipairs(row.conditions or {}) do record(child) end
 end
 record(rule)
 return {rule=rule,invalidTargets=errors,predicates=predicates}
end
print(JSON({abi=L.StyleABI,version=L.versionString,build=L.version}))
for line in io.lines() do
 local op,key,targets=input(line)
 assert(op=="q")
 local ok,row=pcall(query,key,targets)
 print(JSON(ok and row or {error=tostring(row)}))
end
