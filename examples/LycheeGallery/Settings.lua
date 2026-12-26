local addon,G=...
local C,ui,L,at,card,label,hint=G.C,G.ui,G.locale,G.at,G.card,G.label,G.hint

G.Register("settings",L("设置与排序","Settings"),"sliders",function(p,r)
 local brightness,opacity=L("亮度","Brightness"),L("不透明度","Opacity")
 local a=card(p,0,0,440,268,L("取色盘","Color wheel"))
 r.color=at(C.ColorPicker(a,{width=400,brightnessLabel=brightness,opacityLabel=opacity}),20,51)
 if r.color.wheel then G.current.seen.ColorWheel=true end
 r.mode=at(C.IconButton(a,"sliders",32,function()
  r.color:SetMode(r.color.mode=="wheel" and "channels" or "wheel")
  r.mode:SetActive(r.color.mode=="channels")
 end),390,8)
 local b=card(p,0,282,440,402,L("渐变","Gradient"))
 r.gradient=at(C.GradientPicker(b,{width=400,brightnessLabel=brightness,opacityLabel=opacity,first=L("起点","Start"),last=L("终点","End"),swap=L("互换","Swap")}),20,59)
 local c=card(p,456,0,442,321,L("选择与录入","Select and record"))
 local choices={{value=1,label=L("常用","Favorites"),keywords="star",selected=true},
  {value=2,label=L("标记","Markers"),keywords="mark"},{value=3,label=L("已隐藏","Hidden"),keywords="hide"},
  {value=4,label=L("只读","Read only"),disabled=true}}
 local search=L("搜索","Search")
 r.multi=at(C.MultiSelect(c,choices,{width=402,placeholder=L("选择标签","Choose tags"),search=search,empty=L("没有结果","No results")}),20,59)
 local icons={}
 local names={"收藏","消息","时间","火焰","钥匙","保存","列表","主页","好友"}
 local titles={"Favorite","Notification","Clock","Fire","Key","Save","List","Home","Friend"}
 for i,key in ipairs({"favorite-on","notification","clock","fire","key","save","list","home","friend"}) do
  icons[i]={value=i,label=L(names[i],titles[i]),keywords=key,sprite=key}
 end
 r.icons=at(C.IconPicker(c,icons,{width=402,value=1,search=search,empty=L("没有结果","No results")}),20,120)
 hint(c,L("快捷键","Keyboard shortcut"),20,191,396)
 r.key=at(C.KeyRecorder(c,{width=402,value="CTRL-K",prompt=L("请按键…","Press a key…"),placeholder=L("未设置","Unassigned")}),20,222)
 r.record,r.clear=r.key.record,r.key.clear
 local d=card(p,456,337,442,347,L("拖动排序","Reorder"))
 local order=C.ReorderList(d,{{value="pinned",label=L("置顶","Pinned"),items={
  {value="a",label=L("我的配置","My profile")},{value="b",label=L("保存的方案","Saved presets")}}},
  {value="other",label=L("其他","Other"),items={{value="c",label=L("最近使用","Recent")},{value="d",label=L("显示与声音","Display and sound")}}}},
 {width=402,height=240})
 r.order=at(order,20,64)
end)
