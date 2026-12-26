local _,G=...
local C,ui,L,at,card,label,hint=G.C,G.ui,G.locale,G.at,G.card,G.label,G.hint
local function select(b) b:SetActive(not b.active) end
G.Register("controls",L("按钮与选择","Actions"),"confirm",function(p,r)
 local a=card(p,0,0,898,186,L("操作按钮","Buttons"))
 r.button=at(C.Button(a,L("保存","Save"),122,select),20,58)
 r.selected=at(C.ToggleButton(a,L("已选择","Selected")),160,58)
 r.selected:SetValue(true)
 r.disabled=at(C.Button(a,L("不可用","Disabled"),118),284,58)
 r.disabled:SetAvailable(false)
 r.star=at(C.IconToggle(a,"favorite-off","favorite-on"),440,58)
 r.icon=at(C.IconButton(a,"add",40,select),500,58)
 r.long=at(C.Button(a,L("保持面板始终显示在最上层","Keep this panel visible above other windows"),276,select),602,58)
 for i,kind in ipairs({"primary","tonal","ghost","compact","text"}) do
  local b=C.Button(a,kind,122,select,{variant=kind})
  at(b,20+(i-1)*151,122+(kind=="compact" and 5 or 0))
  r[kind]=b
 end
 local b=card(p,0,202,440,233,L("开关与复选","Switches and checkboxes"))
 r.switch=at(C.Check(b,L("界面动画","Motion")),20,60);r.switch:SetValue(true)
 r.off=at(C.Check(b,L("自动隐藏","Auto hide")),222,60)
 r.checkbox=at(C.Checkbox(b),20,125);r.checkbox:SetValue(true)
 label(b,L("显示提示","Show tips"),62,133,142)
 r.unchecked=at(C.Checkbox(b),222,125)
 label(b,L("锁定布局","Lock layout"),264,133,156)
 hint(b,L("更改后立即生效","Changes take effect immediately"),20,187,400)
 local c=card(p,456,202,442,233,L("切换视图","Switch views"))
 local seg=C.Segmented(c,402,{{1,L("全部","All")},{2,L("已启用","Active")},{3,L("已停用","Inactive")}})
 at(seg,20,62);seg:SetValue(1)
 r.segment,r.seg2=seg,seg.buttons[2]
 local nav=at(C.Navigation(c,L("最近使用","Recently used"),195,select,"clock"),20,133)
 nav:SetActive(true);r.nav=nav
 r.more=at(C.Navigation(c,L("收藏","Favorites"),176,select,"favorite-off"),237,133)
 local d=card(p,0,451,898,233,L("组合操作","Action groups"))
 local status=hint(d,L("当前预设","Current preset"),20,62,185)
 local tr=at(C.ChoiceTrigger(d,248,function(self) self:SetExpanded(not self.expanded) end),20,91)
 tr:SetValue(1,L("标准布局","Standard layout"))
 r.trigger=tr
 local group=G.frame(d,306,89,282,50)
 C.Group(group,"options")
 local mark=C.Selection(group,{mark=true})
 local position=0
 local function move(x) position=x;mark:Select(x,0,133,46,true) end
 group:HookScript("OnShow",function() mark:Select(position,0,133,46,false) end)
 mark:Select(0,0,133,46,false)
 local left=C.Button(group,L("单列","Single"),133,function() move(0) end,{variant="ghost"})
 local right=C.Button(group,L("双列","Double"),133,function() move(143) end,{variant="ghost"})
 left:SetFrameLevel(group:GetFrameLevel()+2);right:SetFrameLevel(group:GetFrameLevel()+2)
 at(left,0,3);at(right,143,3)
 r.selection,r.double=mark,right
 hint(d,L("列数","Columns"),306,62,230)
 r.apply=at(C.Button(d,L("应用","Apply"),122,function() ui:SetText(status,L("已应用","Applied")) end,{variant="primary"}),752,92)
 hint(d,L("在不同控件上悬停、按下、移开，对照选中和禁用反馈。","Hover, press and move away to compare selected and disabled feedback."),20,182,818)
end)
