local _,private=...
local Library=private.LycheeUILoad
if not Library then return end
local products={
 [120107]="retail",[120105]="retail",[120100]="retail",
 [16001]="forever",[50504]="classic",[11509]="classic-era",
 [20506]="anniversary",[38002]="titan",
}
local ClientGate={}
ClientGate.__index=ClientGate
function Library:GetClientProduct(interface)
 return products[interface]
end
function Library:CreateClientGate(api)
 if api~=nil and type(api)~="table" then error("clientAPI must be a table",2) end
 api=api or _G
 local version,build,interface
 if api.GetBuildInfo then
  local release,number,_,toc=api.GetBuildInfo()
  version,build,interface=release,number,toc
 end
 local product=products[interface]
 if not product and api.WOW_PROJECT_MAINLINE and api.WOW_PROJECT_ID==api.WOW_PROJECT_MAINLINE then product="retail" end
 return setmetatable({api=api,version=version,build=build,interface=interface,projectID=api.WOW_PROJECT_ID,
   product=product or "unknown",listed=products[interface]~=nil},ClientGate)
end
function Library._ClientFont(api)
 api=api or _G
 if api.STANDARD_TEXT_FONT then return api.STANDARD_TEXT_FONT end
 local normal=api.GameFontNormal
 if normal and normal.GetFont then return (normal:GetFont()) end
end
function ClientGate:ConfirmLabels()
 local api=self.api
 return api.ACCEPT or api.OKAY or "OK",api.CANCEL or "Cancel"
end

-- EditBox:SetText may dispatch OnTextChanged inline, later, or never. Observe
-- only boxes created by C.Edit. A borrowed native input keeps its own methods.
local pcall,type,tostring=pcall,type,tostring
local function EditEvent(box,user)
 if box._lycheeWriting then return end
 local field=box._lycheeEdit
 if field and field.box==box then
  box:_lycheeSync(field,box:GetText() or "",user,true)
 end
end
local function NativeText(box,...)
 local previous=box._lycheeText
 box._lycheeSetText(box,...)
 -- An inline callback may itself write a new value or release the control.
 if box._lycheeText==previous then EditEvent(box,false) end
end
function ClientGate:_ObserveEdit(field,sync)
 local box=field._editBox
 if field.released or box._lycheeSync then return end
 box._lycheeSync,box._lycheeSetText=sync,box.SetText
 box._lycheeWriting=false
 box.SetText=NativeText
 box:HookScript("OnTextChanged",EditEvent)
end
function ClientGate:_ReleaseEdit(field)
 local box=field._editBox
 if box._lycheeEdit~=field then return end
 if box.SetText==NativeText then box.SetText=box._lycheeSetText end
 box._lycheeEdit,box._lycheeSync=nil,nil
end
local function WriteEdit(field,box,value,notify)
 -- A synchronous echo is redundant. Restore the guard even if another
 -- addon's hook raises. Read back any normalization or max-length clipping.
 local setter=box.SetText
 if setter==NativeText then setter=box._lycheeSetText end
 local outer=box._lycheeWriting
 box._lycheeWriting=true
 local ok,err=pcall(setter,box,value)
 box._lycheeWriting=outer
 if not ok then error(err,0) end
 if box._lycheeSync and field.box==box then box:_lycheeSync(field,box:GetText() or "",false,notify) end
 return true
end
function Library._SetEditValue(field,value)
 -- Check the owned input, never a temporarily borrowed box. User input may
 -- already be visible in the box while its event is still queued.
 local box=field._editBox
 local current=box:GetText()
 if value==current or field.box~=box or box._lycheeEdit~=field then return false end
 if type(value)~="string" then
  value=tostring(value or "")
  if current==value then return false end
 end
 if not box._lycheeSync then box:SetText(value);return true end
 return WriteEdit(field,box,value,false)
end
function Library._ClearEdit(field)
 local box=field._editBox
 if not box._lycheeEmpty and field.box==box and box._lycheeEdit==field then
  WriteEdit(field,box,"",true)
 end
end

function ClientGate:Has(capability,target)
 local api=self.api
 if capability=="slices" then
  local modes=api.Enum and api.Enum.UITextureSliceMode
  return modes and modes.Stretched~=nil and type(target and target.SetTextureSliceMargins)=="function" and type(target.SetTextureSliceMode)=="function" or false
 end
 if capability=="animation" then return type(target and target.CreateAnimationGroup)=="function" end
 if capability=="vertices" then return type(target and target.SetVertexOffset)=="function" and type(target.ClearVertexOffsets)=="function" end
 if capability=="pixelSnap" then return type(target and target.SetSnapToPixelGrid)=="function" and type(target.SetTexelSnappingBias)=="function" end
 if capability=="timer" then return type(api.C_Timer and api.C_Timer.NewTimer)=="function" end
 if capability=="cursor" then return type(api.GetCursorPosition)=="function" end
 if capability=="mouseButton" then return type(api.IsMouseButtonDown)=="function" end
 if capability=="drag" then return type(api.GetCursorPosition)=="function" and type(api.IsMouseButtonDown)=="function" end
 if capability=="screenSize" then return type(api.GetPhysicalScreenSize)=="function" end
 if capability=="atlasInfo" then return type(api.C_Texture and api.C_Texture.GetAtlasInfo)=="function" end
 if capability=="atlas" then return type(target and target.SetAtlas)=="function" end
 if capability=="clip" then return type(target and target.SetClipsChildren)=="function" and type(target.DoesClipChildren)=="function" end
 if capability=="swipeTexture" then return type(target and target.SetSwipeTexture)=="function" end
 if capability=="mask" then
  local parent=target and target.GetParent and target:GetParent()
  return type(target and target.AddMaskTexture)=="function" and type(parent and parent.CreateMaskTexture)=="function"
 end
 if capability=="desaturate" then return type(target and target.SetDesaturated)=="function" end
 if capability=="preciseTime" then return type(api.GetTimePreciseSec)=="function" end
 if capability=="profiling" then return type(api.debugprofilestop)=="function" end
 return false
end
function ClientGate:Slice(texture,cut,top,right,bottom)
 if not self:Has("slices",texture) then return false end
 if not pcall(texture.SetTextureSliceMode,texture,self.api.Enum.UITextureSliceMode.Stretched) then return false end
 return pcall(texture.SetTextureSliceMargins,texture,cut,top or cut,right or cut,bottom or cut)
end
function ClientGate:Unsnap(texture)
 if texture.SetSnapToPixelGrid then texture:SetSnapToPixelGrid(false) end
 if texture.SetTexelSnappingBias then texture:SetTexelSnappingBias(0) end
 return texture
end
function ClientGate:Animation(group,kind,target)
 if not group or not group.CreateAnimation then return end
 local ok,anim=pcall(group.CreateAnimation,group,kind)
 if not ok or not anim or not anim.SetDuration then return end
 if target and (not anim.SetTarget or not pcall(anim.SetTarget,anim,target)) then return end
 return anim
end
-- A private slot belongs to one region and one animation shape. A client
-- can expose CreateAnimationGroup while rejecting a particular channel.
-- Cache that rejection per slot instead of trying again on every update.
local function BuildPlan(client,region,plan,first,second,third)
 local group=region:CreateAnimationGroup()
 plan.group=group
 if not group or not group.Play or not group.Stop then return end
 plan[1]=client:Animation(group,first)
 if second then plan[2]=client:Animation(group,second) end
 if third then plan[3]=client:Animation(group,third) end
 return plan[1] and (not second or plan[2]) and (not third or plan[3])
end
function ClientGate:Track(region,slot,first,second,third)
 local plan=region[slot]
 if plan~=nil then return plan or nil end
 if not self:Has("animation",region) then return end
 plan={}
 local ok,valid=pcall(BuildPlan,self,region,plan,first,second,third)
 if not ok or not valid then region[slot]=false;return end
 region[slot]=plan
 return plan
end
-- Adjust active native playback without replaying the effect. A client that
-- lacks rate control keeps the original duration until the next activation.
function ClientGate:Rate(plan,group,rate)
 if not group or not group.SetSpeedMultiplier or not (rate>0 and rate<math.huge) then return false end
 if (plan.playrate or 1)==rate then return true end
 if not pcall(group.SetSpeedMultiplier,group,rate) then return false end
 plan.playrate=rate~=1 and rate or nil
 return true
end
function ClientGate:RunTrack(region,slot,plan,configure,...)
 if plan and plan.playrate then self:Rate(plan,plan.group,1) end
 if not plan then return end
 local ok=pcall(configure,plan,...)
 if ok then return plan end
 pcall(plan.group.Stop,plan.group)
 region[slot]=false
end
function ClientGate:ProbeTextureAlpha(texture)
 texture:SetVertexColor(1,1,1,0)
 self.splitAlpha=texture:GetAlpha()~=0
end
function ClientGate:Cursor()
 local fn=self.api.GetCursorPosition
 if fn then return fn() end
end
function ClientGate:MouseDown(button)
 local fn=self.api.IsMouseButtonDown
 if fn then return fn(button) end
end
function ClientGate:ScreenSize()
 local fn=self.api.GetPhysicalScreenSize
 if fn then return fn() end
end
function ClientGate:Now()
 local fn=self.api.GetTimePreciseSec or self.api.GetTime
 if fn then return fn() end
end
function ClientGate:ProfileClock() return self.api.debugprofilestop end
function ClientGate:AtlasInfo(name)
 local texture=self.api.C_Texture
 local lookup=texture and texture.GetAtlasInfo
 if lookup then return lookup(name),true end
 return nil,false
end
function ClientGate:Desaturated(icon)
 if icon.IsDesaturated then return icon:IsDesaturated() end
end
function ClientGate:Desaturate(icon,value)
 if icon.SetDesaturated and (not icon.IsDesaturated or icon:IsDesaturated()~=value) then
  icon:SetDesaturated(value)
 end
end
