local addon,G=...
local C,ui,L,at,card,label,hint=G.C,G.ui,G.locale,G.at,G.card,G.label,G.hint
local image=135846
G.Register("media",L("图标与媒体","Media"),"grid",function(p,r)
 local a=card(p,0,0,898,193,L("图像、头像与状态","Images, avatars and status"))
 local raw=at(C.Icon(a,42),20,68);raw:SetTexture(image)
 local game=at(C.GameIcon(a,42),80,68);ui:SetGameTexture(game,image)
 at(C.Image(a,{file=image}),146,65)
 at(C.Avatar(a,{initials="LX"}),260,72)
 at(C.Avatar(a,{initials="Q",status="good"}),316,72)
 at(C.StatusDot(a),394,85)
 at(C.Badge(a,L("已就绪","Ready")),430,77)
 at(C.CheckMark(a),560,78)
 at(C.Glyph(a,"favorite-on",28),632,74)
 at(C.Sprite(a,"invite",32),694,72)
 local slot=at(C.ActionSlot(a),807,67)
 slot:SetItem(135812,4,"F")
 r.slot=slot
 hint(a,L("原图  /  裁切  /  适配","Raw  /  Crop  /  Fit"),20,143,220)
 hint(a,L("占位与在线状态","Fallback and presence"),256,143,253)
 hint(a,L("标记与图标","Indicators"),558,143,230)
 hint(a,L("角标","Slot"),806,143,70)
 local b=card(p,0,209,440,205,L("职责与队列","Roles and icon strips"))
 local names={"role-tank","role-healer","role-dps","role-dps","role-dps"}
 local roles=at(C.IconStrip(b,5),20,64);roles:SetItems(names)
 local absent=at(C.IconStrip(b,5),20,103);absent:SetItems(names,{[2]={alpha=.5,desaturated=true}})
 r.roles,r.absent=roles,absent
 local overflow=at(C.IconStrip(b,4,{overflow="badge"}),193,64)
 overflow:SetItems({"guild","friend","invite","leader","portal","clock","grid"})
 local upright=at(C.IconStrip(b,3,{direction="down"}),380,58)
 upright:SetItems({"fire","frost","zap"})
 hint(b,L("灰色表示缺少该职责","A dimmed role marks an open position"),20,160,396)
 local c=card(p,456,209,442,205,L("图标槽","Icon slots"))
 local symbols={"clock","leader","guild","gem","tower","pin"}
 for i,name in ipairs(symbols) do
  local item=at(C.IconSlot(c,name),20+(i-1)*68,68)
  if i==2 then item:SetCount(3) elseif i==4 then item:SetBadge(true) end
 end
 local full=at(C.ActionSlot(c),20,137)
 full:SetItem(135812,9,"R",nil,true)
 r.full=full
 hint(c,L("禁用状态保留角标","Disabled with count and shortcut"),89,153,330)
 local d=card(p,0,430,898,254,L("彩色与单色图集","Color and monochrome sprites"))
 local glyphs={"home","find","menu","add","edit","save","copy","filter","clock","calendar","favorite-on","lock","eye","voice","sound","guild","leader","friend","fire","frost","role-tank","role-healer","role-dps"}
 for i,key in ipairs(glyphs) do
  at(C.Sprite(d,key,22),21+(i-1)*38,84)
  at(C.Sprite(d,"mono-"..key,22),21+(i-1)*38,136)
 end
 hint(d,L("同一名称，独立着色。游戏图像和产品标志由宿主提供。","One name per symbol. Addons supply their own artwork and logos."),21,200,841)
end)
