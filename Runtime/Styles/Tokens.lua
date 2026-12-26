local _,ns=...
local L=ns.LycheeUILoad
if not L then return end
local Context=L.Context
local weak={__mode="k"}
local function Remove(live,links,name)
 local link=links[name]
 if not link or link.live~=live then return end
 for i=1,#link do
  local key=link[i]
  local bucket=live.keys[key]
  bucket[link]=nil
  if not next(bucket) then live.keys[key]=nil end
 end
 links[name]=nil;link.live=nil
end
function Context:_DropTokens(host,name)
 local links=host._lycheeTokenLinks
 if not links then return end
 if name then Remove(self._tokenLive,links,name)
 else for k in pairs(links) do Remove(self._tokenLive,links,k) end end
 if not next(links) then host._lycheeTokenLinks=nil end
end
-- The target owns the record. Reverse buckets never root a released Frame,
-- a Lua-only layout or a user callback that captures its own target.
function Context:_Watch(host,name,write,...)
 local live=self._tokenLive
 local links=host._lycheeTokenLinks
 if links then Remove(live,links,name) end
 local link
 for i=1,select("#",...) do
  local key=select(i,...)
  if type(key)=="string" and self._tokens[key]~=nil and type(self._tokens[key])~="table" then
   if not link then
    if not links then links={};host._lycheeTokenLinks=links end
    link={target=host,live=live,write=write};links[name]=link
   end
   local bucket=live.keys[key]
   if not bucket then bucket=setmetatable({},weak);live.keys[key]=bucket end
   if not bucket[link] then bucket[link]=true;link[#link+1]=key end
  end
 end
 return link
end
function Context:BindTokens(host,keys,write)
 if not self._tokenLive or not host or type(write)~="function" then error("BindTokens requires liveTokens=true, a target and a writer",2) end
 if type(keys)=="string" then keys={keys} end
 if type(keys)~="table" or #keys==0 or #keys>1000 then error("expected 1..1000 token names",2) end
 for i=1,#keys do
  local key=keys[i]
  if type(key)~="string" or self._tokens[key]==nil or type(self._tokens[key])=="table" then error("use BindColor for colors, expected a scalar token: "..tostring(key),2) end
 end
 local prior=host._lycheeTokenLinks and host._lycheeTokenLinks.consumer
 if prior and prior.live~=self._tokenLive then error("token target owned by another Context",2) end
 self:_Watch(host,"consumer",write,unpack(keys))
 write(host,self,nil)
 return host
end
function Context:UnbindTokens(host) self:_DropTokens(host,"consumer") end

local function Owns(ui,host,key,value)
 local owns=rawget(ui.C,"OwnsStyle")
 return owns and host._lycheeFixedRecords and owns(host,"root",key,value)
end
local function Managed(host,axis)
 local layout=host._lycheeLayoutFields and host._lycheeLayoutFields[axis]
 if not layout then return false end
 local record=layout.records and layout.records[host]
 if not record or layout.mode~="flex" or record[axis.."Ref"]~=nil then return true end
 if (axis=="height")==layout.vertical then
  return record.basis~=nil or (record.grow or 0)>0 or (record.shrinkFactor or 0)>0
 end
 return record.align=="stretch"
end
local function Resize(host,ui,dirty,link)
 local w,h=link.width,link.height
 local newW,newH
 if dirty[w] then
  local n=ui._tokens[w]
  if not Owns(ui,host,"width",n) and not Managed(host,"width")
    and math.abs(host:GetWidth()-link.w)<.01 then newW=n;link.w=n end
 end
 if dirty[h] then
  local n=ui._tokens[h]
  if not Owns(ui,host,"height",n) and not Managed(host,"height")
    and math.abs(host:GetHeight()-link.h)<.01 then newH=n;link.h=n end
 end
 if newW and newH then host:SetSize(newW,newH)
 elseif newW then host:SetWidth(newW)
 elseif newH then host:SetHeight(newH) end
 ui:_TokenLayout(host)
end
function Context:_WatchSize(host,width,height)
 local link=self:_Watch(host,"size",Resize,width,height)
 if link then
  link.width,link.height=width,height
  link.w,link.h=self:ResolveValue(width),self:ResolveValue(height)
 end
end
local function LayoutOwner(work,frame)
 if not frame then return end
 local owner=frame._lycheeLayoutOwner
 if owner then work.layouts[owner]=true end
 local inputs=frame._lycheeLayoutInputs
 if inputs then
  if inputs.mode then work.layouts[inputs]=true
  else for layout in pairs(inputs) do work.layouts[layout]=true end end
 end
 if frame._lycheeBoxLayout then work.layouts[frame._lycheeBoxLayout]=true end
end
function Context:_TokenLayout(host,text)
 local work=self._tokenLive.work
 if not work then return end
 LayoutOwner(work,host)
 if text then
  local owner=host.GetParent and host:GetParent()
  while owner do
   LayoutOwner(work,owner)
   if self.fontLayouts[owner] then work.text[owner]=true end
   owner=owner.GetParent and owner:GetParent()
  end
 end
end
local function WriteLayout(layout,ui)
 ui._tokenLive.work.layouts[layout]=true
end
local function Collect(theme,keys,key)
 if type(key)=="string" and theme[key]~=nil and type(theme[key])~="table" then keys[key]=true end
end
local function CollectOptions(theme,keys,spec)
 if not spec then return end
 for key,v in pairs(spec) do
  if type(v)=="string" then Collect(theme,keys,v)
  elseif type(v)=="table" and (key=="padding" or key=="margin" or key=="inset") then
   for _,value in pairs(v) do Collect(theme,keys,value) end
  end
 end
end
local function WatchKeys(ui,host,name,writer,keys)
 local list={}
 for key in pairs(keys) do list[#list+1]=key end
 return ui:_Watch(host,name,writer,unpack(list))
end
function Context:_WatchLayout(layout)
 local keys={}
 CollectOptions(self._tokens,keys,layout.options)
 for i=1,#layout.items do
  local item=layout.items[i]
  if item.frame then CollectOptions(self._tokens,keys,item) end
 end
 WatchKeys(self,layout,"layout",WriteLayout,keys)
end
function Context:_WatchBox(target,spec,writer)
 local keys={}
 if type(spec)=="table" then CollectOptions(self._tokens,keys,spec) else Collect(self._tokens,keys,spec) end
 local link=WatchKeys(self,target,"box",writer,keys)
 if link then link.spec=spec end
end
local function CollectStyles(theme,keys,body)
 for key,value in pairs(body) do
  if type(value)=="string" then Collect(theme,keys,value)
  elseif key=="points" or key=="padding" then
   for _,item in pairs(value) do
    if type(item)=="table" then Collect(theme,keys,item[4]);Collect(theme,keys,item[5])
    else Collect(theme,keys,item) end
   end
  end
 end
end
local function CollectRule(theme,keys,rule)
 if rule.base then CollectStyles(theme,keys,rule.base) end
 if rule.states then for _,body in pairs(rule.states) do CollectStyles(theme,keys,body) end end
 if rule.conditions then for _,branch in ipairs(rule.conditions) do CollectRule(theme,keys,branch) end end
end
local function WriteRules(controller,ui)
 ui._tokenLive.work.controllers[controller]=true
end
function Context:_WatchRules(controller)
 local keys={}
 for _,rule in pairs(controller.compiled) do CollectRule(self._tokens,keys,rule) end
 for _,branch in ipairs(controller.conditionSelectors or {}) do
  for _,s in ipairs(branch.when or {branch}) do
   Collect(self._tokens,keys,s.minWidth);Collect(self._tokens,keys,s.maxWidth)
  end
 end
 WatchKeys(self,controller,"rules",WriteRules,keys)
end
local function UpdateRules(ui,controller,dirty)
 if controller.released then return end
 local pending=false
 if controller.conditionSelectors then
  for _,branch in ipairs(controller._conditionBindings or {}) do
   for _,binding in ipairs(branch) do
    if dirty[binding.minKey] then binding.minWidth=ui._tokens[binding.minKey];controller._conditionDirty=true end
    if dirty[binding.maxKey] then binding.maxWidth=ui._tokens[binding.maxKey];controller._conditionDirty=true end
   end
  end
  if controller._conditionDirty and ui:_RefreshConditions(controller) then pending=true;ui:_TokenLayout(controller.host) end
 end
 for _,record in pairs(controller.records) do
  local wanted=record.requested
  if wanted then
   for key,value in pairs(wanted) do
    if dirty[value] or type(value)=="table" and (key=="padding" or key=="points") then
     wanted[key]=nil
     pending=true
     ui:_TokenLayout(record.target)
    end
   end
  end
 end
 if pending then controller:Apply(false,nil,true) end
end
local function Flush(ui,live,work,dirty)
 local n=0
 -- Measured insets and text wrapping must see the new intrinsic size.
 for link in pairs(work.writers) do
  if link.live==live and link.write==Resize then Resize(link.target,ui,dirty,link);n=n+1 end
 end
 for link in pairs(work.writers) do
  if link.live==live and link.write~=Resize then link.write(link.target,ui,dirty,link);n=n+1 end
 end
 for controller in pairs(work.controllers) do UpdateRules(ui,controller,dirty) end
 for host in pairs(work.text) do if ui.fontLayouts[host] and host.LayoutFonts then host:LayoutFonts() end end
 local count=0
 for layout in pairs(work.layouts) do
  if not layout.released then
   layout.cached=false
   if layout.Invalidate then layout:Invalidate("tokens") end
   if not (layout.options.track and not layout.parent:IsVisible()) then layout:Layout();count=count+1 end
  end
 end
 local m=rawget(ui,"Motion")
 if m and m.UpdateTokens then m:UpdateTokens(dirty) end
 return n,count
end
local empty={}
function Context:SetTokens(patch)
 local live=self._tokenLive
 if not live or type(patch)~="table" then error("SetTokens requires liveTokens=true and a token map",2) end
 if live.work or self._recoloring then error("recursive token update",2) end
 local theme=self._tokens
 local scalar,colors=false,false
 for key,value in pairs(patch) do
  local current=theme[key]
  if current==nil or key=="media" then error("unknown or construction-only token: "..tostring(key),2) end
  if type(current)=="table" then colors=true
  elseif value==false and live.overrides[key]~=nil or value~=false and live.overrides[key]~=value then scalar=true end
 end
 if not scalar then
  if not colors then return 0,0,0 end
  local only=patch
  for key in pairs(patch) do if type(theme[key])~="table" then
   only={};for k,v in pairs(patch) do if type(theme[k])=="table" then only[k]=v end end;break
  end end
  local writes,n=self:SetColors(only)
  return writes,n,0
 end
 local key,value=next(patch)
 local single=not colors and key and not next(patch,key) and L._IndependentNumber(self,key,value)
 local palette,dirty,n=empty,{},0
 if single then
  live.overrides[key]=value or nil
  if theme[key]==single then return 0,0,0 end
  theme[key],dirty[key],n=single,true,1
 else
  -- Validate the complete candidate before committing any scalar or color.
  local candidate={};palette={}
  for key,value in pairs(self.options.theme or empty) do candidate[key]=value end
  for key,value in pairs(live.overrides) do candidate[key]=value end
  for key,value in pairs(patch) do
   if type(theme[key])=="table" then
    if value~=false then candidate[key]=value end
    palette[key]=value
   elseif value==false then candidate[key]=self.options.theme and self.options.theme[key] or nil
   else candidate[key]=value end
  end
  local ok,message,resolved=L:ValidateTheme(candidate,self.themeDefaults)
  if not ok then error(message,2) end
  if resolved.font=="" then error("expected a font path",2) end
  for key,value in pairs(patch) do if type(theme[key])~="table" then live.overrides[key]=value or nil end end
  for key,value in pairs(resolved) do
   if type(value)~="table" and key~="media" and theme[key]~=value then
    theme[key]=value;dirty[key]=true;n=n+1
   end
  end
 end
 if dirty.font then self.fontPath=live.overrides.font or self.options.font or theme.font end
 local alpha=dirty.actionHoverAlpha or dirty.actionPressedAlpha or dirty.selectedPressAlpha or dirty.glowTint or dirty.modalScrimAlpha
 local paints,changed=0,0
 if colors or alpha then paints,changed=L._ApplyColors(self,palette,alpha and dirty or nil) end
 if n==0 then return paints,changed,0 end
 local work=live.scratch or {writers={},controllers={},text={},layouts={}}
 for key in pairs(dirty) do
  local bucket=live.keys[key]
  if bucket then for link in pairs(bucket) do work.writers[link]=true end end
 end
 live.work=work
 local success,writes,layouts=pcall(Flush,self,live,work,dirty)
 live.work=nil
 -- Do not pin an unusually large window in the scratch tables.
 if success and writes<256 and layouts<32 then
  wipe(work.writers);wipe(work.controllers);wipe(work.text);wipe(work.layouts)
  live.scratch=work
 else live.scratch=nil end
 if not success then error(writes,0) end
 return paints+writes,n+changed,layouts
end
function Context:ResetTokens()
 if not self._tokenLive then error("ResetTokens requires liveTokens=true",2) end
 local patch={}
 for key in pairs(self._tokenLive.overrides) do patch[key]=false end
 for key in pairs(self._liveColors) do patch[key]=false end
 return self:SetTokens(patch)
end
