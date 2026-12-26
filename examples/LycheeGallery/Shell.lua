local addon,G=...
local L=assert(G.LycheeUI or _G.LycheeUI2)
local ui=L:CreateContext({addon=addon,media=not G.LycheeUI and L.media or nil})
local C=ui.C
local zh=GetLocale()=="zhCN" or GetLocale()=="zhTW"
local function L10n(cn,en) if zh then return cn end;return en end
local function at(item,x,y)
 item:SetPoint("TOPLEFT",x,-y)
 return item
end
local function frame(parent,x,y,w,h)
 local f=CreateFrame("Frame",nil,parent)
 f:SetSize(w,h)
 return at(f,x,y)
end
local function label(parent,text,x,y,width,role,color)
 local s=C.Text(parent,text,role or "body",color or "text",width)
 s:SetWordWrap(false)
 return at(s,x,y)
end
local function card(parent,x,y,w,h,title)
 local f=frame(parent,x,y,w,h)
 C.Panel(f,"surfaceLow","listRadius")
 if title then label(f,title,20,17,w-40,"title") end
 return f
end
local function hint(parent,text,x,y,width)
 return label(parent,text,x,y,width,"caption","muted")
end
local screen=CreateFrame("Frame",nil,UIParent)
screen:SetAllPoints(UIParent)
screen:SetFrameStrata("HIGH")
local backdrop
function G.SetScene(value)
 if value and not backdrop then
  backdrop=screen:CreateTexture(nil,"BACKGROUND")
  backdrop:SetAllPoints(screen)
  backdrop:SetTexture(651994)
  backdrop:SetTexCoord(.23,.87,.36,.93)
  backdrop:SetVertexColor(.78,.78,.78,1)
 end
 G.scenic=value==true
 if backdrop then backdrop:SetShown(G.scenic) end
end
local window=CreateFrame("Frame","LycheeGalleryWindow",screen)
window:SetSize(1160,790)
window:SetPoint("CENTER")
window:SetFrameStrata("DIALOG")
window:SetClampedToScreen(true)
C.Shadow(window,"windowRadius")
C.Panel(window,"surface","windowRadius")
local drag=C.Draggable(window)
local logo=window:CreateTexture(nil,"ARTWORK")
logo:SetTexture("Interface\\AddOns\\"..addon.."\\Media\\Logo.tga")
logo:SetSize(60,60);at(logo,9,6)
label(window,"Lychee UI",67,22,145,"heading")
local title=label(window,"",238,24,600,"heading")
local version=hint(window,L.versionString,1030,30,55)
local close=C.IconButton(window,"dismiss",38,function() screen:Hide() end)
at(close,1098,18)
local pages,index={},{}
local current
local controls=setmetatable({},{__index=function(object,name)
 local method=C[name]
 if not method then error("Unavailable component "..tostring(name),2) end
 local function record(...)
  local value,b,c=method(...)
  if current then current.seen[name]=true end
  return value,b,c
 end
 object[name]=record
 return record
end})
G.C,G.ui,G.locale=controls,ui,L10n
G.at,G.frame,G.label,G.card,G.hint=at,frame,label,card,hint
G.screen,G.window,G.pages,G.drag=screen,window,pages,drag
function G.Register(id,text,icon,build)
 assert(not index[id],id)
 local page={id=id,text=text,icon=icon,build=build,seen={},refs={}}
 pages[#pages+1]=page;index[id]=page
end
local function show(id,light)
 local nextPage=assert(index[id],"Unknown gallery page "..tostring(id))
 if current and current~=nextPage then
  ui:CloseMenu()
  if ui._popover then ui._popover:Close() end
  current.tab:SetActive(false)
  current.body:Hide()
 end
 current=nextPage
 G.current,G.refs=current,current.refs
 if light~=nil then G.SetScene(light) end
 screen:Show()
 ui:SetText(title,current.text)
 current.tab:SetActive(true)
 if not current.body then
  current.body=frame(window,238,82,898,684)
  current.build(current.body,current.refs)
  current.seen.Navigation=true
  current.seen.Draggable=true
  current.seen.Panel=true
  current.seen.Shadow=true
  current.seen.Text=true
  current.seen.IconButton=true
 else current.body:Show() end
 ui:FlushLayouts()
 return current.id
end
function G.Coverage()
 local keys={}
 for name in pairs(current.seen) do keys[#keys+1]=name end
 table.sort(keys)
 return current.id.."|"..table.concat(keys,",")
end
function G.Where(name)
 local item=assert(G.refs[name],name)
 local x,y=item:GetCenter()
 local scale=item:GetEffectiveScale()
 return math.floor(x*scale+.5),math.floor(UIParent:GetHeight()*UIParent:GetEffectiveScale()-y*scale+.5)
end
function G.Start()
 for i,page in ipairs(pages) do
  local id=page.id
  local button=C.Navigation(window,page.text,204,function() show(id) end,page.icon)
  at(button,15,79+(i-1)*49)
  page.tab=button
 end
 show(pages[1].id)
end
screen:HookScript("OnHide",function() ui:Hide() end)
screen:HookScript("OnShow",function() ui:Resume() end)
G.Show=show
_G.LycheeGallery=G
