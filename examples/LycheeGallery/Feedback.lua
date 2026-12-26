local addon,G=...
local C,ui,L,at,card,label,hint=G.C,G.ui,G.locale,G.at,G.card,G.label,G.hint

G.Register("feedback",L("消息与反馈","Feedback"),"notification",function(p,r)
 local a=card(p,0,0,898,124,L("提示","Notice"))
 local notice=at(C.Notice(a,858),20,59)
 notice:SetMessage(L("这是一条可以关闭的消息。","You can dismiss this notice."))
 r.notice,r.dismiss=notice,notice.close
 local b=card(p,0,140,288,234,L("空状态","No results"))
 r.empty=at(C.EmptyState(b,L("暂时没有内容","Nothing here yet"),L("添加一项即可开始","Add an item to begin"),{width=248}),20,74)
 local d=card(p,304,140,290,234,L("操作结果","Result"))
 local state=at(C.StateView(d,{width=250,height=128}),20,65)
 state:SetState("error",L("读取失败","Read failed"),L("请检查所选文件","Check the selected file"),L("重试","Retry"),function(self)
  self:SetState("success",L("读取成功","Loaded"),L("已恢复本地预设","Local preset restored"))
 end)
 r.state,r.retry=state,state.action
 local e=card(p,610,140,288,234,L("正在加载","Loading"))
 r.loading=at(C.Skeleton(e,{width=248,height=68}),20,84)
 hint(e,L("保留内容的位置","Content space reserved"),20,178,240)
 local f=card(p,0,390,440,294,L("标签页与展开区","Tabs and details"))
 local function body(page,key)
  label(page,key==1 and L("使用默认配置","Use the default profile") or L("高级选项","Advanced options"),0,19,400,"body")
 end
 local tab=at(C.Tabs(f,{{value=1,label=L("常规","General"),build=body},
  {value=2,label=L("高级","Advanced"),build=body},{value=3,label=L("停用","Disabled"),build=body,disabled=true}},{width=400,height=90}),20,64)
 r.tabs,r.tab2=tab,tab.buttons[2]
 local fold=at(C.Disclosure(f,L("更多信息","More information"),{width=400,expanded=true,bodyHeight=52,
  build=function(box) hint(box,L("切换标签页会保留之前的选择。","Your selection is kept when switching tabs."),0,14,400) end}),20,169)
 r.fold,r.expand=fold,fold.toggle
 local g=card(p,456,390,442,294,L("活动日志","Activity log"))
 local log=at(C.LogView(g,{width=402,height=180,capacity=20}),20,64)
 local lines={}
 for i=1,12 do lines[i]=("10:%02d   "):format(30+i)..L("已载入预设 ","Loaded profile ")..i end
 log:AppendBatch(lines)
 r.log=log
end)

G.Register("overlays",L("弹窗与浮层","Overlays"),"chat",function(p,r)
 local a=card(p,0,0,898,215,L("对话框","Dialogs"))
 local status=hint(a,L("选择一种操作","Choose an action"),20,148,838)
 local function result(ok) ui:SetText(status,ok and L("已确认","Confirmed") or L("已取消","Cancelled")) end
 local modal=C.Modal(G.window,420,244,L("面板设置","Panel settings"))
 label(modal.content,L("按关闭按钮或点击窗口外部返回。","Close this window or click outside to return."),0,4,366)
 local confirm=C.ConfirmDialog(G.window,{accept=L("确认","Confirm"),cancel=L("取消","Cancel")})
 r.modal,r.confirm,r.status=modal,confirm,status
 r.open=at(C.Button(a,L("打开弹窗","Open dialog"),158,function() modal:Show() end),20,72)
 r.request=at(C.Button(a,L("确认操作","Confirm action"),170,function()
  confirm:Open(L("恢复默认设置？","Restore defaults?"),L("这只会改变示例中的预设。","This only affects the example profile."),result)
 end),196,72)
 r.close,r.accept,r.cancel=modal.close,confirm.accept,confirm.cancel
 local b=card(p,0,231,440,453,L("锚定浮层","Anchored popover"))
 local popup
 local anchor=at(C.Button(b,L("快捷操作","Quick actions"),175,function() popup:Toggle() end),20,76)
 popup=C.Popover(anchor,{width=206,height=186})
 local tools={}
 for i,key in ipairs({"find","edit","save","reset","copy","send"}) do
  tools[i]=C.IconButton(popup.content,key,38,function() ui:SetText(status,key);popup:Close() end)
 end
 C.RadialLayout(popup.content,tools,{radius=C.Snap(57,8,2)})
 r.anchor,r.popup,r.tool=anchor,popup,tools[1]
 local tip=C.Tooltip(b)
 local owner=at(C.Button(b,L("悬停查看说明","Hover for help"),178),240,76)
 owner:HookScript("OnEnter",function()
  tip:SetOwner(owner,"ANCHOR_TOP")
  tip:AddLine(L("操作提示","Helpful hint"))
  tip:AddLine(L("移开鼠标可自动关闭。","Move away to dismiss this tip."))
  tip:Show()
 end)
 owner:HookScript("OnLeave",function() tip:LeaveOwner(owner) end)
 r.tip,r.owner=tip,owner
 hint(b,L("按下快捷操作可展开圆形菜单","Click Quick actions for a radial menu"),20,389,390)
 local d=card(p,456,231,442,453,L("通知队列","Notifications"))
 local queue=at(C.NotificationQueue(d,{width=402,duration=8}),20,161)
 local n=0
 local function notify()
  n=n+1;queue:Push(L("操作已完成  ·  ","Task complete  ·  ")..n)
 end
 r.notify=at(C.Button(d,L("添加通知","Add notice"),145,notify),20,76)
 r.queue=queue
 notify();notify()
 hint(d,L("悬停暂停，关闭后显示下一条","Hover to pause. Dismiss to see the next notice."),20,389,402)
end)
