local addon,G=...
local C,ui,L,at,card,label,hint=G.C,G.ui,G.locale,G.at,G.card,G.label,G.hint

G.Register("layout",L("布局与原生控件","Layout"),"resize",function(p,r)
 local a=card(p,0,0,898,209,L("自动分配宽度","Flexible row"))
 local slot=G.frame(a,20,73,858,52)
 C.Container(slot,"toolbar")
 local one=C.Button(slot,L("固定宽度","Fixed width"),152)
 local two=C.Button(slot,L("自动伸展","Grow to fill"),152)
 local three=C.Button(slot,L("按内容测量","Fit content"),164)
 local row=C.Row(slot,{one,{frame=two,width="fill"},{frame=three,width="content",minWidth=128}},
 {mode="flex",width="fill",height=52,gap=16,align="center",track=true})
 row:Layout();r.row=row
 local function resize() slot:SetWidth(slot:GetWidth()==858 and 620 or 858) end
 r.resize=at(C.Button(a,L("切换宽度","Resize"),140,resize),20,141)
 hint(a,L("容器尺寸变化后只重排关联项","Resize the container to recompute tracked sizes"),180,154,615)
 local b=card(p,0,225,440,459,L("纵向排列与图层","Vertical layout and layers"))
 local column=G.frame(b,20,66,400,367)
 local square=CreateFrame("Frame",nil,column)
 local icon=C.Sprite(square,"guild",28)
 C.Box(square,{width=400,height=84,padding=15,fit="contain",content=icon})
 C.Surface(square)
 local line=CreateFrame("Frame",nil,column)
 C.Box(line,{width=400,height=44});C.Fill(line,"selected")
 local stripe=C.Text(line,L("纯色填充","Solid fill"),"label");stripe:SetPoint("CENTER")
 local buttons={{frame=square},line}
 for i,title in ipairs({L("外观","Appearance"),L("交互","Interaction"),L("通知","Notifications")}) do
  buttons[#buttons+1]={frame=C.Button(column,title,120),width="fill"}
 end
 r.column=C.Column(column,buttons,{mode="flex",width=400,height=352,gap=18})
 r.column:Layout()
 local d=card(p,456,225,442,459,L("接管已有控件","Native controls"))
 local parking=CreateFrame("Frame",nil,d);parking:Hide()
 local item=CreateFrame("Frame",nil,parking);item:SetSize(402,48)
 local sprite=C.Sprite(item,"link-out",24);sprite:SetPoint("LEFT")
 label(item,L("由宿主创建的框架","Host-created frame"),38,14,350)
 local shell=at(C.Field(d,402,44),20,148)
 local box=CreateFrame("EditBox",nil,parking);box:SetAutoFocus(false);box:SetFontObject(GameFontNormal)
 box:SetText(L("原生输入框","Native edit box"))
 local button=CreateFrame("Button",nil,d)
 local text=button:CreateFontString(nil,"ARTWORK","GameFontNormal")
 text:SetPoint("CENTER");button:SetFontString(text);button:SetText(L("原生按钮","Native button"))
 button:SetPoint("TOPLEFT",20,-222)
 local state=hint(d,L("原生点击事件保持不变","The original click handler stays in place"),20,306,392)
 button:SetScript("OnClick",function() r.clicked=true;ui:SetText(state,L("已触发原生事件","Original handler fired")) end)
 local function attach()
  if r.native and r.native:IsOwned() then return end
  r.native=C.NativeFrame(item,d);item:ClearAllPoints();item:SetPoint("TOPLEFT",20,-66);item:Show()
  r.input=C.NativeInput(shell,box)
  r.skin=C.NativeButton(button)
 end
 r.nativeButton,r.box=button,box
 p:HookScript("OnShow",attach)
 attach()
end)
