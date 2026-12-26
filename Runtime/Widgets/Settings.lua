local _,ns=...
local L,H=ns.LycheeUILoad,ns.LycheeWidgetTools
if not L then return end
local F=L.WidgetFactories
local min,max,floor=math.min,math.max,math.floor

local function SetIcon(glyph,item)
 if item and item.sprite then glyph:SetSprite(item.sprite)
 elseif item and item.texture then glyph:SetTexture(item.texture)
 else glyph:Hide();return end
 glyph:Show()
end
local function Summary(f)
 local first=f.first
 if not first and f.count>0 then
  for _,item in ipairs(f.items) do
   if item.selected then first=item;f.first=first;break end
  end
 end
 local text=first and first.label or f.placeholder
 if f.count>1 then text=text.."  +"..(f.count-1) end
 f._ui:SetText(f.label,text)
 if f.preview then
  SetIcon(f.preview,first)
  f.value=first and first.value
 end
end
local function PaintChoice(row,key)
 local f=row._lycheeList.picker
 local ui=f._ui
 local item=f.byKey[key]
 row:SetEnabled(not item.disabled)
 row:SetAlpha(item.disabled and ui._tokens.disabledAlpha or 1)
 row.check:SetShown(item.selected)
 row._checked=item.selected
 ui:SetText(row.title,item.label)
 ui:Color(row.title,item.selected and ui._tokens.selectedText or ui._tokens.text)
 if row.preview then SetIcon(row.preview,item) end
end
local function Selected(f,key)
 local item=f.byKey[key]
 return item~=nil and item.selected
end
local function Values(f)
 local result={}
 for _,item in ipairs(f.items) do if item.selected then result[#result+1]=item.value end end
 return result
end
local function SelectValue(f,key,checked)
 if f.released then return false end
 local item=f.byKey[key]
 if f.single then
  if f.value==key or key~=nil and not item then return false end
  if f.first then f.first.selected=false end
  f.first=item;f.count=item and 1 or 0
  if item then item.selected=true end
 else
  checked=checked==true
  if not item or item.selected==checked then return false end
  item.selected=checked
  f.count=f.count+(checked and 1 or -1)
  if not checked and f.first==item then f.first=nil end
 end
 Summary(f)
 if f.expanded then f.list:Refresh() end
 return true
end
local function Pick(f,key)
 local item=f.byKey[key]
 if not f.expanded or not item or item.disabled or f._ui:IsHiding() then return end
 local changed=f:SetValue(key,not item.selected)
 if f.single then f:Close() end
 if changed and f.change then f.change(key,item.selected,f) end
end
local function Filter(f,query)
 local matches=f.matches
 query=query:lower()
 local previous=f._query
 local narrow=previous and previous~="" and query:sub(1,#previous)==previous
 local first,n=nil,0
 for i=1,narrow and #matches or #f.items do
  local item=narrow and f.byKey[matches[i]] or f.items[i]
  if query~="" and not item.search then
   item.search=(item.label.." "..(item.keywords or "")):lower()
   item.keywords=nil
  end
  if query=="" or item.search:find(query,1,true) then
   n=n+1;matches[n]=item.value
   item.position=n
   if not first and not item.disabled then first=n end
  end
 end
 for i=n+1,#matches do matches[i]=nil end
 f.cursor,f._query=first,query
 local list,pop=f.list,f.popover
 local t=f._ui._tokens
 local height=max(1,min(#matches,f.rowLimit))*t.menuRowHeight
 list:_SetViewport(height,#matches>f.rowLimit and f._ui.C.listRightInset or 0)
 list.selectedKey=matches[first]
 list:SetItems(matches,PaintChoice,nil,max(0,(first or 1)*t.menuRowHeight-height))
 f.empty:SetShown(#matches==0)
 pop:SetHeight(height+t.menuPadding*2+t.fieldHeight+t.controlGap)
 pop:Reposition()
end
local function SetChoices(f,items)
 if f.released then return end
 local ordered,map,count={},{},0
 for i,d in ipairs(items or H.empty) do
  local key=d.value
  if not key or map[key] then error("choices require unique non-false values",2) end
  if d.sprite and not f._ui._spriteIds[d.sprite] then error("unknown sprite: "..tostring(d.sprite),2) end
  if f.single and not (d.sprite or d.texture) then error("icon requires sprite or texture",2) end
  local label=tostring(d.label or key)
  local item={value=key,label=label,keywords=d.keywords,
   selected=d.selected==true,disabled=d.disabled,sprite=d.sprite,texture=d.texture}
  ordered[i],map[key]=item,item
  if item.selected then count=count+1 end
 end
 if f.single and count>1 then error("expected at most one selected icon",2) end
 f._query=nil
 f.items,f.byKey,f.count,f.first=ordered,map,count,nil
 Summary(f)
 if f.expanded then Filter(f,f.search.box:GetText()) end
end
local function Navigate(f,key)
 if not f.expanded or not f.cursor then return end
 local step=key=="UP" and -1 or key=="DOWN" and 1
 if not step then return end
 local i=f.cursor+step
 while f.matches[i] and f.byKey[f.matches[i]].disabled do i=i+step end
 if not f.matches[i] then return end
 f.cursor=i
 local list=f.list
 local top=(i-1)*list.rowHeight
 local offset=max(top+list.rowHeight-list.viewportHeight,min(top,list.pixelOffset))
 list.selectedKey=f.matches[i];list:SetPixelOffset(offset)
end
local function ResizePicker(f,w)
 local t=f._ui._tokens
 local inset=f.preview and t.menuIconSize+t.controlGap or 0
 f.label:SetWidth(max(1,w-t.choiceReserve-inset))
 if not f.popover then return end
 w=max(w,t.menuMinWidth)
 f.popover:SetWidth(w)
 w=w-2*t.menuPadding
 f.search:SetWidth(w);f.list:SetWidth(w);f.empty:SetWidth(w)
 if f.expanded then f.popover:Reposition() end
end
local function Closed(pop)
 local f=pop.anchor
 f:SetExpanded(false)
 f.search.box:ClearFocus()
 f.search:SetValue("")
 f.list:Clear()
end
local function SearchChoices(text,search)
 local f=search._picker
 if f and f.expanded then Filter(f,text) end
end
local function CloseSearch(box)
 local f=box:GetParent()._picker
 if f then f:Close() end
end
local function SubmitSearch(box)
 local f=box:GetParent()._picker
 if f and f.cursor then Pick(f,f.matches[f.cursor]) end
end
local function SearchKey(box,key)
 local f=box:GetParent()._picker
 if f then Navigate(f,key) end
end
local function BuildPicker(f)
 local ui=f._ui
 local t,C=ui._tokens,ui.C
 local width=max(f:GetWidth(),t.menuMinWidth)
 local p=C.Popover(f,{width=width,onClose=Closed})
 f.popover=p
 width=width-2*t.menuPadding
 local search=C.SearchBox(p.content,width,f.searchHint,SearchChoices)
 search._picker=f
 search:SetPoint("TOPLEFT");f.search=search
 search.box:HookScript("OnEscapePressed",CloseSearch)
 search.box:HookScript("OnEnterPressed",SubmitSearch)
 search.box:HookScript("OnKeyDown",SearchKey)
 local inset=t.menuSelectInset
 if f.single then inset=inset+t.menuIconSize+t.controlGap end
 local function Init(row)
  row:RegisterForClicks("LeftButtonUp")
  row.check=C.CheckMark(row,"brand");row.check:SetPoint("LEFT",t.menuCheckInset,0)
  if f.single then
   row.preview=C.Glyph(row,"find",t.menuIconSize);row.preview:SetPoint("LEFT",t.menuSelectInset,0)
  end
 end
 local list=C.VirtualList(p.content,width,f.rowLimit*t.menuRowHeight,t.menuRowHeight,
  function(key,button)
   if button=="LeftButton" then
    f.cursor=f.byKey[key].position
    Pick(f,key)
   end
  end,nil,{initializeRow=Init,recipe="menuRow"})
 list.picker=f;f.list=list
 list:SetPoint("TOPLEFT",search,"BOTTOMLEFT",0,-t.controlGap)
 list:SetStyle({singleLine=true,titleX=inset,titleSize="menuFontSize",titleLineHeight="menuLineHeight",
  selectionMark=false,alternateRows=false,radius="selectionRadius"})
 for _,row in ipairs(list.rows) do row.title:SetPoint("RIGHT",-t.menuTextInset,0) end
 f.empty=C.Text(p.content,f.noResults,"label","muted",width)
 f.empty:SetPoint("CENTER",list,"CENTER");f.empty:SetJustifyH("CENTER");f.empty:SetWordWrap(false)
end
local function OpenPicker(f)
 if f.released or f.expanded or not f:IsVisible() or not f:IsEnabled() or f._ui:IsHiding() then return false end
 if not f.popover then BuildPicker(f) end
 Filter(f,"")
 if not f.popover:Open() then return false end
 f:SetExpanded(true)
 f.search.box:SetFocus()
 return true
end
local function ClosePicker(f)
 if f.popover then return f.popover:Close() end
 return false
end
local function TogglePicker(f)
 if f.expanded then f:Close() else f:Open() end
end
local function ReleasePicker(f)
 if f.released then return end
 f.released=true;f.change=nil
 if f.popover then
  f.popover:Release()
  f.search._picker,f.list.picker=nil,nil
  f.search:Release();f.list:Release()
  f._ui:_ReleaseColors(f.popover.content)
 end
 wipe(f.byKey);wipe(f.items);wipe(f.matches)
 f.first,f.value,f.count=nil,nil,0
 f:Hide();f._ui:_ReleaseColors(f)
end
local function Picker(ui,parent,items,o,single)
 local t=ui._tokens
 local f=ui.C.ChoiceTrigger(parent,H.Measure(ui,o.width or "viewportWidth"),TogglePicker)
 f._ui,f.single,f.rowLimit,f.matches=ui,single,H.Slots(o.rows or 6),{}
 f.placeholder,f.searchHint,f.noResults=o.placeholder or "Select",o.search or "Search",o.empty or "No results"
 f.change,f.SetItems,f.SetValue,f.IsSelected,f.GetValues=o.onChange,SetChoices,SelectValue,Selected,Values
 f.Open,f.Close,f.Release=OpenPicker,ClosePicker,ReleasePicker
 if single then
  f.preview=ui.C.Glyph(f,"find",t.menuIconSize);f.preview:SetPoint("LEFT",t.choiceInset,0)
  f.label:ClearAllPoints();f.label:SetPoint("LEFT",f.preview,"RIGHT",t.controlGap,0)
 end
 f:HookScript("OnSizeChanged",ResizePicker);ResizePicker(f,f:GetWidth())
 f:SetItems(items)
 if single and o.value~=nil then f:SetValue(o.value) end
 return f
end
function F.MultiSelect(ui,parent,items,options) return Picker(ui,parent,items,options or H.empty,false) end
function F.IconPicker(ui,parent,items,options) return Picker(ui,parent,items,options or H.empty,true) end

local modifier={
 LCTRL="CTRL",RCTRL="CTRL",CTRL="CTRL",
 LALT="ALT",RALT="ALT",ALT="ALT",
 LSHIFT="SHIFT",RSHIFT="SHIFT",SHIFT="SHIFT",
}
local function Recording(f) return f._ui._keyRecorder==f end
local function ShowChord(f)
 local listening=f:IsRecording()
 f.record:SetActive(listening)
 f._ui:SetText(f.record.label,listening and f.prompt or f.value or f.placeholder)
 f.clear:SetAvailable(f.value~=nil)
end
local function CancelRecording(f)
 if not f:IsRecording() then return false end
 f._ui._keyRecorder=nil
 f:SetScript("OnKeyDown",nil);f:SetScript("OnKeyUp",nil);f:EnableKeyboard(false)
 wipe(f.held)
 ShowChord(f)
 return true
end
local function SetChord(f,value)
 if f.released then return false end
 if value=="" then value=nil end
 if value~=nil and type(value)~="string" then error("expected a key chord or nil",2) end
 local changed=f.value~=value
 f.value=value
 if not f:Cancel() then ShowChord(f) end
 return changed
end
local function CommitChord(f,value)
 if f:SetValue(value) and f.change then f.change(value,f) end
end
local function Held(f,probe,left,right,name)
 if type(probe)=="function" then return probe() end
 return f.held[left] or f.held[right] or f.held[name]
end
local function KeyDown(f,key)
 if not f:IsRecording() then return end
 if f._ui:IsHiding() or not f:IsVisible() or key=="ESCAPE" then f:Cancel();return end
 if modifier[key] then f.held[key]=true;return end
 if key=="BACKSPACE" or key=="DELETE" then CommitChord(f,nil);return end
 if key=="UNKNOWN" or key=="" then return end
 local api=f._ui.Client.api
 local ctrl=Held(f,api.IsControlKeyDown,"LCTRL","RCTRL","CTRL")
 local alt=Held(f,api.IsAltKeyDown,"LALT","RALT","ALT")
 local shift=Held(f,api.IsShiftKeyDown,"LSHIFT","RSHIFT","SHIFT")
 CommitChord(f,(ctrl and "CTRL-" or "")..(alt and "ALT-" or "")..(shift and "SHIFT-" or "")..key)
end
local function KeyUp(f,key) f.held[key]=nil end
local function StartRecording(f)
 local ui=f._ui
 if f.released or not f:IsVisible() or not f.record:IsEnabled() or ui:IsHiding() or f:IsRecording() then return false end
 if ui._keyRecorder then ui._keyRecorder:Cancel() end
 ui:ClearFocus()
 ui._keyRecorder=f
 f:SetScript("OnKeyDown",KeyDown);f:SetScript("OnKeyUp",KeyUp);f:EnableKeyboard(true)
 ShowChord(f)
 return true
end
local function ToggleRecording(b)
 local f=b:GetParent()
 if not f:Cancel() then f:Start() end
end
local function ClearChord(b) CommitChord(b:GetParent(),nil) end
local function DisableRecorder(b) b:GetParent():Cancel() end
local function ChordWidth(f,w)
 local t=f._ui._tokens
 local width=max(1,w-t.controlGap-f.clear:GetWidth())
 f.record:SetWidth(width);f.record.label:SetWidth(max(1,width-t.controlInset*2))
end
local function ReleaseRecorder(f)
 f:Cancel();f.change=nil;f.released=true;f:Hide();f._ui:_ReleaseColors(f)
end
local function GetValue(f) return f.value end
function F.KeyRecorder(ui,parent,options)
 local o,t=options or H.empty,ui._tokens
 local f=H.Frame(ui,parent,o.width or "menuMinWidth","buttonHeight")
 f._ui,f.change,f.held=ui,o.onChange,{}
 f.prompt,f.placeholder=o.prompt or "Press a key…",o.placeholder or "Unassigned"
 f.record=ui.C.Button(f,"",1,ToggleRecording,{variant="tonal",selectionMark=false})
 f.record:SetPoint("LEFT");f.record.label:SetWordWrap(false);f.record.label:SetJustifyH("CENTER")
 f.record:HookScript("OnDisable",DisableRecorder)
 f.clear=ui.C.IconButton(f,"dismiss",t.buttonHeight,ClearChord);f.clear:SetPoint("RIGHT")
 f.SetValue,f.GetValue,f.Start,f.Cancel,f.IsRecording,f.Release=SetChord,GetValue,StartRecording,CancelRecording,Recording,ReleaseRecorder
 f:SetScript("OnHide",CancelRecording)
 f:SetScript("OnSizeChanged",ChordWidth);ChordWidth(f,f:GetWidth())
 f:SetValue(o.value)
 return f
end

local function Color(ui,value,alpha)
 local c=H.Color(ui,value)
 return H.Ratio(c[1]),H.Ratio(c[2]),H.Ratio(c[3]),alpha and H.Ratio(c[4] or 1) or 1
end
local function EqualRGBA(c,r,g,b,a) return c and c[1]==r and c[2]==g and c[3]==b and c[4]==a end
local function Assign(c,r,g,b,a)
 c[1],c[2],c[3],c[4]=r,g,b,a
 return c
end
local function Copy(c) return {c[1],c[2],c[3],c[4]} end
local function Same(a,b)
 return a and a[1]==b[1] and a[2]==b[2] and a[3]==b[3] and a[4]==b[4]
end
local function Byte(n) return floor(n*255+.5) end
local function SyncRamp(slider,unit,r,g,b)
 local value=Byte(unit)
 if value~=slider._value then
  slider._value=value
  if slider:GetValue()~=value then slider:SetValue(value) end
  slider:GetParent()._ui:SetText(slider.amount,floor(unit*100+.5).."%")
 end
 if slider._r~=r or slider._g~=g or slider._b~=b then
  slider._r,slider._g,slider._b=r,g,b
  slider.strip.fill:SetVertexColor(r,g,b)
 end
end
local function PaintColor(f,fromWheel)
 local c=f.color
 f.swatch:SetColorTexture(c[1],c[2],c[3],c[4])
 local r,g,b,a=Byte(c[1]),Byte(c[2]),Byte(c[3]),Byte(c[4])
 local packed=((r*256+g)*256+b)*256+a
 if f.packed~=packed then
  f.packed=packed
  f.hex=string.format(f.includeAlpha and "#%02X%02X%02X%02X" or "#%02X%02X%02X",r,g,b,a)
 end
 if f.field.box:GetText()~=f.hex then f.field.box:SetText(f.hex) end
 if f.mode=="wheel" then
  local wheel=f.wheel
  if not fromWheel then wheel:SetValue(c) end
  f._painting=true
  SyncRamp(f.brightness,wheel.brightness,H.HSVtoRGB(wheel.hue,wheel.saturation,1))
  if f.opacity then SyncRamp(f.opacity,c[4],c[1],c[2],c[3]) end
  f._painting=nil
 else
  for i,s in ipairs(f.channels) do
   local value=Byte(c[i])
   if s:GetValue()~=value then s:SetValue(value) end
   f._ui:SetText(s.amount,value)
  end
 end
end
local function SetColor(f,value)
 if f.released then return false end
 local r,g,b,a=Color(f._ui,value,f.includeAlpha)
 if EqualRGBA(f.color,r,g,b,a) then
  if f.field.box:GetText()~=f.hex then f.field.box:SetText(f.hex) end
  return false
 end
 f.color=Assign(f.color or {},r,g,b,a);PaintColor(f)
 return true
end
local function GetColor(f) return Copy(f.color) end
local function NotifyColor(f)
 if f.input then
  local c=f.color
  f.input(c[1],c[2],c[3],c[4],f)
 end
 if f.change then f.change(f:GetValue(),f) end
end
local function Channel(f,i,n)
 if f.released or f.mode~="channels" or f._ui:IsHiding() then return end
 local v=floor(n+.5)/255
 if v==f.color[i] then return end
 f.color[i]=v
 f.field.box:ClearFocus()
 PaintColor(f);NotifyColor(f)
end
local function ParseHex(f,text)
 local hex=text:match("^#?(%x+)$")
 if not hex or (#hex~=6 and not (f.includeAlpha and #hex==8)) then return end
 return {tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,
  tonumber(hex:sub(5,6),16)/255,#hex==8 and tonumber(hex:sub(7,8),16)/255 or f.color[4]}
end
local function HexChange(box)
 local f=box:GetParent():GetParent()
 if f.released then return end
 local valid=box:GetText()==f.hex or ParseHex(f,box:GetText())
 f._ui:Color(box,valid and f._ui._tokens.text or f._ui._tokens.danger)
end
local function RevertHex(box)
 local f=box:GetParent():GetParent()
 if f.released then return end
 if box:GetText()~=f.hex then box:SetText(f.hex) end
end
local function CommitHex(box)
 local f=box:GetParent():GetParent()
 if f.released or f._ui:IsHiding() then return end
 local text=box:GetText()
 if text==f.hex then box:ClearFocus();return end
 local c=ParseHex(f,text)
 if not c then return end
 local changed=f:SetValue(c)
 box:ClearFocus()
 if changed then NotifyColor(f) end
end
local channels={"R","G","B","A"}
local function BuildChannels(f)
 local t,C=f._ui._tokens,f._ui.C
 local group=H.Frame(f._ui,f,f:GetWidth(),f.baseHeight)
 group:SetPoint("TOPLEFT")
 f.channelGroup=group
 for i=1,f.includeAlpha and 4 or 3 do
  local s=C.Slider(group,f:GetWidth(),0,255,1,function(v) Channel(f,i,v) end)
  s:SetPoint("TOPLEFT",t.swatchSize,-t.fieldHeight-t.controlGap-(i-1)*t.sliderHeight)
  s.name=C.Text(group,channels[i],"label","muted")
  s.name:SetPoint("LEFT",s,"LEFT",-t.swatchSize,0)
  s.amount=C.Text(group,"","label","text",t.buttonHeight);s.amount:SetJustifyH("RIGHT")
  s.amount:SetPoint("LEFT",s,"RIGHT")
  f.channels[i]=s
 end
end
local function Input(r,g,b,a,wheel)
 local f=wheel:GetParent()
 if f.field.box:HasFocus() then f.field.box:ClearFocus() end
 local c=f.color
 c[1],c[2],c[3],c[4]=r,g,b,a
 PaintColor(f,true);NotifyColor(f)
end
local function Adjust(slider,n)
 local f=slider:GetParent()
 if f.released or f._painting or f.mode~="wheel" or f._ui:IsHiding() then return end
 local w=f.wheel
 local value=floor(n+.5)/255
 if w:SetHSV(w.hue,w.saturation,slider==f.brightness and value or w.brightness,slider==f.opacity and value or w.opacity) then
  Input(w.red,w.green,w.blue,w.opacity,w)
 end
end
local function BuildWheel(f)
 local ui=f._ui
 f.wheel=ui.C.ColorWheel(f,{onInput=Input})
 f.brightness=H.ColorRamp(ui,f,f.brightnessLabel,false,Adjust)
 if f.includeAlpha then f.opacity=H.ColorRamp(ui,f,f.opacityLabel,true,Adjust) end
end
local function PickerWidth(f,w)
 if f.released or f.sizing then return end
 f.sizing=true
 local t=f._ui._tokens
 local height,left,top=f.baseHeight,0,0
 if f.mode=="wheel" then
  local gap=t.controlGap*3
  local size=min(t.wheelSize,height-t.wheelCursor,w-4*t.fieldHeight-gap)
  if size<t.wheelSize*.6 then
   size=max(1,min(t.wheelSize,w-t.wheelCursor))
   top=size+gap
   f.wheel:SetPoint("TOPLEFT",(w-size)/2,-t.controlGap)
   height=height+top
  else
   f.wheel:SetPoint("TOPLEFT",t.controlGap,-(height-size)/2)
   left=size+gap
  end
  f.wheel:SetSize(size,size)
  local row=f.includeAlpha and (f.baseHeight-t.fieldHeight)/2 or f.baseHeight-t.fieldHeight
  local y=top+t.fieldHeight+row*.70
  f.brightness:SetWidth(max(1,w-left));f.brightness:SetPoint("LEFT",f,"TOPLEFT",left,-y)
  if f.opacity then f.opacity:SetWidth(max(1,w-left));f.opacity:SetPoint("LEFT",f,"TOPLEFT",left,-y-row) end
 else
  f.channelGroup:SetWidth(w)
  for _,s in ipairs(f.channels) do s:SetWidth(max(1,w-t.swatchSize-t.buttonHeight)) end
 end
 f.sample:SetPoint("TOPLEFT",left,-top)
 f.field:SetPoint("TOPRIGHT",0,-top)
 f.field:SetWidth(max(1,w-left-t.fieldHeight-t.controlGap))
 if f:GetHeight()~=height then f:SetHeight(height) end
 f.sizing=nil
end
local function SetMode(f,mode)
 if f.released or f.mode==mode then return false end
 if mode~="wheel" and mode~="channels" then error("expected wheel or channels",2) end
 if mode=="wheel" and not f.wheel then BuildWheel(f) end
 if mode=="channels" and not f.channelGroup then BuildChannels(f) end
 f.mode=mode
 if f.channelGroup then f.channelGroup:SetShown(mode=="channels") end
 if f.wheel then
  f.wheel:SetShown(mode=="wheel");f.brightness:SetShown(mode=="wheel")
  if f.opacity then f.opacity:SetShown(mode=="wheel") end
 end
 PickerWidth(f,f:GetWidth())
 if f.color then PaintColor(f) end
 return true
end
local function ReleaseColor(f)
 if f.released then return end
 f.change,f.input=nil,nil;f.released=true
 if f.wheel then f.wheel:Release() end
 for _,s in ipairs(f.channels) do s:Release() end
 f.field:Release();f:Hide();f._ui:_ReleaseColors(f)
end
function F.ColorPicker(ui,parent,options)
 local o,t,C=options or H.empty,ui._tokens,ui.C
 local n=o.alpha==false and 3 or 4
 local f=H.Frame(ui,parent,o.width or "viewportWidth",t.fieldHeight+t.controlGap+n*t.sliderHeight)
 f._ui,f.channels,f.change,f.input,f.includeAlpha=ui,{},o.onChange,o.onInput,n==4
 local sample=H.Frame(ui,f,t.fieldHeight,t.fieldHeight)
 f.sample,f.baseHeight=sample,f:GetHeight()
 f.brightnessLabel,f.opacityLabel=o.brightnessLabel or "Brightness",o.opacityLabel or "Opacity"
 local half=t.fieldHeight/2
 f.swatch=sample:CreateTexture(nil,"ARTWORK");f.swatch:SetAllPoints()
 local mask
 if o.round~=false and ui.Client:Has("mask",f.swatch) then
  mask=sample:CreateMaskTexture(nil,"ARTWORK")
  mask:SetTexture(t.media.."icon-mask.tga","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
  mask:SetAllPoints(sample);f.swatch:AddMaskTexture(mask)
 end
 for i=0,3 do
  local tile=H.Solid(sample,"BACKGROUND",(i==0 or i==3) and t.outline or t.surfaceHigh)
  ui.Client:Unsnap(tile)
  if mask then tile:AddMaskTexture(mask) end
  tile:SetSize(half,half);tile:SetPoint("TOPLEFT",i%2*half,-floor(i/2)*half)
 end
 if ui._materials or o.materials then ui:BindMaterials(f,"ColorPicker",{mask=mask},o.materials) end
 f.field=C.Edit(f,max(1,f:GetWidth()-t.fieldHeight-t.controlGap),t.fieldHeight)
 f.field:SetPoint("TOPRIGHT");f.field.box:SetMaxLetters(n*2+1)
 f.field.box:HookScript("OnTextChanged",HexChange)
 f.field.box:HookScript("OnEditFocusLost",RevertHex)
 f.field.box:HookScript("OnEnterPressed",CommitHex)
 f.SetValue,f.GetValue,f.SetMode,f.Release=SetColor,GetColor,SetMode,ReleaseColor
 f:SetScript("OnSizeChanged",PickerWidth)
 f:SetMode(o.mode or (ui.Client:Has("cursor") and "wheel" or "channels"))
 f:SetValue(o.value or "primary")
 return f
end

local function Mix(a,b,x)
 local y=1-x
 return a[1]*y+b[1]*x,a[2]*y+b[2]*x,a[3]*y+b[3]*x,a[4]*y+b[4]*x
end
local function Sample(f,x) return Mix(f.colors[1],f.colors[2],H.Ratio(x)) end
local function Endpoint(create,c,value)
 if c and c.SetRGBA then
  c:SetRGBA(value[1],value[2],value[3],value[4])
  return c
 end
 return create(value[1],value[2],value[3],value[4])
end
local function DrawGradient(f,changed)
 local a,b,axis=f.colors[1],f.colors[2],f.axis
 local preview=f.preview
 local create=f._ui.Client.api.CreateColor
 if preview.SetGradient and type(create)=="function" then
  if changed~=2 then f.firstColor=Endpoint(create,f.firstColor,a) end
  if changed~=1 then f.lastColor=Endpoint(create,f.lastColor,b) end
  preview:SetGradient(axis,f.firstColor,f.lastColor)
 elseif preview.SetGradientAlpha then
  preview:SetGradientAlpha(axis,a[1],a[2],a[3],a[4],b[1],b[2],b[3],b[4])
 else
  preview:Hide()
  local horizontal=axis=="HORIZONTAL"
  local w,h=f:GetWidth(),f._ui._tokens.swatchSize
  local n=24
  for i=1,n do
   local strip=f.strips[i]
   if not strip then
    strip=f._ui.Client:Unsnap(f:CreateTexture(nil,"ARTWORK"));f.strips[i]=strip
    if f.railMask then strip:AddMaskTexture(f.railMask) end
   end
   if f.lastAxis~=axis or f.lastWidth~=w then
    strip:SetSize(horizontal and w/n or w,horizontal and h or h/n)
    strip:SetPoint("TOPLEFT",horizontal and (i-1)*w/n or 0,horizontal and 0 or -(n-i)*h/n)
   end
   strip:SetColorTexture(Mix(a,b,(i-1)/(n-1)))
  end
  f.lastAxis,f.lastWidth=axis,w
 end
end
local function GetGradient(f) return Copy(f.colors[1]),Copy(f.colors[2]),f.axis end
local function NotifyGradient(f)
 local a,b=f.colors[1],f.colors[2]
 if f.input then f.input(a[1],a[2],a[3],a[4],b[1],b[2],b[3],b[4],f.axis,f) end
 if f.change then f.change(Copy(a),Copy(b),f.axis,f) end
end
local function PaintGradient(f,notify)
 DrawGradient(f)
 f.direction.icon:SetSprite(f.axis=="HORIZONTAL" and "go-right" or "go-up")
 f.editor:SetValue(f.colors[f.ends.value])
 if notify then NotifyGradient(f) end
end
local function SetGradient(f,left,right,axis)
 if f.released then return false end
 axis=axis or f.axis
 if axis~="HORIZONTAL" and axis~="VERTICAL" then error("invalid gradient axis",2) end
 local r,g,b,a=Color(f._ui,left,f.editor.includeAlpha)
 local r2,g2,b2,a2=Color(f._ui,right,f.editor.includeAlpha)
 local colors=f.colors
 if f.axis==axis and EqualRGBA(colors[1],r,g,b,a) and EqualRGBA(colors[2],r2,g2,b2,a2) then return false end
 colors[1]=Assign(colors[1] or {},r,g,b,a)
 colors[2]=Assign(colors[2] or {},r2,g2,b2,a2)
 f.axis=axis
 PaintGradient(f,false)
 return true
end
local function SelectEnd(f,index)
 if f.released or index~=1 and index~=2 then return false end
 f.ends:SetValue(index);f.editor:SetValue(f.colors[index])
 return true
end
local function EditEnd(r,g,b,a,editor)
 local f=editor:GetParent()
 local index=f.ends.value
 Assign(f.colors[index],r,g,b,a)
 DrawGradient(f,index)
 NotifyGradient(f)
end
local function SwapEnds(b)
 local f=b:GetParent()
 if f.released or Same(f.colors[1],f.colors[2]) then return end
 f.colors[1],f.colors[2]=f.colors[2],f.colors[1]
 PaintGradient(f,true)
end
local function RotateGradient(b)
 local f=b:GetParent()
 if f.released then return end
 f.axis=f.axis=="HORIZONTAL" and "VERTICAL" or "HORIZONTAL"
 PaintGradient(f,true)
end
local function EditorSize(editor)
 local f=editor:GetParent()
 local h=f.top+editor:GetHeight()
 if h~=f:GetHeight() then f:SetHeight(h) end
end
local function GradientWidth(f,w)
 if f.lastLayoutWidth==w then return end
 f.lastLayoutWidth=w
 local t=f._ui._tokens
 f.editor:SetWidth(w);f.preview:SetWidth(w)
 H.FitRail(f,w,t.swatchSize)
 f.ends:SetWidth(max(2*t.segmentPadding+t.segmentGap+2,w-f.swap:GetWidth()-t.segmentHeight-2*t.controlGap))
 if f.strips[1] then DrawGradient(f) end
end
local function ReleaseGradient(f)
 if f.released then return end
 f.change,f.input,f.firstColor,f.lastColor=nil,nil,nil,nil;f.released=true
 f.ends:Release()
 f.editor:Release();f:Hide();f._ui:_ReleaseColors(f)
end
function F.GradientPicker(ui,parent,options)
 local o,t,C=options or H.empty,ui._tokens,ui.C
 local top=t.swatchSize+t.segmentHeight+t.controlGap*2
 local f=H.Frame(ui,parent,o.width or "viewportWidth",top)
 f._ui,f.change,f.input,f.colors,f.axis,f.strips=ui,o.onChange,o.onInput,{},"HORIZONTAL",{}
 f.preview=f:CreateTexture(nil,"ARTWORK");f.preview:SetColorTexture(1,1,1,1)
 f.preview:SetSize(f:GetWidth(),t.swatchSize);f.preview:SetPoint("TOPLEFT")
 if o.round~=false and ui.Client:Has("mask",f.preview) then
  local mask=f:CreateMaskTexture(nil,"ARTWORK")
  if mask.SetTexCoord then
   mask:SetTexture(t.media.."rails.tga","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
   mask:SetAllPoints(f.preview);f.preview:AddMaskTexture(mask);f.railMask=mask
  end
 end
 if ui._materials or o.materials then ui:BindMaterials(f,"GradientPicker",{rail=f.railMask},o.materials) end
 f.direction=C.IconButton(f,"go-right",t.segmentHeight,RotateGradient)
 f.direction:SetPoint("TOPRIGHT",0,-t.swatchSize-t.controlGap)
 f.swap=C.Button(f,o.swap or "Swap",t.chipMinWidth,SwapEnds,{variant="compact",height=t.segmentHeight})
 f.swap:SetPoint("RIGHT",f.direction,"LEFT",-t.controlGap,0)
 f.ends=C.Segmented(f,f:GetWidth(),{{1,o.first or "Start"},{2,o.last or "End"}},
  function(index) f.editor:SetValue(f.colors[index]) end,{selectionMotion=false,wordWrap=false})
 f.ends:SetPoint("TOPLEFT",0,-t.swatchSize-t.controlGap);f.ends:SetValue(1)
 f.top=top
 f.editor=C.ColorPicker(f,{width=f:GetWidth(),alpha=o.alpha,onInput=EditEnd,round=o.round,mode=o.mode,
  brightnessLabel=o.brightnessLabel,opacityLabel=o.opacityLabel})
 f.editor:HookScript("OnSizeChanged",EditorSize)
 f.editor:SetPoint("TOPLEFT",0,-top)
 f:SetHeight(top+f.editor:GetHeight())
 f.SetValue,f.GetValue,f.SelectEnd,f.Sample,f.Release=SetGradient,GetGradient,SelectEnd,Sample,ReleaseGradient
 f:SetValue(o.from or "primary",o.to or "blue",o.axis)
 GradientWidth(f,f:GetWidth());f:SetScript("OnSizeChanged",GradientWidth)
 return f
end

local function PaintOrder(row,entry)
 local f=row._lycheeList.order
 local ui=f._ui
 local t=ui._tokens
 local group=entry.group
 row.grip:SetShown(group~=nil);row.up:SetShown(group~=nil);row.down:SetShown(group~=nil)
 row:SetEnabled(group~=nil)
 row.up.targetKey,row.down.targetKey=entry,entry
 if group then
  row.up:SetAvailable(entry.index>1 or group.index>1)
  row.down:SetAvailable(entry.index<#group.items or group.index<#f.groups)
 end
 row:SetAlpha(f.dragged==entry and t.disabledAlpha or 1)
 row.title:SetPoint("LEFT",group and t.menuIconTextInset or t.menuTextInset,0)
 row.title:SetPoint("RIGHT",group and -2*t.compactHeight-t.controlGap or -t.menuTextInset,0)
 ui:SetText(row.title,entry.label)
 ui:Color(row.title,group and t.text or t.muted)
end
local function Flatten(f)
 local flat=f.flat
 wipe(flat)
 for _,group in ipairs(f.groups) do
  flat[#flat+1]=group
  for i,item in ipairs(group.items) do
   item.group,item.index=group,i
   flat[#flat+1]=item
   item.position=#flat
  end
 end
 f.list:SetItems(flat,PaintOrder)
end
local function CancelDrag(f)
 if not f.dragged then return false end
 f._ui._reorderDrag=nil
 f._ui.Motion:Stop(f.poll)
 f.dragged,f.dest,f.index,f.line=nil,nil,nil,nil
 f.marker:Hide()
 f.list:Refresh()
 return true
end
local function SetGroups(f,groups)
 if f.released then return end
 local ordered,byGroup,byKey={},{},{}
 for i,d in ipairs(groups or H.empty) do
  if not d.value or byGroup[d.value] then error("groups require unique non-false values",2) end
  local group={value=d.value,label=d.label or tostring(d.value),index=i,items={}}
  ordered[i],byGroup[d.value]=group,group
  for k,v in ipairs(d.items or H.empty) do
   if not v.value or byKey[v.value] then error("items require globally unique non-false values",2) end
   local item={value=v.value,label=v.label or tostring(v.value)}
   group.items[k],byKey[v.value]=item,item
  end
 end
 f:CancelDrag()
 f.groups,f.byGroup,f.byKey=ordered,byGroup,byKey
 f.list.selectedKey=nil
 Flatten(f)
 f.list:SetPixelOffset(0)
end
local function GetGroups(f)
 local result={}
 for i,group in ipairs(f.groups) do
  local items={}
  for j,item in ipairs(group.items) do items[j]={value=item.value,label=item.label} end
  result[i]={value=group.value,label=group.label,items=items}
 end
 return result
end
local function GetPosition(f,key)
 local item=f.byKey[key]
 if item then return item.group.value,item.index end
end
local function Move(f,key,groupKey,index)
 local item,group=f.byKey[key],f.byGroup[groupKey]
 if not item or not group or not H.Finite(index) or index<1 or index%1~=0 then return false end
 if index>#group.items+(group==item.group and 0 or 1) or group==item.group and item.index==index then return false end
 f:CancelDrag()
 table.remove(item.group.items,item.index)
 table.insert(group.items,index,item)
 Flatten(f)
 return true
end
local function UserMove(f,item,group,index)
 local old,at=item.group,item.index
 if not f:Move(item.value,group.value,index) then return end
 local list=f.list
 local top=(item.position-1)*list.rowHeight
 list:SetPixelOffset(max(top+list.rowHeight-list.viewportHeight,min(top,list.pixelOffset)))
 if f.move then f.move(item.value,group.value,index,old.value,at,f) end
end
local function StepOrder(button)
 local row=button:GetParent()
 local f,item=row._lycheeList.order,row.key
 if not item or not item.group or f.dragged or f.released then return end
 local group,index=item.group,item.index+button.delta
 if index<1 then group=f.groups[group.index-1];index=group and #group.items+1
 elseif index>#group.items then group=f.groups[group.index+1];index=1 end
 if group then UserMove(f,item,group,index) end
end
local function Target(f,entry,after,position)
 local group,index
 if entry.group then
  group,index=entry.group,entry.index
  if after then index=index+1 end
 else
  group,index,after=entry,1,true
 end
 if group==f.dragged.group and index>f.dragged.index then index=index-1 end
 f.dest,f.index=group,index
 local list=f.list
 local line=(position-(after and 0 or 1))*list.rowHeight-list.pixelOffset
 line=max(0,min(line,list:GetHeight()-f.marker:GetHeight()))
 if line~=f.line then
  f.line=line
  f.marker:SetPoint("TOPLEFT",0,-line);f.marker:Show()
 end
end
local function Probe(f,dt)
 local ui,list=f._ui,f.list
 if ui:IsHiding() or not f:IsVisible() then f:CancelDrag();return end
 local x,y=ui.Client:Cursor()
 local left,top=list:GetLeft(),list:GetTop()
 local h,pitch=list:GetHeight(),list.rowHeight
 if x and y and left and top then
  local scale=list:GetEffectiveScale()
  x,y=x/scale-left,top-y/scale
  if x>=0 and x<=list:GetWidth()-list.gutter and y>=0 and y<=h then
   local edge=min(h*.25,pitch*.5)
   local speed=y<edge and -1 or y>h-edge and 1 or 0
   if dt>0 and speed~=0 then
    local target=max(0,min(list:GetContentHeight()-h,list.pixelOffset+speed*pitch*6*dt))
    if target~=list.pixelOffset then list:SetPixelOffset(target) end
   end
   local p=(list.pixelOffset+y)/pitch
   local i=min(#f.flat,floor(p)+1)
   return Target(f,f.flat[i],p>=i-.5,i)
  end
 else
  for i,row in ipairs(list.rows) do
   if row.key and row:IsMouseOver() then
    local position=list.offset+i
    return Target(f,row.key,position>f.dragged.position,position)
   end
  end
 end
 f.dest,f.index,f.line=nil,nil,nil
 f.marker:Hide()
end
local function StartDrag(row,button)
 local list=row._lycheeList
 local f,item=list.order,row.key
 if button and button~="LeftButton" or not item or not item.group or f._ui:IsHiding() or not f:IsVisible() then return end
 if row.pressedKey and row.pressedKey~=item then return end
 local ui=f._ui
 if ui._reorderDrag then ui._reorderDrag:CancelDrag() end
 list:SetPixelOffset(list.pixelOffset)
 ui._reorderDrag,f.dragged=f,item
 row.pressCancelled=true
 list:Refresh()
 Probe(f,0)
 if f.dragged and ui.Client:Has("cursor") then ui.Motion:Start(f.poll,f.poll) end
end
local function Drop(f)
 if not f.dragged or f._ui._reorderDrag~=f then return end
 Probe(f,0)
 local item,group,index=f.dragged,f.dest,f.index
 f:CancelDrag()
 if group then UserMove(f,item,group,index) end
end
local function StopDrag(row) Drop(row._lycheeList.order) end
local function ResetRow(row)
 if not row.key then row.up.targetKey,row.down.targetKey=nil,nil end
end
local function OrderSize(f,w,h)
 f.list:SetWidth(w);f.list:SetViewport(h)
 f.marker:SetWidth(max(1,w-f.list.gutter))
end
local function ReleaseOrder(f)
 if f.released then return end
 f:CancelDrag()
 f.released=true;f.move=nil
 f:SetScript("OnSizeChanged",nil)
 f.list:Release()
 for _,row in ipairs(f.list.rows) do
  row.up.targetKey,row.down.targetKey,row.up.pressedKey,row.down.pressedKey=nil,nil,nil,nil
 end
 wipe(f.byKey);wipe(f.byGroup);wipe(f.groups);wipe(f.flat)
 f:Hide();f._ui:_ReleaseColors(f)
end
function F.ReorderList(ui,parent,groups,options)
 local o,t,C=options or H.empty,ui._tokens,ui.C
 local f=H.Frame(ui,parent,o.width or "viewportWidth",o.height or "viewportHeight")
 f._ui,f.move,f.flat=ui,o.onMove,{}
 local function Init(row)
  row.grip=C.Sprite(row,"menu",t.menuIconSize,nil,"muted");row.grip:SetPoint("LEFT",t.menuIconInset,0)
  row.down=C.IconButton(row,"go-down",t.compactHeight,StepOrder)
  row.down:SetPoint("RIGHT");row.down.delta=1
  row.up=C.IconButton(row,"go-up",t.compactHeight,StepOrder)
  row.up:SetPoint("RIGHT",row.down,"LEFT");row.up.delta=-1
  row:RegisterForDrag("LeftButton")
  row:SetScript("OnDragStart",StartDrag);row:SetScript("OnDragStop",StopDrag)
  row:HookScript("OnHide",ResetRow)
 end
 local height=max(t.compactHeight,H.Measure(ui,o.rowHeight or "menuRowHeight"))
 local list=C.VirtualList(f,f:GetWidth(),f:GetHeight(),height)
 list:SetPoint("TOPLEFT");list.order=f;f.list=list
 list:SetRowInitializer(Init)
 list:SetStyle({singleLine=true,selectionFill=false,selectionMark=false,alternateRows=false,
  titleSize="labelFontSize",titleLineHeight="labelLineHeight",radius="selectionRadius"})
 f.marker=H.Frame(ui,list,max(1,list:GetWidth()-list.gutter),"tableActiveLineWidth")
 f.marker:SetFrameLevel(list:GetFrameLevel()+10);f.marker:Hide()
 H.Solid(f.marker,"OVERLAY",t.brand):SetAllPoints()
 f.poll=function(dt)
  if ui.Client:Has("mouseButton") and not ui.Client:MouseDown("LeftButton") then Drop(f)
  else Probe(f,dt) end
 end
 f.SetItems,f.GetItems,f.GetPosition,f.Move=SetGroups,GetGroups,GetPosition,Move
 f.CancelDrag,f.Release=CancelDrag,ReleaseOrder
 f:SetScript("OnSizeChanged",OrderSize);f:SetScript("OnHide",CancelDrag)
 f:SetItems(groups)
 return f
end

function F.Snap(ui,value,step,tolerance,origin)
 step=H.Measure(ui,step or "gap")
 tolerance=H.Gap(ui,tolerance or step*.5)
 origin=origin or 0
 if not H.Finite(value) or not H.Finite(origin) then error("expected finite coordinates",2) end
 local nearest=origin+floor((value-origin)/step+.5)*step
 if math.abs(nearest-value)<=tolerance then return nearest end
 return value
end
function F.RadialLayout(ui,parent,items,options)
 local o,n=options or H.empty,H.Slots(#items)
 local start,sweep=o.start or 0,o.sweep or 360
 if not H.Finite(start) or not H.Finite(sweep) or sweep<=0 or sweep>360 then error("invalid radial angles",2) end
 local extent=0
 for i=1,n do
  local child=items[i]
  if child:GetParent()~=parent then error("radial items must be direct children",2) end
  extent=max(extent,child:GetWidth(),child:GetHeight())
 end
 local radius=H.Gap(ui,o.radius or max(0,min(parent:GetWidth(),parent:GetHeight())-extent)/2)
 local delta=sweep/max(1,sweep==360 and n or n-1)*(o.clockwise==false and -1 or 1)
 for i=1,n do
  local angle=math.rad(start+(i-1)*delta)
  local child=items[i]
  child:ClearAllPoints()
  child:SetPoint("CENTER",parent,"CENTER",radius*math.sin(angle),radius*math.cos(angle))
 end
 return radius
end
