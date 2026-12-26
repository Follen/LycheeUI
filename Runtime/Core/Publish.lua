local _,private=...
local Library=private.LycheeUILoad
if not Library then return end
local catalogs=private.LycheeCatalogs
private.LycheeCatalogs=nil
for name in pairs(catalogs) do Library[name]=nil end
local meta=getmetatable(Library)
if not meta or type(meta)=="table" and meta.__lycheeCatalogs then
 setmetatable(Library,{__lycheeCatalogs=true,__index=function(self,name)
  local build=catalogs[name]
  if build then
   local result=build()
   rawset(self,name,result)
   catalogs[name]=nil
   return result
  end
 end})
else
 for name,build in pairs(catalogs) do Library[name]=build() end
end
local Context=Library.Context
local create,createMotion,expose=Library.CreateComponents,Library.CreateMotion,Library._ExposeTheme
local function Components(ui)
 if not rawget(ui.C,"Button") then create(ui,ui.C) end
end
local layouts,responsive,native,menus,elements=Library.AttachLayouts,Library.AttachResponsive,Library.AttachNative,Library.AttachMenus,Library.AttachElements
local methods,controls={},{}
local function Register(directory,loader,keys)
 for name in keys:gmatch("%S+") do directory[name]=loader end
end
Register(controls,layouts,"Row Column Box MeasureText MeasureTextWidth RefreshLayouts InvalidateTextMetrics _IsLayoutWrite")
Register(controls,responsive,"Container ReleaseContainer RebindLayout InvalidateContainer _ReadLayoutValues LayoutValue ReleaseBox InvalidateLayout ExplainLayout")
Register(controls,native,"NativeFrame NativeButton NativeInput")
Register(controls,elements,"Classes ApplyElement ClearBoxRules Element ElementValue RegisterBoxRules RekeyElement ReleaseElement ResolveElementReference SetElementState")
Register(methods,Components,"recipes fixedControllers _BindFixedElement RefreshFontRules _BindButton")
Register(methods,layouts,"layouts boxes")
Register(methods,native,"nativeControls nativeButtonArt")
Register(methods,menus,"GetMenuOwnerKey GetMenuElementKey OpenMenu")
Register(methods,elements,"elementDefaults elementOverrides utilities elements elementIndex elementScopes elementActive elementReferences elementLists _ReleaseListHeightConditions _PrepareListHeightConditions _CompleteListHeightGeometry _SyncListHeightConditions ResolveListElementHeight _FindAnchor GetElementField GetElementSchema ApplyElements GetElementValue ResolveElementValue")
local function Empty() end
local function No() return false end
Context.CloseMenu,Context.CloseMenuFor,Context.GetMenu,Context.GetMenuAnchor=Empty,Empty,Empty,Empty
Context.IsMenuOpen,Context.IsMenuHovered=No,No
function Context:_LoadComponent(name)
 local load=controls[name]
 if load then load(self) else Components(self) end
 return rawget(self.C,name)
end
function Context:__index(name)
 local member=Context[name]
 if member~=nil then return member end
 if name=="Motion" then
  local m=createMotion(self)
  self.Motion,self._motionJobs=m,m.jobs
  local p=rawget(self,"_windowPoint")
  if p then
   m.anchorPoint,m.anchorRelative,m.anchorRelativePoint,m.originX,m.originY=p[1],p[2],p[3],p[4],p[5]
   self._windowPoint=nil
  end
  return m
 end
 if name=="Theme" then local t=expose(self._tokens);self.Theme=t;return t end
 local load=methods[name]
 if load then load(self);return rawget(self,name) end
end
Library.version=private.LycheeUILoadVersion
Library.versionString="2.0.0"
private.LycheeWidgetTools=nil
private.LycheeUILoad,private.LycheeUILoadVersion=nil,nil
