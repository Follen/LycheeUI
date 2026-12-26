local _,G=...
local C,L,at,card,hint=G.C,G.locale,G.at,G.card,G.hint
G.Register("badges",L("徽章与角标","Badges"),"gem",function(p,r)
 local top=card(p,0,0,898,244,L("状态徽章","Status badges"))
 local tones={"neutral","brand","success","warning","danger","info","violet","cyan"}
 local texts={L("待定","Draft"),L("推荐","Featured"),L("就绪","Ready"),L("等待","Pending"),L("失败","Failed"),L("同步","Sync"),L("史诗","Epic"),L("在线","Online")}
 local variants={"soft","solid","outline"}
 local names={L("柔和","Soft"),L("实色","Solid"),L("描边","Outline")}
 for row=1,3 do
  local y=58+(row-1)*61
  hint(top,names[row],20,y+4,84)
  for col=1,#tones do
   local badge=C.Badge(top,texts[col],{tone=tones[col],variant=variants[row]})
   badge:SetPoint("TOP",top,"TOPLEFT",150+(col-1)*97,-y)
  end
 end
 local a=card(p,0,260,440,214,L("图标与文字","Icons and labels"))
 r.ready=at(C.Tag(a,L("准备完毕","Ready"),{tone="success",icon="mono-confirm"}),20,65)
 at(C.Tag(a,L("排队中","Queued"),{tone="warning",icon="mono-clock"}),155,65)
 at(C.Tag(a,L("已锁定","Locked"),{icon="mono-lock"}),294,65)
 at(C.Badge(a,L("坦克","Tank"),{icon="role-tank",radius=6}),20,120)
 at(C.Badge(a,L("治疗","Healer"),{icon="role-healer",radius=6}),155,120)
 at(C.Badge(a,L("输出","Damage"),{icon="role-dps",radius=6}),294,120)
 hint(a,L("单色图标跟随文字，彩色图标保留原色","Symbols follow the text. Artwork keeps its own colors."),20,175,400)
 local b=card(p,456,260,442,214,L("消息数量","Message counts"))
 local counts={1,28,120}
 for i,icon in ipairs({"mail","whisper","invite"}) do
  local host=at(C.IconButton(b,icon,48,nil,{variant="tonal",iconSize=26}),28+(i-1)*137,62)
  local badge=C.Badge(host,counts[i],{point="TOPRIGHT",x=-2,y=-2,height=20})
  r["count"..i]=badge
 end
 local function read() for i=1,3 do r["count"..i]:SetCount(0) end end
 local function restore() for i=1,3 do r["count"..i]:SetCount(counts[i]) end end
 r.read=at(C.Button(b,L("全部已读","Mark all read"),192,read),20,143)
 r.restore=at(C.Button(b,L("恢复未读","Restore counts"),192,restore),228,143)
 local d=card(p,0,490,898,194,L("自动换行","Wrapping badges"))
 local compact={
  {text=L("快速加入","Quick join"),tone="brand",icon="mono-zap"},
  {text=L("可邀请","Open"),tone="success"},L("跨服","Cross-realm"),
  {text=L("团队","Raid"),tone="violet",icon="mono-raid"},
  {text=L("语音","Voice"),tone="info"},L("不限职责","Any role"),
  {text=L("新手友好","Beginner friendly"),tone="cyan"},
 }
 local other={{text=L("名额已满","Full"),tone="warning",icon="mono-lock"},L("等待确认","Awaiting confirmation")}
 local group=at(C.BadgeGroup(d,compact,{width=540}),20,67)
 r.group=group
 local function resize() group:SetWidth(group:GetWidth()>400 and 285 or 540) end
 local function rebind()
  group:SetItems(group.count==#compact and other or compact)
  if group.count==#other then r.ready:SetTone("warning");r.ready:SetText(L("等待确认","Waiting"));r.ready:SetIcon("mono-clock")
  else r.ready:SetTone("success");r.ready:SetText(L("准备完毕","Ready"));r.ready:SetIcon("mono-confirm") end
 end
 r.rebind=at(C.Button(d,L("切换状态","Change status"),220,rebind),658,52)
 r.wrap=at(C.Button(d,L("切换宽度","Resize group"),220,resize),658,112)
end)
