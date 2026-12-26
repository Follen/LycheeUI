local S=dofile("tests/stubs.lua");S.Install()
local ns={};dofile("tests/load.lua")("Live",ns)
local L=ns.LycheeUI
local ui=L:CreateContext({liveColors=true,liveMaterials=true,clientAPI={GetTime=function() return 0 end},reducedMotion=true})
local C,T=ui.C,ui.Theme
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(440,300)

local cold=L:CreateContext()
local plain=cold.C.Button(host,"plain",130)
assert(not cold._materials and not plain._lycheeSkin)
ui:RegisterAtlas("mine.tga",128,64,{linen={8,8,48,32}},true)
ui:SetMaterials({
 assets={cloth={sprite="linen",tint="primary"},plate={file="p.tga",slice={64,64,10,10,8,8},tint=false}},
 defaults={surface="base.tga",fill="bar.tga",track="rail.tga"},
 Button={surface="@cloth",states={hover={surface="over.tga"},["selected:hover"]={surface="both.tga"},pressed={surface="click.tga"},disabled={surface="grey.tga"}}},
 Check={states={checked={thumb="switch.tga"}}},
 Edit={states={focus={surface="focused.tga"}}},
 ProgressRing={arc={file="arc.tga",format="arc"}},TimerRing={arc="clock.tga"},
 Border={edge="line.tga",border="corners.tga"},Shadow={shadow="deep.tga"},
 ListRow={selected="row.tga",states={hover={hover="inside.tga"}}},
 Glow={glow="flame.tga"},IconSlot={icon="@cloth"},ActionSlot={icon="@cloth",mask="hex.tga"},
 Image={icon="@cloth"},TimerIcon={mask="mask.tga"},CooldownOverlay={tag="tag.tga"}
})
local native=CreateFrame("Frame",nil,host)
local art=native:CreateTexture()
art:SetAtlas("sample-native")
art:SetTexCoord(.25,.75,0,1)
ui:BindMaterials(native,"Native",{surface=art})
assert(art:GetTexture()=="base.tga")
local otherHost=CreateFrame("Frame",nil,host)
local stranger=L:CreateContext({liveMaterials=true})
assert(not pcall(stranger.BindMaterials,stranger,otherHost,"Native",{surface=art}))
assert(not pcall(ui.BindMaterials,ui,otherHost,"Native",{surface=art}))
assert(not otherHost._lycheeSkin and art:GetTexture()=="base.tga")
assert(not pcall(ui.BindMaterials,ui,native,"Native",{unknown=art}))
assert(art:GetTexture()=="base.tga")
assert(ui:SetMaterial(native,"surface",{file=140,tint={.25,.5,.75}})==1)
assert(ui:SetMaterial(native,"surface",{file=140,tint={.25,.5,.75,1}})==0)
ui:SetMaterial(native,"surface",nil)
assert(ui:SetMaterials({defaults={surface="base.tga"}})==0)
assert(ui:SetMaterial(native,"surface","override.tga")==1)
assert(ui:SetMaterial(native,"surface","override.tga")==0)
assert(ui:UnbindMaterials(native))
assert(art:GetAtlas()=="sample-native" and art:GetTexCoord()==.25)
local function file(host,slot,path)
 local real=ui:GetMaterial(host,slot)
 assert(real==path,slot.." expected "..tostring(path)..", got "..tostring(real))
end
local b=C.Button(host,"hello",150)
assert(ui:SetMaterials({assets={cloth={sprite="linen",tint="primary"}}})==0)
assert(b.fill.regions[1].texture=="mine.tga" and b.fill.regions[1].mask)
local function texture(target,v) assert(target.texture==v,tostring(target.texture).." expected "..v) end
local function color(target,value)
 local r,g,b=target:GetVertexColor()
 assert(r==value[1] and g==value[2] and b==value[3])
end
ui:SetColors({primary={.1,.2,.3,1}})
color(b.fill.regions[1],T.primary)
b:Fire("OnEnter");texture(b.fill.regions[1],"over.tga")
b:SetActive(true);texture(b.fill.regions[1],"both.tga")
b:Fire("OnMouseDown");texture(b.fill.regions[1],"click.tga")
b:Fire("OnMouseUp");b:Fire("OnLeave");texture(b.fill.regions[1],"mine.tga")
b:SetAvailable(false);texture(b.fill.regions[1],"grey.tga");b:SetAvailable(true)
ui:SetMaterial(b,"surface","@plate")
local tile=b.fill._skinNine[1]
texture(tile,"p.tga");color(tile,{1,1,1})
b:SetSize(14,12);assert(not b.fill._skinNine[5]:IsShown())
b:SetSize(190,72);assert(b.fill._skinNine[5]:IsShown())
b.fill:Hide();assert(not tile:IsShown());b.fill:Show();assert(tile:IsShown())
ui:SetMaterial(b,"surface","instance.tga","selected:hover")
b:Fire("OnEnter");texture(b.fill.regions[1],"instance.tga")
b:Fire("OnLeave");assert(tile:IsShown())
ui:ClearMaterials(b)
assert(not tile:IsShown())
texture(b.fill.regions[1],"mine.tga")
assert(#b.fill.regions==7 and b.fill.regions[4].mask)
ui:SetMaterials({assets={cloth={file="update.tga",uv={.1,.8,.2,.7},tint=false}}})
texture(b.fill.regions[4],"update.tga")
ui:SetMaterials({Button={surface=false}})
texture(b.fill.regions[1],"base.tga")
local other=L:CreateContext({materials={Button={surface="other"}}})
local alt=other.C.Button(host,"b",100)
texture(alt.fill.regions[1],"other")
assert(not pcall(ui.SetMaterial,ui,alt,"surface","error"))
assert(not pcall(ui.SetMaterials,ui,{Button={notReal="x"}}))
assert(not pcall(ui.SetMaterials,ui,{Button={surface={file="bad",slice={8,8,6,6,1,1}}}}))
assert(not pcall(ui.SetMaterials,ui,{Button={surface={file="bad",uv={.2,.1,0,1}}}}))
assert(not pcall(ui.SetMaterials,ui,{Button={surface="bad"},ProgressRing={arc={sprite="linen"}}}))
texture(b.fill.regions[1],"base.tga")
local x=C.Check(host,"a");x:SetValue(true);texture(x.knob.bg.regions[1],"switch.tga")
local box=C.Edit(host,140);box.box:SetFocus();texture(box.inner.regions[1],"focused.tga");box.box:ClearFocus();texture(box.fill.regions[1],"base.tga")
local badge=C.Badge(host,"Ready",{materials={surface="@plate"}})
assert(badge.fill._skinNine)
C._Border(badge,1,T.accent);local border=badge._lycheeBorder
texture(border[1],"line.tga");texture(border[5],"corners.tga")
local modal=C.Modal(host,130,95,"Test")
file(modal,"shadow","deep.tga")
local bar=C.ProgressBar(host,{value=.5})
texture(bar.fill,"bar.tga");bar:SetValue(.62);bar:SetColor("primary")
bar:SetTexture({file="red.tga",tint=false})
ui:SetColors({primary={.2,.1,.9}})
color(bar.fill,{1,1,1})
bar:SetTexture(nil);texture(bar.fill,"bar.tga");color(bar.fill,T.primary)
bar:SetTrackTexture("override");texture(bar.track,"override")
local ring=C.ProgressRing(host,{value=.25})
texture(ring.arcs[1],"arc.tga");ring:SetValue(.75);local first=ring.arcs[2].texCoords[1]
ui:SetMaterial(ring,"arc","other.tga");assert(first==ring.arcs[2].texCoords[1])
local rows=C.VirtualList(host,250,80,40)
rows.clip.mouseOver=true
local ids={};for i=1,300 do ids[i]=i end
rows:SetItems(ids,function(row,key) if key==1 then ui:SetMaterial(row,"hover","one.tga") end end)
local row=rows.rows[1]
row:Fire("OnEnter");file(row,"hover","one.tga")
rows:SetPixelOffset(1300,false)
for _,r in ipairs(rows.rows) do file(r,"hover",nil) end
rows:Select(rows.rows[1].key);texture(rows.rows[1].selected.regions[1],"row.tga")
local slot=C.IconSlot(host,"find",{round=true})
slot:SetItem("dismiss",4)
texture(slot.icon,"update.tga")
local a=C.ActionSlot(host,{file=128})
a:SetItem(129,2);texture(a.image.icon,"update.tga");texture(a.image.icon._lycheeMask,"hex.tga")
local photo=C.Image(host,{file=10})
photo:SetImage(11,2,1);photo:SetSize(20,40)
texture(photo.icon,"update.tga")
local glow=C.Glow(b,{preset="halo"});texture(glow.layer.parts[1],"flame.tga")
glow:Release()
local getTexture=getmetatable(host).GetTexture
local function textureOnly(self)
 assert(self:GetObjectType()~="Frame","custom mask writers must not read textures off a Frame")
 return getTexture(self)
end
getmetatable(host).GetTexture=textureOnly
local list={}
for _,name in ipairs({"TimerBar","TimerRing","TimerIcon","CooldownOverlay","TimerStack","EventTimeline"}) do
 local f=C[name](host,{native=false,showTime=true})
 if name=="TimerStack" or name=="EventTimeline" then f:Start(1,{duration=6}) else f:Start({duration=6}) end
 list[name]=f
end
texture(list.TimerRing.rows[1].arcs[1],"clock.tga")
texture(list.TimerBar.rows[1].fill,"bar.tga")
texture(list.TimerStack.rows[1].track,"rail.tga")
texture(list.CooldownOverlay.rows[1].tag,"tag.tga")
for _,f in pairs(list) do f:Release() end
getmetatable(host).GetTexture=getTexture
local heat=C.Heatmap(host);heat:SetCell(1,.4)
heat:Release()
assert(ui:SetMaterials({Heatmap={fill="gone.tga"}})==0 and not heat._lycheeSkin)
local meter=C.Meter(host,{value=.4,forecast=.5,absorb=.3});texture(meter.fill,"bar.tga")
local plot=C.ColumnChart(host,{values={1,3,4}});texture(plot.parts[1],"bar.tga")
local seg=C.SegmentedBar(host,4);seg:SetValue(3);texture(seg.parts[2],"bar.tga")
ui:SetMaterials(false)
local path=ui:GetSpriteInfo("dismiss");texture(slot.icon,path)
texture(a.image.icon,129);texture(photo.icon,11)
assert(bar.fill.fill[1]==T.primary[1])
local g=C.Glow(b,{preset="halo"});assert(g.layer.parts[1].texture~="flame.tga")
g:Release()
assert(not cold._materials)
local fresh=cold.C.ProgressBar(host,{track="brand",value=.3})
fresh:SetTrackTexture("rt");texture(fresh.track,"rt");fresh:SetTrackTexture(nil)
assert(fresh.track.fill[1]==cold.Theme.brand[1])
print("Materials: inheritance, live color, native and sliced artwork, resizing, recycling, data changes, private atlases and isolation")
