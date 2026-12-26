local _,private=...
local Library=private.LycheeUILoad
if not Library then return end
local empty={}
local states={selected=true,checked=true,hover=true,pressed=true,focus=true,disabled=true}
local stateOrder={"selected","checked","hover","pressed","focus","disabled"}
local properties=Library.StyleProperties
Library.ElementDefinitions={
 ["menu"]={scope="menu",template=true,slotKinds={root="box",surface="surface",measure="text",catcher="box"}},
 ["menu.list"]={scope="menu",template=true,slotKinds={root="box",slider="box",thumb="texture",clip="box",canvas="box"}},
 ["menu.row"]={scope="menu",template=true,slotKinds={root="box",label="text",icon="texture",check="shape",hover="surface",surface="surface",mark="texture",meta="text"}},
}
local function Merge(into,source)
 for key,value in pairs(source or empty) do
  if key=="conditions" and type(value)=="table" then
   local list={};for _,branch in ipairs(into[key] or empty) do list[#list+1]=branch end;for _,branch in ipairs(value) do list[#list+1]=branch end
   if #list>32 then error("at most 32 container conditions are supported",3) end;into[key]=list
  elseif type(value)=="table" and not value[1] then into[key]=Merge(type(into[key])=="table" and into[key] or {},value) else into[key]=value end
 end
 return into
end
local function Copy(value)
 if type(value)~="table" then return value end
 local out={};for key,item in pairs(value) do out[key]=Copy(item) end;return out
end
local function Words(value)
 if type(value)=="table" then return table.concat(value," ") end
 return value or ""
end
local function HasRules(rule)
 for _,branch in ipairs(rule.conditions or empty) do if branch.classes~=nil or HasRules(branch) then return true end end
 for _,part in pairs(rule.base or empty) do if next(part) then return true end end
 for _,group in pairs(rule.states or empty) do for _,part in pairs(group) do if next(part) then return true end end end
 for _,variant in pairs(rule.variants or empty) do if HasRules(variant) then return true end end
 return false
end
local utilities={}
private.LycheeCatalogs.Utilities=function()
 for _,size in ipairs({0,1,2,3,4,6,8,10,12,14,16,18,20,24,28,30,32,36,40,44,48,56,64,80,96,100,120,160,200,240,300,400}) do
 utilities["w-"..size]={width=size};utilities["h-"..size]={height=size};utilities["size-"..size]={width=size,height=size};utilities["p-"..size]={padding=size};utilities["gap-"..size]={gap=size};utilities["basis-"..size]={basis=size}
 end
 for _,alpha in ipairs({0,25,50,75,100}) do utilities["alpha-"..alpha]={alpha=alpha/100} end
 return utilities
end
utilities["flex-row"]={direction="row"};utilities["flex-col"]={direction="column"};utilities["flex-wrap"]={flowWrap=true};utilities["flex-nowrap"]={flowWrap=false}
utilities.grow={grow=1};utilities["grow-0"]={grow=0};utilities.shrink={shrink=1};utilities["shrink-0"]={shrink=0}
for _,axis in ipairs({"w","h"}) do for _,value in ipairs({"fill","content"}) do utilities[axis.."-"..value]={[axis=="w" and "width" or "height"]=value} end end
for _,value in ipairs({"start","center","end","stretch"}) do utilities["items-"..value]={align=value} end
for _,value in ipairs({"start","center","end","space-between","space-around","space-evenly"}) do utilities["justify-"..value]={justify=value} end
for _,name in ipairs({"between","around","evenly"}) do utilities["justify-"..name]=utilities["justify-space-"..name] end
for role in pairs(Library.TextStyles) do utilities["text-"..role]={fontSize=role,lineHeight=role} end
for _,color in ipairs({"text","muted","dim","brand","primary","good","warning","blue","onPrimary","surface","surfaceLow","surfaceHigh","secondaryContainer"}) do
 utilities["text-"..color]={color=color}
 utilities["bg-"..color]={base={surface={color=color,shown=true,alpha=1}}}
end
utilities["single-line"]={singleLine=true,wordWrap=false};utilities["wrap"]={wordWrap=true};utilities["hidden"]={shown=false};utilities["shown"]={shown=true}
local swatches={
 canvas="surface",card="surfaceLow",field="surfaceHigh",elevated="surfaceHigh",
 surface="surface",interactive="surfaceLow",["interactive-hover"]="surfaceLowHover",["interactive-pressed"]="surfaceLowPressed",
 selected="selected",["selected-hover"]="selectedHover",["selected-pressed"]="selectedPressed",["on-selected"]="selectedText",hover="rowHighlight",
 accent="primary",["accent-hover"]="primaryHover",["accent-pressed"]="primaryPressed",
 contrast="onPrimary",content="text",subtle="muted",faint="dim",tint="brand",success="good",
 warning="warning",danger="danger",track="track",match="match",transparent="transparent",line="outlineVariant",
 border="border",focus="focusBorder",muted="muted",primary="primary",brand="brand",disabled="disabled",info="blue",
}
local radii={none=0,sm="fieldRadius",md="compactRadius",lg="listRadius",xl="panelRadius",["2xl"]="windowRadius",full=9999}
local dimensions={w="width",h="height",p="padding",gap="gap",rounded="radius",basis="basis",
 ["min-w"]="minWidth",["max-w"]="maxWidth",["min-h"]="minHeight",["max-h"]="maxHeight",
 ["line-gap"]="lineGap",leading="lineHeight",spacing="spacing",grow="grow",shrink="shrink",z="frameLevel",
 pt="paddingTop",pb="paddingBottom",pl="paddingLeft",pr="paddingRight",border="borderWidth"}
local breakpoints={xs="breakXs",sm="breakSm",md="breakMd",lg="breakLg",xl="breakXl",["2xl"]="break2xl"}
local textSizes={xs="caption",sm="label",base="body",lg="title",xl="heading"}
local colorSlots={bg="surface",label="label",icon="icon",outline="outline",fg="root",text="root",title="title",meta="meta"}
local keywords={
 ["border"]={borderWidth="borderWidth"},["border-none"]={borderWidth=0},["rounded"]={radius="compactRadius"},
 ["shadow-none"]={shadowAlpha=0},["shadow-sm"]={shadowAlpha="shadowSmallAlpha"},
 ["shadow-md"]={shadowAlpha="shadowMediumAlpha"},["shadow-lg"]={shadowAlpha="shadowLargeAlpha"},
 ["overflow-hidden"]={clip=true},["overflow-visible"]={clip=false},
 ["truncate"]={singleLine=true,wordWrap=false},["whitespace-normal"]={wordWrap=true,singleLine=false},
 ["text-left"]={justifyH="LEFT"},["text-right"]={justifyH="RIGHT"},["text-center"]={justifyH="CENTER"},
 ["align-top"]={justifyV="TOP"},["align-middle"]={justifyV="MIDDLE"},["align-bottom"]={justifyV="BOTTOM"},
 ["object-cover"]={fit="cover"},["object-contain"]={fit="contain"},["object-none"]={fit="none"},
 ["grayscale"]={desaturated=true},["grayscale-0"]={desaturated=false},
 ["transition-none"]={transition=0},["transition"]={transition="feedbackDuration"},
 ["group"]={groupName=""},["invisible"]={alpha=0},["visible"]={alpha=1},
 ["flex-1"]={grow=1,shrink=1,basis=0},["flex-none"]={grow=0,shrink=0},
 ["w-full"]={width="100%"},["h-full"]={height="100%"},["size-full"]={width="100%",height="100%"},
 ["w-auto"]={width="content"},["h-auto"]={height="content"},
}
for name,part in pairs(keywords) do utilities[name]=part end
for name,role in pairs(textSizes) do utilities["text-"..name]={fontSize=role,lineHeight=role} end
for _,weight in ipairs({"normal","medium","semibold","bold"}) do utilities["font-"..weight]={fontWeight=weight} end
for _,name in ipairs({"background","low","medium","high","dialog","fullscreen","tooltip"}) do utilities["strata-"..name]={frameStrata=string.upper(name)} end
local function Number(key)
 local raw=key:match("^%[(%d+%.?%d*)%]$") or key:match("^(%d+%.?%d*)$")
 local n=raw and tonumber(raw)
 if n and n<=16384 then return n end
end
local function Dynamic(name)
 local tag=name:match("^group/([%w_%-]+)$")
 if tag then return {groupName=tag} end
 local prefix,key=name:match("^([%a]+)%-(.+)$")
 if not prefix then return end
 if prefix=="min" or prefix=="max" or prefix=="line" then
  prefix,key=name:match("^(%a+%-%a+)%-(.+)$");if not prefix then return end
 end
 if prefix=="rounded" and radii[key] then return {radius=radii[key]} end
 local ref=key:match("^%$([%a][%w]*)$")
 local n=Number(key)
 if n then
  if prefix=="alpha" or prefix=="opacity" then if n<=100 then return {alpha=n/100} end;return end
  if prefix=="scale" and n>0 then return {scale=n/100} end
  if prefix=="rotate" then return {rotation=n*math.pi/180} end
  if prefix=="duration" then return {transition=n/1000} end
  if prefix=="text" then return {fontSize=n} end
 end
 if n or ref then
  local value=n or ref
  if prefix=="size" then return {width=value,height=value} end
  if prefix=="px" then return {paddingLeft=value,paddingRight=value} end
  if prefix=="py" then return {paddingTop=value,paddingBottom=value} end
  if dimensions[prefix] and (prefix~="border" or n) then return {[dimensions[prefix]]=value} end
 end
 if prefix=="w" or prefix=="h" or prefix=="basis" or prefix=="min-w" or prefix=="min-h" or prefix=="max-w" or prefix=="max-h" then
  local a,b=key:match("^(%d+)/(%d+)$")
  local pct=key:match("^%[(%d+%.?%d*)%%%]$")
  if a and tonumber(b)>0 and tonumber(a)<=tonumber(b) then pct=tostring(tonumber(a)*100/tonumber(b)) end
  if pct and tonumber(pct)<=100 then return {[dimensions[prefix]]=pct.."%"} end
 end
 local slot=colorSlots[prefix]
 if not slot and prefix~="border" then return end
 local value,opacity=key:match("^(.+)/(%d+)$")
 if opacity then if tonumber(opacity)>100 or prefix=="border" then return end;key=value;opacity=tonumber(opacity)/100 end
 local token=swatches[key] or key:match("^%$([%a][%w]*)$") or Library._PaletteToken(key)
 if not token then
  local hex=key:match("^%[#(%x+)%]$")
  if not hex or (#hex~=6 and #hex~=8) then return end
  token=Library.RGB(hex, #hex==8 and tonumber(hex:sub(7,8),16)/255 or 1)
 end
 if prefix=="border" then return {borderColor=token} end
 local part={color=token}
 if slot=="surface" then part.shown=true;part.alpha=opacity or 1 elseif opacity then part.alpha=opacity end
 return {base={[slot]=part}}
end
function Library:GetUtilityCatalog()
 return {static=Copy(self.Utilities),colors=Copy(swatches),palette=self:GetPaletteCatalog(),radii=Copy(radii),states=Copy(stateOrder),
  breakpoints=Copy(breakpoints),colorSlots={"bg","fg","text","label","title","meta","icon","outline","border"},
  dimensions={"w","h","size","p","px","py","pl","pr","pt","pb","gap","line-gap","rounded","basis","min-w","max-w","min-h","max-h","leading","spacing","border","z","grow","shrink","alpha","opacity","rotate","scale","duration"}}
end
local function RuleShape(value)
 if value.base or value.states or value.classes or value.variants or value.conditions or value.slotKinds or value.scope or value.instances or value.template then return value end
 return {base={root=value}}
end
local compiledByAddon=Library.StyleABI==1 and Library._compiledStylePacks or {}
Library._compiledStylePacks=compiledByAddon
Library.StyleABI=1
function Library._HasCompiled(options)
 return options.compiled~=false and compiledByAddon[options.addon]~=nil
end
function Library:RegisterCompiledStyles(addon,abi,rows,aliases,predicates)
 if type(addon)~="string" or addon=="" then return false end
 if abi~=self.StyleABI or type(rows)~="table" or aliases~=nil and type(aliases)~="table" then
  compiledByAddon[addon]=nil
  return false
 end
 compiledByAddon[addon]={rules=rows,aliases=aliases or empty,predicates=type(predicates)=="table" and predicates or nil}
 return true
end
local function Matches(source,expected,directory,depth,matched)
 if depth>32 then return false end
 for word in source:gmatch("%S+") do
  local name=word:match("[^:]+$")
  local value=expected[name]
  if value~=directory[name] then return false end
  if value and not matched[name] then
   if not Matches(value,expected,directory,depth+1,matched) then return false end
   matched[name]=true
  end
 end
 return true
end
local function Compiled(options,directory)
 local pack=options.compiled~=false and compiledByAddon[options.addon]
 if not pack or type(directory)~="table" or getmetatable(directory) then return end
 if pack.predicates then
  for name,parts in pairs(pack.predicates) do Library._ParseState(name,parts) end
  pack.predicates=nil
 end
 local expected=pack.aliases
 local identical=true
 for name,value in pairs(directory) do if expected[name]~=value then identical=false;break end end
 if identical then
  for name,value in pairs(expected) do if directory[name]~=value then identical=false;break end end
 end
 if identical then return pack.rules end
 local rows,matched=pack.rules,{}
 -- Alias checks must not extend the lifetime of weak compiled rows.
 return setmetatable({},{__mode="v",__index=function(checked,key)
  local row=rawget(rows,key)
  if not row and not getmetatable(rows) then return end
  if not Matches(key,expected,directory,0,matched) then
   if row then checked[key]=false end
   return false
  end
  row=row or rows[key]
  if row then checked[key]=row end
  return row
 end})
end
function Library.Context:GetStyleStats()
 local s=self._styleStats
 if s then return {compiled=s.compiled,parsed=s.parsed,cached=s.cached,available=s.available} end
end
local function CompileUtilities(directory,compiled,stats)
 local cache={};local resolving={}
 local dynamicKeys,recent={},{}
 local nameCursor,ruleCursor=0,0
 local Compile
 local function Named(name)
  if cache[name] then return cache[name] end
  local value=directory[name] or utilities[name]
  local result
  if value then
   if resolving[name] then error("cyclic utility: "..name,3) end
   resolving[name]=true;result=Compile(value);resolving[name]=nil
  else
   local dynamic=Dynamic(name)
   if not dynamic then error("unknown utility: "..name,3) end
   result=dynamic.base and dynamic or {base={root=dynamic}}
   nameCursor=nameCursor%128+1
   local old=dynamicKeys[nameCursor];if old then cache[old]=nil end
   dynamicKeys[nameCursor]=name
  end
  cache[name]=result;return result
 end
 -- Retain the last 128 combinations, and share rules that are still on screen.
 -- Lua 5.1 weak tables do not shrink their hash arrays after collection.
 local weakRules={__mode="v"}
 local strings=setmetatable({},weakRules)
 local previous,inserted=nil,0
 local tables=setmetatable({},{__mode="k"})
 local function Parse(key)
  local rule={}
  for token in key:gmatch("%S+") do
   local name=token;local state,selectors
   while name:find(":",1,true) do
    local prefix,tail=name:match("^([^:]+):(.+)$");if not prefix then error("invalid utility: "..token,3) end;name=tail
    local short=breakpoints[prefix] or breakpoints[prefix:match("^max%-(.+)$")]
    if short then prefix="@"..prefix end
    if prefix:sub(1,1)=="@" then
     local bound,container=prefix:match("^@([^/]+)/(.+)$");bound=bound or prefix:match("^@(.+)$")
     local maximum=bound:sub(1,4)=="max-";if maximum then bound=bound:sub(5) end
     if bound=="" or not bound:match("^[%w_.%-]+$") or container and not container:match("^[%w_.%-]+$") then error("invalid container prefix: "..prefix,3) end
     if not selectors then selectors={} end
     selectors[#selectors+1]={[maximum and "maxWidth" or "minWidth"]=tonumber(bound) or breakpoints[bound] or bound,container=container}
     if #selectors>4 then error("at most 4 selectors per container condition: "..token,3) end
    else state=state and state..":"..prefix or prefix end
   end
   local terms
   if state and not states[state] then
    local original=state;state,terms=Library._ParseState(state)
    if not state then error("unknown or contradictory utility state: "..original,3) end
   end
   local item=Named(name)
   if (state=="hover" or state=="pressed" or terms and (state:find("hover",1,true) or state:find("pressed",1,true))) and name:match("^bg%-") and item.base and item.base.surface then
    item=Merge(Merge({},item),{base={hover={shown=false}}})
   end
   if selectors then
    if item.conditions then error("nested container conditions: "..token,3) end
    local branch={when=selectors};if state then branch.states={[state]=item.base} else branch.base=item.base;branch.states=item.states end
    Merge(rule,{conditions={branch}})
   elseif state then
    rule.states=rule.states or {};rule.states[state]=Merge(rule.states[state] or {},item.base)
    for _,conditional in ipairs(item.conditions or empty) do Merge(rule,{conditions={{when=conditional.when,states={[state]=conditional.base}}}}) end
   else Merge(rule,item) end
  end
  return rule
 end
 -- Literal layout values often change while all colors, states and container
 -- conditions stay the same. Keep one such block per compiler. Never share a
 -- mutable root, use this path for aliases, or reorder competing declarations.
 local sharedText,shared
 local function Sized(key)
  local pos=1
  repeat
   local axis,at=key:match("^([%a%-]+)%-%d+%.?%d*%s+()",pos)
   if not at or not dimensions[axis] then break end
   pos=at
  until false
  local first=pos>1
  local common,changing
  if first then
   if #key-pos<20 then return end
   common,changing=key:sub(pos),key:sub(1,pos-1)
  elseif key:find("%d$") and key:find(":",1,true) then
   local start
   for at,word in key:gmatch("()(%S+)") do
    local axis=word:match("^([%a%-]+)%-%d+%.?%d*$")
    if dimensions[axis] then start=start or at else start=nil end
   end
   if not start or start<22 then return end
   common,changing=key:sub(1,start-1),key:sub(start)
  else return end
  local rule=Parse(changing)
  local base=rule.base
  if not base or not base.root or rule.states or rule.conditions then return end
  if common~=sharedText then shared=Parse(common);sharedText=common end
  for slot,part in pairs(shared.base or empty) do
   if slot~="root" then base[slot]=part
   elseif first then Merge(base.root,part)
   else for k,v in pairs(part) do if base.root[k]==nil then base.root[k]=v end end end
  end
  rule.states,rule.conditions=shared.states,shared.conditions
  return rule
 end
 function Compile(input,binding)
  local kind=type(input)
  if kind=="string" or kind=="table" and input[1] then
   local key=Words(input)
   local prepared=compiled and compiled[key]
   if prepared then
    if stats then stats.compiled=stats.compiled+1 end
    if binding then return prepared,rawget(compiled,key)==prepared end
    return prepared
   end
   local known=cache[key] or strings[key] or previous and previous[key]
   if known then if stats then stats.cached=stats.cached+1 end;return known end
   if stats then stats.parsed=stats.parsed+1 end
   if key~="" and not key:find("[%s:]") then return Named(key) end
   local rule
   if binding and #key>=32 and not next(directory) and not getmetatable(directory) then rule=Sized(key) end
   local sharedLayout=rule~=nil
   rule=rule or Parse(key)
   ruleCursor=ruleCursor%128+1
   recent[ruleCursor]=rule
   inserted=inserted+1
   if inserted>256 then
    previous,strings,inserted=strings,setmetatable({},weakRules),1
   end
   strings[key]=rule
   if binding then return rule,sharedLayout end
   return rule
  end
  if kind~="table" then error("utility rules must be a string or table",3) end
  if tables[input] then return tables[input] end
  local shape=RuleShape(input);local rule=shape.classes and Merge({},Compile(shape.classes)) or {}
  for _,key in ipairs({"base","states"}) do if shape[key] then rule[key]=Merge(rule[key] or {},shape[key]) end end
  if shape.variants then if type(shape.variants)~="table" then error("element variants must be a table",3) end;rule.variants=rule.variants or {};for name,variant in pairs(shape.variants) do rule.variants[name]=Merge(rule.variants[name] or {},Compile(variant)) end end
  if shape.conditions then
   if type(shape.conditions)~="table" then error("element conditions must be an array",3) end
   local count=0;for index in pairs(shape.conditions) do count=count+1;if type(index)~="number" or index%1~=0 or index<1 or index>#shape.conditions then error("element conditions must be an array",3) end end
   if count~=#shape.conditions then error("element conditions must be an array",3) end
   for index,branch in ipairs(shape.conditions) do
    if type(branch)~="table" then error("invalid container condition: "..index,3) end
    if branch.conditions then error("nested container conditions are unsupported",3) end
    for key in pairs(branch) do if key~="container" and key~="minWidth" and key~="maxWidth" and key~="when" and key~="base" and key~="states" and key~="classes" then error("unknown container condition field: "..tostring(key),3) end end
    if branch.when and (branch.container~=nil or branch.minWidth~=nil or branch.maxWidth~=nil) then error("container condition uses either when or a single selector",3) end
    local compiled=Compile({classes=branch.classes,base=branch.base,states=branch.states})
    if compiled.conditions or compiled.variants then error("nested container conditions are unsupported",3) end
    local selectors=branch.when or {{container=branch.container,minWidth=branch.minWidth,maxWidth=branch.maxWidth}}
    Merge(rule,{conditions={{when=selectors,base=compiled.base,states=compiled.states}}})
   end
  end
  tables[input]=rule;return rule
 end
 return Compile
end
Library.CompileUtilities=CompileUtilities
local ruleTables={"base","states","variants","instances","slotKinds","conditions"}
local function ValidatePart(part,state,theme,definition,verified)
 if part~=nil and type(part)~="table" then return false,"element slots must be a table" end
 for slot,values in pairs(part or empty) do
  if type(slot)~="string" or type(values)~="table" then return false,"element slot properties must be a table: "..tostring(slot) end
  if not verified or slot=="root" or verified[slot]~=values then
   local kind=definition and definition.slotKinds and definition.slotKinds[slot]
   if definition and not kind and not (definition.base and definition.base[slot]) then
    local synthetic=slot=="hover" and state and part.surface and part.surface.color and
     values.shown==false and next(values)=="shown" and not next(values,"shown") and
     (state:find("hover",1,true) or state:find("pressed",1,true))
    if not synthetic then return false,"unknown element slot: "..slot end
   end
   for key,value in pairs(values) do
    if not properties[key] or not Library.ValidateStyleValue(key,value,theme) then return false,"invalid element property: "..slot.."."..tostring(key) end
    if kind then
     local allowed=Library.StyleSlotKinds[kind] and Library.StyleSlotKinds[kind][key]
     if not allowed and slot=="root" and definition.slotKinds.label=="text" then allowed=Library.StyleSlotKinds.text[key] end
     if not allowed then return false,"unsupported element property: "..slot.."."..key end
    end
   end
  end
 end
 return true
end
local function ValidateRule(rule,theme,definition,inheritedConditions,verified)
 if type(rule)~="table" then return false,"element rule must be a table" end
 for _,key in ipairs(ruleTables) do if rule[key]~=nil and type(rule[key])~="table" then return false,"element "..key.." must be a table" end end
 for key in pairs(rule) do if key~="base" and key~="states" and key~="variants" and key~="conditions" and key~="classes" and key~="instances" and key~="scope" and key~="slotKinds" and key~="template" and not properties[key] then return false,"unknown element rule field: "..tostring(key) end end
 local valid,message=ValidatePart(rule.base,nil,theme,definition,verified and verified.base);if not valid then return valid,message end
 if rule.states and (not verified or rule.states~=verified.states) then
  for name,part in pairs(rule.states) do
   if Library._ParseState(name)~=name then return false,"unknown element state: "..tostring(name) end
   valid,message=ValidatePart(part,name,theme,definition);if not valid then return valid,message end
  end
 end
 local total=(inheritedConditions or 0)+#(rule.conditions or empty)
 if total>32 then return false,"at most 32 container conditions are supported" end
 for _,variant in pairs(rule.variants or empty) do valid,message=ValidateRule(variant,theme,definition,total);if not valid then return valid,message end end
 if rule.conditions then
  if #rule.conditions>32 then return false,"at most 32 container conditions are supported" end
  local count=0
  for index,branch in pairs(rule.conditions) do
   count=count+1;if type(index)~="number" or index<1 or index>#rule.conditions or index%1~=0 or type(branch)~="table" then return false,"element conditions must be an array" end
   if branch.conditions or branch.variants then return false,"nested container conditions are unsupported" end
   local selectors=branch.when or {{container=branch.container,minWidth=branch.minWidth,maxWidth=branch.maxWidth}}
   if type(selectors)~="table" or #selectors<1 or #selectors>4 then return false,"container condition requires 1 to 4 selectors" end
   local selectorCount=0
   for n,selector in pairs(selectors) do
    selectorCount=selectorCount+1;if type(n)~="number" or n%1~=0 or n<1 or n>#selectors or type(selector)~="table" then return false,"container selectors must be an array" end
    for key in pairs(selector) do if key~="container" and key~="minWidth" and key~="maxWidth" then return false,"unknown container selector field: "..tostring(key) end end
    if selector.container~=nil and (type(selector.container)~="string" or selector.container=="") then return false,"invalid container name" end
    if selector.minWidth==nil and selector.maxWidth==nil then return false,"container condition requires a width bound" end
    for _,key in ipairs({"minWidth","maxWidth"}) do if selector[key]~=nil then local v=selector[key];v=type(v)=="string" and theme[v] or v;if type(v)~="number" or v<0 or v~=v or v==math.huge then return false,"invalid container bound: "..key end end end
   end
   if selectorCount~=#selectors then return false,"container selectors must be an array" end
   valid,message=ValidateRule({base=branch.base,states=branch.states},theme,definition);if not valid then return valid,message end
  end
  if count~=#rule.conditions then return false,"element conditions must be an array" end
 end
 return true
end
function Library.ValidateStyleRule(rule,theme,definition,inheritedConditions)
 return ValidateRule(rule,theme,definition,inheritedConditions)
end
function Library:ValidateUtilities(directory,theme,compiler)
 if type(directory)~="table" then return false,"utilities must be a table" end
 local compile=compiler or CompileUtilities(directory);theme=theme or self.ResolveTheme()
 for name in pairs(directory) do
  local ok,rule=pcall(compile,name);if not ok then return false,rule end
  local valid,message=ValidateRule(rule,theme);if not valid then return valid,message end
 end
 return true
end
function Library:ValidateElements(overrides,defaults,theme,directory,compiler)
 if type(overrides)~="table" then return false,"elements must be a table" end
 if defaults~=nil and type(defaults)~="table" then return false,"element defaults must be a table" end
 theme=theme or self.ResolveTheme();local compile=compiler or CompileUtilities(directory or {})
 for id,entry in pairs(overrides) do
  if type(entry)~="table" then return false,"element rule must be a table: "..tostring(id) end
  local definition=defaults and defaults[id]
  if definition~=nil and type(definition)~="table" then return false,"element definition must be a table: "..tostring(id) end
  if defaults and not definition then return false,"unknown element: "..tostring(id) end
  if definition and (entry.slotKinds or entry.scope or entry.template~=nil) then return false,"element identity metadata is read-only: "..tostring(id) end
  if entry.slotKinds~=nil and type(entry.slotKinds)~="table" then return false,"element slotKinds must be a table" end
  for slot,kind in pairs(entry.slotKinds or empty) do if not Library.StyleSlotKinds[kind] then return false,"unknown element slot kind: "..tostring(slot) end end
  local ok,rule=pcall(compile,entry);if not ok then return false,rule end
  local valid,message=ValidateRule(rule,theme,definition);if not valid then return valid,message end
  valid,message=ValidateRule(entry,theme,definition);if not valid then return valid,message end
  local combined=rule
  if definition then
   local passed,result=pcall(function() return Merge(Merge({},compile(definition)),rule) end);if not passed then return false,result end
   combined=result;valid,message=ValidateRule(combined,theme,definition);if not valid then return valid,message end
  end
  local instanceKeys={};for key in pairs(entry.instances or empty) do instanceKeys[key]=true end;for key in pairs(definition and definition.instances or empty) do instanceKeys[key]=true end
  for key in pairs(instanceKeys) do
   local instance=entry.instances and entry.instances[key]
   local passed,compiled=pcall(function()
    local result=Merge({},combined);local default=definition and definition.instances and definition.instances[key]
    if default then Merge(result,compile(default)) end;if instance then Merge(result,compile(instance)) end;return result
   end);if not passed then return false,compiled end
   valid,message=ValidateRule(compiled,theme,definition);if not valid then return valid,message end
   if instance then valid,message=ValidateRule(instance,theme,definition);if not valid then return valid,message end end
  end
 end
 return true
end
local function Parse(path,defaults)
 local id,tail
 for candidate in pairs(defaults) do if path:sub(1,#candidate+1)==candidate.."." and (not id or #candidate>#id) then id=candidate;tail=path:sub(#candidate+2) end end
 if not id then return nil end
 if tail=="classes" then return id,"classes" end
 if not tail:match("^base%.") and not tail:match("^states%.") and not tail:match("^variants%.") and not tail:match("^conditions%.") then return nil end
 local parts={};for name in tail:gmatch("[^.]+") do parts[#parts+1]=name end
 return id,parts
end
function Library:GetElementField(path,defaults)
 defaults=defaults or self.ElementDefinitions;local id,parts=Parse(path,defaults);if not id or not defaults[id] then return nil end
 local definition=defaults[id]
 if parts=="classes" then return {type={"string","table"},types={"string","table"},default=Copy(definition.classes),ref=false} end
 local index=1;local branch=definition
 if parts[index]=="variants" then branch=definition.variants and definition.variants[parts[2]] or empty;index=3 end
 if parts[index]=="conditions" then
  local n=tonumber(parts[index+1]);if not n or n<1 or n%1~=0 or tostring(n)~=parts[index+1] then return nil end
  branch=branch.conditions and branch.conditions[n];if type(branch)~="table" then return nil end
  index=index+2
  local selector=branch;local key=parts[index]
  if key=="when" then
   local selectorIndex=tonumber(parts[index+1]);if not selectorIndex or selectorIndex<1 or selectorIndex%1~=0 or tostring(selectorIndex)~=parts[index+1] then return nil end
   selector=branch.when and branch.when[selectorIndex];if type(selector)~="table" then return nil end
   index=index+2;key=parts[index]
  end
  if key=="container" or key=="minWidth" or key=="maxWidth" then
   if #parts~=index or selector==branch and branch.when then return nil end
   if key=="container" then return {type={"string"},types={"string"},default=Copy(selector[key]),ref=false,inherited=selector[key]==nil} end
   local field=Library.StyleField(key,selector[key]);field.inherited=selector[key]==nil;return field
  end
  if selector~=branch then return nil end
 end
 if parts[index]=="classes" then
  if #parts~=index then return nil end
  return {type={"string","table"},types={"string","table"},default=Copy(branch.classes),ref=false,inherited=branch.classes==nil}
 end
 local section=parts[index];local slot,key
 if section=="base" then slot,key=parts[index+1],parts[index+2];if #parts~=index+2 then return nil end
 elseif section=="states" and parts[index+1] and Library._ParseState(parts[index+1])==parts[index+1] then slot,key=parts[index+2],parts[index+3];if #parts~=index+3 then return nil end
 else return nil end
 if not properties[key] then return nil end
 local kind=definition.slotKinds and definition.slotKinds[slot]
 if not kind and not (definition.base and definition.base[slot]) then return nil end
 if kind and (not Library.StyleSlotKinds[kind] or not Library.StyleSlotKinds[kind][key]) then return nil end
 local part
 if section=="base" then part=branch.base and branch.base[slot] else local group=branch.states and branch.states[parts[index+1]];part=group and group[slot] end
 local value=part and part[key]
 local field=Library.StyleField(key,value);field.slotKind=kind;field.inherited=value==nil;return field
end
function Library:GetElementSchema(defaults,id,paths)
 local result={};defaults=defaults or self.ElementDefinitions
 local function Visit(value,path)
  for name,item in pairs(value) do local full=path.."."..name
   local field=self:GetElementField(full,defaults)
   if field then result[full]=field
   elseif name~="slotKinds" and name~="scope" and type(item)=="table" then Visit(item,full) end
  end
 end
 if id then if defaults[id] then Visit(defaults[id],id) end else for name,entry in pairs(defaults) do Visit(entry,name) end end
 for _,path in ipairs(paths or empty) do if not result[path] then result[path]=self:GetElementField(path,defaults) end end
 return result
end
function Library:ListElementDefinitions(defaults,scope)
 local result={};for id,entry in pairs(defaults or self.ElementDefinitions) do if not scope or entry.scope==scope then result[#result+1]={id=id,scope=entry.scope,template=entry.template==true,slotKinds=Copy(entry.slotKinds)} end end
 table.sort(result,function(a,b) return a.id<b.id end);return result
end

function Library.AttachElements(UI)
 local C=UI.C
 UI.elementDefaults={};for id,entry in pairs(Library.ElementDefinitions) do UI.elementDefaults[id]=entry end;for id,entry in pairs(UI.options.elementDefaults or empty) do UI.elementDefaults[id]=entry end
 UI.elementOverrides=UI.options.elements or {};UI.utilities=UI.options.utilities or {}
 UI.elements=setmetatable({},{__mode="kv"});UI.elementIndex={};UI.elementScopes={};UI.elementActive=setmetatable({},{__mode="k"});UI.elementReferences={}
 local prepared=Compiled(UI.options,UI.utilities)
 if UI.options.styleStats then UI._styleStats={compiled=0,parsed=0,cached=0,available=prepared~=nil} end
 local compile=CompileUtilities(UI.utilities,prepared,UI._styleStats);local rules,aliases={},{}
 local function Slot(record,name)
  if not name or name=="root" then return record.target end
  local target=record.slots[name] or record.fallbackSlots and record.fallbackSlots[name]
  if target then return target end
  local family,key=name:match("^([^:]+):(.+)$");local host=record.target
  if family=="columns" then return host.labels and host.labels[key] or host.columns and host.columns[key]
  elseif family=="surface" then local count=0;for _,visual in ipairs(host._lycheeVisuals or empty) do if visual.SetColor then count=count+1;if count==tonumber(key) then return visual end end end
  elseif family=="columnButton" or family=="columnHandle" or family=="columnLine" then for index,definition in ipairs(host.definitions or empty) do if definition.key==key then local item=(family=="columnButton" and host.buttons or host.handles)[index];return family=="columnLine" and item.line or item end end end
  if name:find("/",1,true) then local item=record.slots;for part in name:gmatch("[^/]+") do item=item and item[tonumber(part) or part] end;return item end
  if name=="label" then return host.title elseif name=="icon" then return host.elementIcon elseif name=="surface" then
   if host.fill or host.alternate then return host.fill or host.alternate end
   for _,visual in ipairs(host._lycheeVisuals or empty) do if visual.SetColor then return visual end end
   if host.CreateTexture and host.HookScript then return C._UtilitySurface(host) end
  end
 end
 local function Slots(record)
  if not record.resolvedSlots then
   record.resolvedSlots=setmetatable({root=record.target},{__index=function(_,name) return Slot(record,name) end})
  end
  return record.resolvedSlots
 end
 local function Identity(record)
  local group=UI.elementIndex[record.template or record.id]
  local key=record.key;if key==nil then key=false end;if group then group[key]=record.target end
  if record.id~=record.template and record.template then local own=UI.elementIndex[record.id];if own then own[key]=record.target end end
 end
 local function Unindex(record)
  for index=1,2 do local id=index==1 and record.id or record.template or record.id;local group=UI.elementIndex[id];local key=record.key;if key==nil then key=false end;if group and group[key]==record.target then group[key]=nil end end
 end
 local declared=setmetatable({},{__mode="k"})
 local function HasDeclared(value)
  if not value then return false end
  if declared[value]~=nil then return declared[value] end
  local result=HasRules(value) or value.classes~=nil
  for _,part in pairs(value.instances or empty) do result=result or HasDeclared(part) end
  for _,part in pairs(value.variants or empty) do result=result or HasDeclared(part) end
  declared[value]=result;return result
 end
 local function BaseRule(id)
  local cached=rules[id]
  if not cached then
   local base=UI.elementDefaults[id] or empty;local override=UI.elementOverrides[id] or empty
   if not HasDeclared(base) and not HasDeclared(override) then rules[id]=empty;return empty end
   cached=Merge(Merge({},compile(base)),compile(override));rules[id]=cached
  end
  return cached
 end
 local function InstanceRule(combined,cached,id,key)
  for index=1,2 do
   local directory=index==1 and UI.elementDefaults or UI.elementOverrides;local entry=directory[id];local part=entry and entry.instances and entry.instances[key]
   if part then if combined==cached then combined=Merge({},cached) end;Merge(combined,compile(part)) end
  end
  return combined
 end
 local function Instance(record,template,key)
  local id=record.id
  template=template or id
  local base=BaseRule(template)
  if base==empty and BaseRule(id)==empty then return empty,empty end
  if template~=id then
   local group=aliases[template] or {};aliases[template]=group
   if not group[id] then group[id]=Merge(Merge({},base),BaseRule(id)) end
   base=group[id]
  end
  if record.ruleBase==base and record.instanceRules and key==record.key then return record.instanceRules,base end
  local combined=InstanceRule(base,base,template,key)
  if id~=template then combined=InstanceRule(combined,base,id,key) end
  return combined,base
 end
 local function Rules(record)
  local cached,base=Instance(record,record.template,record.key)
  if cached==empty and not record.classes and not record.boxRules then return empty end
  record.instanceRules,record.ruleBase=cached,base
  if record.classes then
   if not record.classRules or record.classBase~=cached then
    local classes=record.compiledClass or compile(record.classes)
    record.classRules=cached==empty and classes or Merge(Merge({},cached),classes);record.classBase=cached
   end
   cached=record.classRules
  end
  if record.boxRules then
   if cached==empty then return record.boxRules end
   if not record.boxCombined or record.boxBase~=cached then record.boxCombined=Merge(Merge({},cached),record.boxRules);record.boxBase=cached end
   cached=record.boxCombined
  end
  return cached
 end
 local heightKeys={"height","minHeight","maxHeight"}
 local function HasHeightPart(part)
  local root=part and part.root or empty
  for _,key in ipairs(heightKeys) do if root[key]~=nil then return true end end
  return false
 end
 local function HasHeightRules(rule)
  if HasHeightPart(rule.base) then return true end
  for _,part in pairs(rule.states or empty) do if HasHeightPart(part) then return true end end
  for _,branch in ipairs(rule.conditions or empty) do if HasHeightRules(branch) then return true end end
  for _,part in pairs(rule.variants or empty) do if HasHeightRules(part) then return true end end
  return false
 end
 local heightRuleFlags={}
 local function HasListHeightRules(list)
  local id=list.elementTemplate;if not id then return false end
  if heightRuleFlags[id]~=nil then return heightRuleFlags[id] end
  if HasHeightRules(BaseRule(id)) then heightRuleFlags[id]=true;return true end
  for _,directory in ipairs({UI.elementDefaults,UI.elementOverrides}) do
   local entry=directory[id]
   for _,part in pairs(entry and entry.instances or empty) do if HasHeightRules(compile(part)) then heightRuleFlags[id]=true;return true end end
  end
  heightRuleFlags[id]=false
  return false
 end
 UI.elementLists=setmetatable({},{__mode="k"})
 -- One immutable union per static template, and one match/dependency record
 -- per physical list. Business keys never allocate conditional controllers.
 local heightConditions={}
 local function HeightConditions(id)
  local cached=heightConditions[id];if cached then return cached end
  local selectors,indices={},{}
  local function Visit(rule)
   for _,branch in ipairs(rule.conditions or empty) do if HasHeightRules(branch) and not indices[branch] then selectors[#selectors+1]=branch;indices[branch]=#selectors end end
   for _,variant in pairs(rule.variants or empty) do Visit(variant) end
  end
  Visit(BaseRule(id))
  for _,directory in ipairs({UI.elementDefaults,UI.elementOverrides}) do
   local entry=directory[id];for _,instance in pairs(entry and entry.instances or empty) do Visit(compile(instance)) end
  end
  cached={selectors=selectors,indices=indices};heightConditions[id]=cached;return cached
 end
 function UI:_ReleaseListHeightConditions(list)
  local projection=list._elementHeightConditions
  if projection then self:_ReleaseConditions(projection);projection.released=true;projection.host,projection._conditionParent=nil,nil;list._elementHeightConditions=nil end
 end
 function UI:_PrepareListHeightConditions(list)
  local projection=list._elementHeightConditions;if not projection then return end
  self:_RefreshConditions(projection)
  if projection._conditionApplyNeeded then
   list.geometryDirty=true
   if list.flowText and not projection.flowInvalidated then list.flowText:Invalidate("conditions");projection.flowInvalidated=true end
  end
 end
 function UI:_CompleteListHeightGeometry(list)
  local projection=list._elementHeightConditions
  if projection then projection._conditionApplyNeeded,projection.flowInvalidated=nil,nil end
 end
 local function ApplyHeightConditions(projection)
  if projection.released or projection.applying then return end
  local list=projection.host
  UI:_PrepareListHeightConditions(list)
  if not projection._conditionApplyNeeded then return end
  projection.applying=true
  local ok,message=pcall(list.Refresh,list,true)
  projection.applying=false
  if not ok then error(message,0) end
  -- Flow consumes the projection only after its bounded index build commits.
  if not list.flowText then UI:_CompleteListHeightGeometry(list) end
 end
 function UI:_SyncListHeightConditions(list)
  if list.elementTemplate then list.elementHeights=HasListHeightRules(list) end
  if list.released or not list.elementTemplate or not list.ids or #list.ids==0 then self:_ReleaseListHeightConditions(list);return end
  local catalog=HeightConditions(list.elementTemplate)
  if #catalog.selectors==0 then self:_ReleaseListHeightConditions(list);return end
  local projection=list._elementHeightConditions
  if projection and projection.catalog==catalog then return end
  self:_ReleaseListHeightConditions(list)
  projection={host=list,_conditionParent=list.canvas,catalog=catalog,conditionSelectors=catalog.selectors,conditionMatches={},_listHeightProjection=true,Apply=ApplyHeightConditions}
  list._elementHeightConditions=projection
  local ok,message=pcall(self._BindConditions,self,projection,catalog.selectors)
  if not ok then self:_ReleaseListHeightConditions(list);error(message,0) end
 end
 local heightOrders=setmetatable({},{__mode="k"})
 local function GeometryPart(part,height,minHeight,maxHeight)
  local root=part and part.root
  if root then
   if root.height~=nil then height=Library.ResolveStyleValue(root.height,"height",UI._tokens,UI.fontScale) end
   if root.minHeight~=nil then minHeight=Library.ResolveStyleValue(root.minHeight,"minHeight",UI._tokens,UI.fontScale) end
   if root.maxHeight~=nil then maxHeight=Library.ResolveStyleValue(root.maxHeight,"maxHeight",UI._tokens,UI.fontScale) end
  end
  return height,minHeight,maxHeight
 end
 function UI:ResolveListElementHeight(list,key,fallback,row,index)
  local projection=list._elementHeightConditions
  if row and not list.rowElementState and not projection then
   local value=C.ElementValue(row,"root","height",fallback)
   value=math.max(C.ElementValue(row,"root","minHeight",0),math.min(C.ElementValue(row,"root","maxHeight",math.huge),value))
   return value
  end
  local current=row and UI.elements[row]
  local elementKey=list:GetElementKey(key,index)
  local record=current
  if not record or record.key~=elementKey then
   record=list._elementHeightRecord
   if not record then record={};list._elementHeightRecord=record end
   record.id=current and current.id or list.elementTemplate;record.template=current and current.template
   record.key=elementKey;record.instanceRules=nil
   record.classes=current and current.classes;record.classRules=nil
  end
  local controller=row and row._lycheeStyleController
  local variant=controller and controller.options.variant or current and current.variant or list.elementVariant
  local rule=Library.ResolveStyleVariant(Rules(record),variant)
  local height,minHeight,maxHeight=fallback,0,math.huge
  height,minHeight,maxHeight=GeometryPart(rule.base,height,minHeight,maxHeight)
  local matches=projection and projection.conditionMatches;local indices=projection and projection.catalog.indices
  for _,branch in ipairs(rule.conditions or empty) do if indices and matches[indices[branch]] then height,minHeight,maxHeight=GeometryPart(branch.base,height,minHeight,maxHeight) end end
  local order=heightOrders[rule]
  if not order then order=Library._BuildStateOrder(rule.states,nil,nil,rule.conditions);heightOrders[rule]=order end
  local active
  if list.rowElementState or order.predicates then
   active=list._elementHeightStates
   if not active then active={};list._elementHeightStates=active end
   for _,name in ipairs(stateOrder) do
    local value=controller and controller.active[name]==true or false
    if name=="selected" then value=key==list.selectedKey end
    local supplied
    if name=="checked" or name=="disabled" then supplied=list.rowElementState and list.rowElementState(key,index,name) end
    active[name]=supplied==nil and value or supplied==true
   end
   if active.disabled then active.hover,active.pressed=false,false end
   if order.predicates then
    for _,terms in ipairs(order.predicates) do active[terms.name]=Library._MatchState(terms,active,controller and controller.groups) end
   end
  end
  local disabled=active and active.disabled or not active and controller and controller.active.disabled
  for _,name in ipairs(order) do
   local enabled=active and active[name] or not active and (name=="selected" and key==list.selectedKey or name~="selected" and controller and controller.active[name])
   if disabled and (name=="hover" or name=="pressed") then enabled=false end
   if enabled then
    height,minHeight,maxHeight=GeometryPart(rule.states and rule.states[name],height,minHeight,maxHeight)
    for _,branch in ipairs(rule.conditions or empty) do if indices and matches[indices[branch]] then height,minHeight,maxHeight=GeometryPart(branch.states and branch.states[name],height,minHeight,maxHeight) end end
   end
  end
  return math.max(minHeight,math.min(maxHeight,height))
 end
 local bindingOptions={}
 local function BindElementStates(record,controller)
  local owner=record.stateOwner;if not owner then return end
  local hover,pressed,focus=false,false,false
  local order=controller.stateOrder
  local dependencies=order.dependencies or empty
  hover=order.hover or dependencies.hover
  pressed=order.pressed or dependencies.pressed
  focus=(order.focus or dependencies.focus) and owner.GetObjectType and owner:GetObjectType()=="EditBox"
  local mask=(hover and 1 or 0)+(pressed and 2 or 0)+(focus and 4 or 0)
  local bound=record.boundController==controller and record.bound or 0
  if mask==0 then return end
  local added=(hover and bound%2==0 and 1 or 0)+(pressed and math.floor(bound/2)%2==0 and 2 or 0)+(focus and math.floor(bound/4)%2==0 and 4 or 0)
  if added==0 then return end
  local options=bindingOptions[mask]
  if not options then options={hover=hover,pressed=pressed,focus=focus};bindingOptions[mask]=options end
  controller:Bind(owner,options)
  record.bound=bound+added;record.boundController=controller
 end
 local function References(record,part)
  for _,values in pairs(part or empty) do if values.points then for _,point in ipairs(values.points) do local reference=point[2]
   if type(reference)=="string" and reference:sub(1,1)=="@" then local id=reference:match("^@([^#]+)");if not UI.elementIndex[id] then UI.elementIndex[id]=setmetatable({},{__mode="v"});for _,other in pairs(UI.elements) do if other.id==id or other.template==id then local key=other.key;if key==nil then key=false end;UI.elementIndex[id][key]=other.target end end end;local targets=UI.elementReferences[id] or setmetatable({},{__mode="k"});UI.elementReferences[id]=targets;targets[record.target]=true end
  end end end
 end
 local function RuleReferences(record,value)
  References(record,value.base)
  for _,part in pairs(value.states or empty) do References(record,part) end
  for _,branch in ipairs(value.conditions or empty) do RuleReferences(record,branch) end
  for _,variant in pairs(value.variants or empty) do RuleReferences(record,variant) end
 end
 local function Apply(record)
  if record.owner and not record.owner:IsOwned() then return record.target end
  local rule=Rules(record);local active=HasRules(rule)
  if not active and not record.applied then return record.target end
  UI.elementActive[record.target]=active and true or nil
  local scope=record.scope or false;local group=UI.elementScopes[scope]
  if not group then group=setmetatable({},{__mode="k"});UI.elementScopes[scope]=group end
  group[record.target]=active and true or nil
  for id,targets in pairs(UI.elementReferences) do targets[record.target]=nil end
  RuleReferences(record,rule)
  if active or record.applied then
   local controller=UI:_BindFixedElement(record.target,active and rule or nil,Slots(record),record.variant);record.applied=active
   if controller and record.variant~=nil and controller.options.variant~=record.variant then controller:SetVariant(record.variant) end
   if active then BindElementStates(record,controller) end
  end
  return record.target
 end
 function C.ResolveElementReference(target,reference,root)
  local host=root or target;local record=UI.elements[host]
  if reference=="$parent" then return target:GetParent() elseif reference=="$root" then return host
  elseif reference:sub(1,1)=="$" then return record and Slot(record,reference:sub(2))
  elseif reference:sub(1,1)=="@" then local id,slot=reference:match("^@([^#]+)#?(.*)$");return UI:_FindAnchor(id,slot~="" and slot or nil) end
  return _G[reference]
 end
 local validClassRules=setmetatable({},{__mode="k"})
 local BindElement
 function C.Classes(target,classes,slots)
  local record=UI.elements[target]
  if record and record.classes==classes and (not slots or record.slots==slots) then
   local controller=target._lycheeStyleController
   if record.classPending or controller and controller._applyFailed then Apply(record);record.classPending=nil end
   return target
  end
  local rule,indexed=compile(classes,true)
  if not validClassRules[rule] then
   -- Share validation only between interned rows of this context. Always
   -- check the new root, changed slots, branches and new state tables.
   local valid,reason=ValidateRule(rule,UI._tokens,nil,nil,indexed and UI._verifiedClass)
   if not valid then error(reason,2) end
   if indexed then UI._verifiedClass=rule end
   validClassRules[rule]=true
  end
  if not record then
   BindElement(target,"__classes",{classes=classes,slots=slots},rule)
  else
   if slots and slots~=record.slots then error("cannot replace existing element slots",2) end
   record.classes,record.compiledClass,record.classRules=classes,rule,nil
   record.classPending=true;Apply(record);record.classPending=nil
  end
  return target
 end
 BindElement=function(target,id,options,compiledClass)
  if target._lycheeElementContext and target._lycheeElementContext~=UI or target._lycheeBoxContext and target._lycheeBoxContext~=UI then error("element belongs to another Context; release it before rebinding",2) end
  local previous=target._lycheeStyleController
  if previous and previous.context and previous.context~=UI then
   if previous.hasOverrides then error("style belongs to another Context; release it before rebinding",2) end
   previous:Release()
  end
  options=options or {};local record=UI.elements[target]
  if record and record.id==id and record.template==options.template and record.key==options.key and record.scope==options.scope and record.slots==(options.slots or target) and record.classes==options.classes and record.variant==options.variant and record.owner==options.owner and (not options.stateOwner or record.stateOwner==options.stateOwner) and (not options.rowTemplate or target.elementTemplate==options.rowTemplate) and (not options.rowElementKey or target.rowElementKey==options.rowElementKey) and (not options.rowElementState or target.rowElementState==options.rowElementState) then return Apply(record) end
  if record then Unindex(record);if record.applied then UI:_BindFixedElement(target,nil,Slots(record)) end end
  local controller=target._lycheeStyleController
  local kind=target.GetObjectType and target:GetObjectType()
  local stateOwner=options.stateOwner
  if stateOwner==nil and not controller and target.HookScript and kind~="Texture" and kind~="MaskTexture" and kind~="FontString" then stateOwner=target end
  local boxRules=record and record.boxRules
  record={target=target,id=id,slots=options.slots or target,boxRules=boxRules}
  if options.template~=nil then record.template=options.template end
  if options.key~=nil then record.key=options.key end
  if options.scope~=nil then record.scope=options.scope end
  if options.classes~=nil then record.classes,record.compiledClass=options.classes,compiledClass;record.classPending=true end
  if options.owner~=nil then record.owner=options.owner end
  if stateOwner~=nil then record.stateOwner=stateOwner end
  if options.variant~=nil then record.variant=options.variant end
  if controller then record.fallbackSlots=controller.options.slots end
  target._lycheeElementRecord=record
  UI.elements[target]=record
  target._lycheeElementContext=UI
  if not UI.elementDefaults[id] and not UI.elementDefaults[record.template or id] then UI.elementDefaults[id]={base={root={}}} end
  local list=target._lycheeList
  if list and not UI.elementLists[list] then
   UI.elementLists[list]=true
   list.bodyHeight=list.rowStyle and UI:ResolveValue(list.rowStyle.rowHeight) or list.rows[1] and list.rows[1]:GetHeight() or list.bodyHeight
   list.elementHeights=HasListHeightRules(list)
   if list.elementHeights then list.geometryDirty=true end
  end
  target._lycheeElementOwner=options.owner;Identity(record);Apply(record);record.classPending=nil
  if options.rowTemplate or target.elementTemplate then
   local previousTemplate=target.elementTemplate
   target.elementTemplate=options.rowTemplate or target.elementTemplate;target.elementScope=options.scope;target.elementRowSlots=options.rowSlots
   target.rowElementKey=options.rowElementKey or target.rowElementKey
   target.rowElementState=options.rowElementState or target.rowElementState
   if previousTemplate~=target.elementTemplate then target._elementHeightRecord=nil end
   target.elementHeights=HasListHeightRules(target);UI.elementLists[target]=true
   if target.elementHeights then target.geometryDirty=true end
   UI:_SyncListHeightConditions(target)
   for _,row in ipairs(target.rows or empty) do C.Element(row,target.elementTemplate,{template=target.elementTemplate,key=target:GetElementKey(row.key,row._lycheeListIndex),scope=options.scope,slots=options.rowSlots or row});row._lycheeElementRegistered=true end
   if previousTemplate~=target.elementTemplate and target.RefreshGeometry then target:RefreshGeometry() end
  end
  for other in pairs(UI.elementReferences[id] or empty) do if other~=target then C.ApplyElement(other) end end
  return target
 end
 function C.Element(target,id,options) return BindElement(target,id,options) end
 function C.RekeyElement(target,key,template)
  local record=UI.elements[target];if not record then return target end
  if record.key==key and (not template or record.template==template) then return target end
  template=template or record.template
  local instance,base=Instance(record,template,key)
  local unchanged=instance==(record.instanceRules or empty)
  Unindex(record)
  if not unchanged and record.applied then UI:_BindFixedElement(target,nil,Slots(record)) end
  record.key,record.template=key,template
  if instance~=empty or record.instanceRules then record.instanceRules,record.ruleBase=instance,base end
  Identity(record)
  if unchanged then
   if not record.applied then return target end
   local controller=target._lycheeStyleController
   if controller and controller.fixedElement==Rules(record) and (record.variant==nil or controller.options.variant==record.variant) then
    local slots=Slots(record)
    for name in pairs(controller.compiled or empty) do
     local slot=controller.records[name]
     if slots[name]~=(slot and slot.target) then return Apply(record) end
    end
    controller:Apply(true);return target
   end
  end
  return Apply(record)
 end
 function C.ReleaseElement(target)
  if target._lycheeElementContext and target._lycheeElementContext~=UI then return target end
  local record=UI.elements[target];if not record then return target end
  if target.elementTemplate then
   UI:_ReleaseListHeightConditions(target)
   target.elementTemplate,target.elementHeights=nil,nil;UI.elementLists[target]=nil
   for _,row in ipairs(target.rows or empty) do C.ReleaseElement(row);row._lycheeElementRegistered=nil end
   target._elementHeightRecord,target._elementHeightStates=nil,nil
  end
  Unindex(record);if record.applied then
   if record.owner and not record.owner:IsOwned() then
    local controller=target._lycheeStyleController;if controller then controller:Release(true) end
   else UI:_BindFixedElement(target,nil,Slots(record)) end
  end
  target._lycheeElementRecord=nil
  target._lycheeElementOwner,target._lycheeElementContext,target._lycheeBoxRules=nil,nil,nil;UI.elements[target]=nil;UI.elementActive[target]=nil
  for _,targets in pairs(UI.elementReferences) do targets[target]=nil end
  local group=UI.elementScopes[record.scope or false];if group then group[target]=nil end
  if target.rows and target.RefreshGeometry then target:RefreshGeometry() end
  return target
 end
 -- Box contributes a separate physical-object rule layer. Rebinding an
 -- element identity keeps it; releasing Box removes only that contribution.
 local boxInputs=setmetatable({},{__mode="k"})
 function C.RegisterBoxRules(target,spec)
  local rule=boxInputs[spec]
  if not rule then
   if spec.classes and not spec.conditions then rule=compile(spec.classes)
   else rule=compile({classes=spec.classes,conditions=spec.conditions}) end
   local valid,message=ValidateRule(rule,UI._tokens)
   if not valid then error(message,2) end
   boxInputs[spec]=rule
  end
  local record=UI.elements[target]
  if not record then C.Element(target,"__layout.box");record=UI.elements[target];record.boxSynthetic=true end
  if record.boxRules==rule then return target end
  record.boxRules,record.boxCombined,record.boxBase=rule,nil,nil
  target._lycheeBoxRules=true
  return Apply(record)
 end
 function C.ClearBoxRules(target)
  local record=UI.elements[target]
  if record and record.boxRules then
   if record.boxSynthetic then return C.ReleaseElement(target) end
   record.boxRules,record.boxCombined,record.boxBase=nil,nil,nil
   target._lycheeBoxRules=nil
   Apply(record)
  end
  return target
 end
 function C.ApplyElement(target) local record=UI.elements[target];if record and record.applied and (not record.owner or record.owner:IsOwned()) then local controller=target._lycheeStyleController;if controller then controller:Apply(true) end end;return target end
 function C.SetElementState(target,name,value) local controller=target._lycheeStyleController;if controller then controller:SetState(name,value) end;return target end
 function UI:_FindAnchor(id,slot,key)
  local group=UI.elementIndex[id];if key==nil then key=false end;local target=group and group[key]
  local record=target and UI.elements[target];return record and Slot(record,slot)
 end
 function UI:GetElementField(path) return Library:GetElementField(path,self.elementDefaults) end
 function UI:GetElementSchema(id,paths) return Library:GetElementSchema(self.elementDefaults,id,paths) end
 function UI:ApplyElements(scope)
  local group=self.elementActive;if scope then group=self.elementScopes[scope] end
  for target in pairs(group or empty) do C.ApplyElement(target) end
 end
 local function RuleValue(rule,slot,key,controller)
  if not rule then return end
  local part=rule.base and rule.base[slot];local value=part and part[key]
  if controller and rule.states then for _,name in ipairs(controller.stateOrder or stateOrder) do local group=rule.states[name];part=group and group[slot];if controller.active[name] and part and part[key]~=nil then value=part[key] end end end
  return value
 end
 function C.ElementValue(target,slot,key,fallback)
  local record=UI.elements[target];if not record then return fallback end
  slot=slot or "root"
  local controller=target._lycheeStyleController
  local value=RuleValue(Library.ResolveStyleVariant(Rules(record),controller and controller.options.variant or record.variant),slot,key,controller)
  local native=Slot(record,slot)
  if native then local shared,hasShared=C.SharedElementValue(native,key);if hasShared then value=shared end end
  if value==nil then return fallback end
  if key=="points" then return value end
  return Library.ResolveStyleValue(value,key,UI._tokens,UI.fontScale)
 end
 function UI:GetElementValue(id,slot,key,fallback,businessKey,variant) return self:ResolveElementValue(id,slot,key,fallback,businessKey,variant) end
 function UI:ResolveElementValue(id,slot,key,fallback,businessKey,variant)
  local rule=Library.ResolveStyleVariant(Rules({id=id,key=businessKey}),variant);local part=rule.base and rule.base[slot or "root"];local value=part and part[key]
  if value==nil then return fallback end;return Library.ResolveStyleValue(value,key,self._tokens,self.fontScale)
 end
 local valid,message=Library:ValidateUtilities(UI.utilities,UI._tokens,compile);if not valid then error(message,2) end
 valid,message=Library:ValidateElements(UI.elementDefaults,nil,UI._tokens,UI.utilities,compile);if not valid then error(message,2) end
 valid,message=Library:ValidateElements(UI.elementOverrides,UI.elementDefaults,UI._tokens,UI.utilities,compile);if not valid then error(message,2) end
end
