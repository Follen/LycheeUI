local addon, ns = ...
local L = assert(ns.LycheeUI or _G.LycheeUI2, "Install LycheeUI or embed the library")
local ui = L:CreateContext({
 addon=addon, media=not ns.LycheeUI and L.media or nil, materials=ns.Materials,
 liveTokens=true, reducedMotion=true,
})
local C=ui.C
local zh=not GetLocale or GetLocale()=="zhCN" or GetLocale()=="zhTW"
local function tx(cn,en) if zh then return cn end return en end
local root=CreateFrame("Frame","StudioKitPreview",UIParent)
root:SetSize(682,394)
root:SetPoint("CENTER")
root.ui=ui
local front=CreateFrame("Frame",nil,root)
front:SetAllPoints(root);front:SetFrameLevel(root:GetFrameLevel()+3)
local function place(x,y,f)
 f:SetPoint("TOPLEFT",root,"TOPLEFT",x,-y)
 return f
end
local function title(x,y,text,role,color)
 local label=place(x,y,C.Text(front,text,role,color or "text"))
 label:SetWordWrap(false)
 return label
end
local function card(x,y,w,h)
 local f=place(x,y,CreateFrame("Frame",nil,root))
 f:SetSize(w,h)
 f:SetFrameLevel(root:GetFrameLevel()+1)
 C.Panel(f,"surfaceHigh","listRadius")
 return f
end
C.Shadow(root,"windowRadius")
C.Panel(root,"surface","windowRadius")
title(26,22,tx("外观设置","Appearance"),"heading")
local badge=place(544,24,C.Badge(front,tx("实时预览","Live preview"),{tone="brand",icon="mono-confirm"}))
badge:ClearAllPoints();badge:SetPoint("TOPRIGHT",root,"TOPRIGHT",-26,-24)
card(22,74,250,298)
card(284,74,376,298)
title(42,94,tx("配色方案","Palettes"),"title")
local rows=place(32,134,C.VirtualList(front,230,216,52,function(key)
 root:Choose(key)
end))
root.rows=rows
local choices={
 {tx("荔枝红","Lychee"),{.84,.24,.30}},
 {tx("薄荷绿","Mint"),{.08,.64,.52}},
 {tx("琉璃蓝","Cobalt"),{.20,.47,.92}},
 {tx("暮光紫","Iris"),{.58,.34,.87}},
 {tx("琥珀橙","Amber"),{.94,.48,.14}},
 {tx("海盐青","Lagoon"),{.04,.59,.73}},
 {tx("玫瑰粉","Rose"),{.86,.28,.52}},
 {tx("石墨灰","Graphite"),{.32,.38,.46}},
}
local function render(row,key)
 row.title:SetText(choices[key][1]);row.meta:SetText("")
 row.title:ClearAllPoints();row.title:SetPoint("LEFT",18,0)
 if not row.dot then
  row.dot=C.StatusDot(row,{size=12})
  row.dot:SetPoint("RIGHT",-22,0)
 end
 row.dot:SetColor(choices[key][2])
 if key==1 then ui:SetMaterial(row,"selected","@grain") end
end
rows:SetItems({1,2,3,4,5,6,7,8},render)
local caption=title(308,94,"","title")
title(308,137,tx("任务进度","Task progress"),"label","muted")
title(603,137,"68%","label")
local bar=place(308,167,C.ProgressBar(front,{width=328,height=12,value=.68}))
root.bar=bar
local toggle=place(308,205,C.Check(front,tx("独立进度条材质","Custom progress texture"),function(on)
 ui:SetMaterial(bar,"fill",on and "@grain" or nil)
end))
toggle:SetWidth(315)
root.toggle=toggle
local action=place(308,298,C.Button(front,tx("切换配色","Next palette"),158,function()
 root:Choose(root.key%#choices+1)
end,{variant="primary",classes="rounded-full"}))
root.action=action
local reset=place(478,298,C.Button(front,tx("恢复默认","Reset"),158,function()
 ui:SetMaterial(bar,"fill",nil);toggle:SetValue(false);root:Choose(1)
end))
root.reset=reset
function root:Choose(key)
 self.key=key
 caption:SetText(choices[key][1])
 rows:Select(key,true)
 ui:SetTokens({primary=choices[key][2]})
end
root:Choose(1)
