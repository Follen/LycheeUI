local addonName, private = ...
-- Monotonic embed priority. The public release number is versionString.
-- Keep this above the released 2.0.0 build 20104.
local VERSION=20105
-- A v1 addon must never resolve a v2 runtime with its v1 media directory.
local Library=_G.LycheeUI2
private.LycheeUILoad,private.LycheeUILoadVersion=nil,nil
if Library and Library.version and Library.version>=VERSION then private.LycheeUI=Library;return end
Library=Library or {}
_G.LycheeUI2 = Library
private.LycheeUI,private.LycheeUILoad,private.LycheeUILoadVersion=Library,Library,VERSION
private.LycheeCatalogs={}
local function DefaultMedia(addon)
 return "Interface\\AddOns\\"..addon..(addon=="LycheeUI" and "\\Media\\" or "\\Libs\\LycheeUI\\Media\\")
end
Library.media=DefaultMedia(addonName)
-- Existing contexts retain their original prototype during an embedded upgrade.
-- New contexts receive only the API declared by this version.
local Context = {}
Library.Context = Context
Context.__index = Context

-- A context owns its input registry, menus and animation driver. No login state.
local builtinsValidated=false
local weakKeys={__mode="k"}
local idleJobs={}
function Library:CreateContext(options)
 options=options or {}
 if options.fontScale and (type(options.fontScale)~="number" or options.fontScale<=0 or options.fontScale~=options.fontScale or options.fontScale==math.huge) then error("fontScale must be a finite positive number",2) end
 local valid,message,theme
 local defaults=options.themeDefaults
 local builtin=not defaults and not options.theme and self.ResolveTheme==self._BuiltinTheme and self.ResolveRecipes==self._BuiltinRecipes
 if builtin and builtinsValidated then theme=self._DefaultTheme() end
 if defaults and (type(defaults)~="table" or next(defaults)~=nil or getmetatable(defaults)~=nil) then
  valid,message,theme=self:ValidateTheme(defaults,defaults);if not valid then error(message,2) end
 end
 local overrides=options.theme
 if not theme or defaults and getmetatable(defaults)~=nil or overrides and (type(overrides)~="table" or next(overrides)~=nil or getmetatable(overrides)~=nil) then
  valid,message,theme=self:ValidateTheme(overrides or {},defaults);if not valid then error(message,2) end
 end
 if builtin and not builtinsValidated then theme=self._DefaultTheme() end
 if options.media then theme.media=options.media elseif options.addon then theme.media=DefaultMedia(options.addon) end
 local client=self:CreateClientGate(options.clientAPI)
 if options.clientAPI and not (overrides and overrides.font or defaults and defaults.font) then
  theme.font=self._ClientFont(client.api) or theme.font
 end
 local context=setmetatable({_tokens=theme,_motionJobs=idleJobs,C={},options=options,parent=options.parent or UIParent,
  inputs=options.inputs or {},L=options.text or {},frame=options.frame,
  fontScale=options.fontScale or 1,fontPath=options.font or theme.font,
  fontStyles=setmetatable({},weakKeys),fontLayouts=setmetatable({},weakKeys),
  themeDefaults=options.themeDefaults or {}},Context)
 if options.liveTokens then context._tokenLive={keys={},overrides={}} end
 if options.liveColors or options.liveTokens then self._EnableColors(context) end
 context.Client=client
 self.AttachWidgets(context)
 if options.materials or options.liveMaterials then context:SetMaterials(options.materials or {}) end
 local builtinRecipes=builtin and not options.recipes and not options.recipeDefaults
 if not builtinRecipes or not builtinsValidated then
  valid,message=self:ValidateRecipes(options.recipes or {},options.recipeDefaults,theme)
  if not valid then error(message,2) end
  if builtinRecipes then builtinsValidated=true end
 end
 if options.utilities or options.elements or options.elementDefaults or options.styleStats or self._HasCompiled(options) then self.AttachElements(context) end
 return context
end
function Context:GetToken(key) return self._tokens[key] end
function Context:ResolveValue(value) return type(value)=="string" and self._tokens[value] or value end
function Context:GetFontSize(value)
 local role=Library.TextStyles[value];if role then value=role.fontSize end
 local size=(self:ResolveValue(value or "bodySize")+self._tokens.fontSizeDelta)*self.fontScale
 if size<=0 or size~=size or size==math.huge then error("effective font size must be finite and positive",2) end
 return size
end
function Context:GetLineHeight(value)
 local role=Library.TextStyles[value];if role then value=role.lineHeight end
 local height=(self:ResolveValue(value)+self._tokens.lineHeightDelta)*self.fontScale
 if height<=0 or height~=height or height==math.huge then error("effective line height must be finite and positive",2) end
 return height
end
-- Weak target keys retain bindings only for the lifetime of their visual objects.
-- Only registered component text and currently owned native leases are restyled.
function Context:SetFont(path,scale)
 path=path or self.fontPath
 if scale and (type(scale)~="number" or scale<=0 or scale~=scale or scale==math.huge) then error("fontScale must be a finite positive number",2) end
 local changed=self.fontPath~=path or scale and self.fontScale~=scale
 self.fontPath=path
 if scale then self.fontScale=scale end
 if not changed then return false end
 if rawget(self.C,"RefreshFonts") then self.C.RefreshFonts();self:RefreshFontRules() end
 if rawget(self.C,"RefreshLayouts") then self.C.RefreshLayouts() end
 for target in pairs(self.fontLayouts) do if target.LayoutFonts then target:LayoutFonts() end end
 if rawget(self,"_LayoutOpenMenu") then self:_LayoutOpenMenu() end
 for header in pairs(self.tableHeaders or {}) do if header.layoutWidth then header:Layout(header.layoutWidth) end end
 if rawget(self,"nativeControls") then for lease in pairs(self.nativeControls) do
  if lease:IsOwned() and lease.RefreshStyle then lease:RefreshStyle() end
 end end
 return true
end
function Context:IsReducedMotion()
 local setting=self.options.reducedMotion
 return type(setting)=="function" and setting() or setting==true
end
function Context:IsHiding()
 local setting=self.options.isHiding
 return self.hiding==true or (type(setting)=="function" and setting() or setting==true)
end
local type,rawget=type,rawget
function Context:SetText(region,value)
 if type(value)~="string" then value=tostring(value or "") end
 local previous=region._text
 if previous==value then return end
 -- An EditBox can change outside this setter. Keep label caching off owned
 -- inputs so that clear, typing or a nested callback cannot stale the cache.
 if previous==nil and region._lycheeEdit then
  if region:GetText()==value then return end
  region:SetText(value)
 else
  region:SetText(value);region._text=value
 end
 -- Layout ownership is stored directly on a region. Avoid three native
 -- method lookups on ordinary labels. Userdata keeps normal field access.
 if type(region)=="table" then
  if not (rawget(region,"_lycheeBoxLayout") or rawget(region,"_lycheeLayoutFields") or rawget(region,"_lycheeLayoutInputs")) then return end
 elseif not (region._lycheeBoxLayout or region._lycheeLayoutFields or region._lycheeLayoutInputs) then return end
 self.C.InvalidateLayout(region,"text")
end
function Context:Color(region,color)
 if region._color~=color then
  region:SetTextColor(unpack(color));region._color=color
  if self._liveColors then Library._TrackColor(region,color,"SetTextColor") end
 end
end
function Context:Hex(color)
 if not color._hex then color._hex=string.format("|cff%02x%02x%02x",math.floor(color[1]*255+.5),math.floor(color[2]*255+.5),math.floor(color[3]*255+.5)) end
 return color._hex
end
function Context:ClearFocus()
 for _,box in ipairs(self.inputs) do box:ClearFocus() end
end
-- Bypass the lazy API lookup for absent subsystems. Only a live owner
-- needs to cancel work or re-arm it on the next show.
local rawget=rawget
function Context:Hide()
 if rawget(self,"tableHeaders") then for header in pairs(self.tableHeaders) do header:StopDrag(false) end end
 self.hiding=true;if rawget(self,"CloseMenu") then self:CloseMenu() end
 if rawget(self,"nativeControls") then self:ReleaseNativeControls() end
 if self.inputs[1] then self:ClearFocus() end
 if rawget(self,"layoutScheduler") then self:_SuspendLayouts() end
 if rawget(self,"_timerClock") then self:_SuspendTimers() end
 if rawget(self,"_wheelDrag") or rawget(self,"_popover") or rawget(self,"_keyRecorder") or rawget(self,"_reorderDrag") or rawget(self,"_noticeClock") then self:_SuspendSettings() end
 if rawget(self,"_glowStore") then self:_SuspendGlows() end
 if rawget(self,"Motion") then self.Motion:StopAll() end
end
function Context:Resume()
 self.hiding=false
 if rawget(self,"layoutScheduler") or rawget(self,"_trackedLayouts") or rawget(self,"_conditionalControllers") or rawget(self,"_layoutWork") then self:_ResumeLayouts() end
 if rawget(self,"_timerClock") then self:_ResumeTimers() end
 if rawget(self,"_noticeClock") then self:_ResumeSettings() end
 if rawget(self,"_glowStore") then self:_ResumeGlows() end
end
function Context:SetWindow(frame)
 self.frame=frame
 local m=rawget(self,"Motion")
 if m then m.lastAlpha=nil;m:CapturePosition()
 else self._windowPoint={frame:GetPoint()} end
end
function Context:ReleaseRow(row)
 if self.options.onRowRelease then self.options.onRowRelease(row) end
 self:CloseMenuFor(row)
end
function Context:LeaveRow(row)
 if self.options.onRowLeave then self.options.onRowLeave(row) end
end
