local S=dofile("tests/stubs.lua");S.Install()
local ns={};dofile("tests/load.lua")("Live",ns)
local L=ns.LycheeUI
local ui=L:CreateContext({liveColors=true,reducedMotion=true})
local C,T=ui.C,ui.Theme
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(440,300)
local rows=C.VirtualList(host,330,120,40)
rows.clip.mouseOver=true
rows:SetItems({1,2,3},function() end)
local row=rows.rows[1]
C.Classes(row,"hover:bg-accent pressed:bg-selected")
for i=1,300 do
 row:Fire("OnEnter")
 assert(not rawget(row.hover,"regions") and not row.hover.shown and row.alternate.color==T.primary)
 row:Fire("OnMouseDown")
 assert(row.alternate.color==T.selected)
 row:Fire("OnMouseUp");row:Fire("OnLeave")
 assert(not row.hover.shown and not row.alternate.shown and ui.Motion:Count()==0)
end
assert(#row.alternate.regions==3 and #row.selected.regions==3)
local nav=C.Navigation(host,"Test",220);nav:SetActive(true)
assert(#nav.fill.regions==3 and #nav.hover.regions==3)
local icon=C.IconButton(host,nil,40);icon:Fire("OnEnter");assert(#icon.hover.regions==1)
local sel=C.Selection(host)
assert(rawget(sel.fill,"regions")==nil)
sel:Select(0,0,220,40,false)
assert(#sel.fill.regions==3 and sel.fill.shown)
local b=C.Button(host,"Paint",140,nil,{classes="w-140 text-muted hover:text-brand"})
b:Fire("OnEnter");b:Fire("OnLeave") -- allocate the lazy hover surface
local reads,get=0,b.GetWidth
function b:GetWidth() reads=reads+1;return get(self) end
for i=1,12 do b:Fire("OnEnter");b:Fire("OnMouseDown");b:Fire("OnMouseUp");b:Fire("OnLeave") end
assert(reads==0,reads)
b:SetWidth(157);b._lycheeStyleController:Apply(true);assert(b:GetWidth()==140)
local api={Enum={UITextureSliceMode={Stretched=0}}}
local native=L:CreateContext({clientAPI=api})
local create=host.CreateTexture
function host:CreateTexture(...)
 local tex=create(self,...)
 function tex:SetTextureSliceMode(mode) assert(mode==0) end
 function tex:SetTextureSliceMargins(a,b,c,d) assert(a==b and c==a and d==a);self.margin=a end
 return tex
end
local shadow=native.C.Shadow(host,16)
assert(shadow.sliced and #shadow.regions==1 and shadow.regions[1].margin==native.Theme.shadowExtent+16)
shadow:Hide();shadow:SetAlpha(.42)
function shadow.regions.fail() error("unsupported") end
shadow.regions[1].SetTextureSliceMargins=shadow.regions.fail
shadow:SetRadius(24)
assert(not shadow.sliced and #shadow.regions==9)
for _,tex in ipairs(shadow.regions) do assert(not tex:IsShown() and tex:GetAlpha()==.42) end
shadow:Show();assert(shadow.regions[1]:IsShown())
assert(#L:CreateContext({clientAPI={}}).C.Shadow(host,16).regions==9)
print("Narrow paint, row hover exit, native and fallback slice paths passed")
