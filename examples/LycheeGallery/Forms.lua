local addon,G=...
local C,ui,L,at,card,label,hint=G.C,G.ui,G.locale,G.at,G.card,G.label,G.hint
G.Register("forms",L("输入与表单","Inputs"),"edit",function(p,r)
 local a=card(p,0,0,440,451,L("文字输入","Text fields"))
 hint(a,L("搜索","Search"),20,61,398)
 r.search=at(C.SearchBox(a,400,L("按名称查找…","Find by name…")),20,87)
 hint(a,L("显示名称","Display name"),20,153,398)
 r.edit=at(C.Edit(a,400),20,178)
 r.edit:SetPlaceholder(L("输入显示名称","Enter a display name"))
 r.edit.box:SetText(L("自定义预设 / 01","Custom preset / 01"))
 hint(a,L("预设编号","Preset number"),20,245,398)
 r.number=at(C.Number(a,120),20,271)
 r.number.box:SetText("42")
 local field=at(C.Field(a,264,44),156,271)
 label(field,L("只读字段","Read-only field"),12,13,240,"body","muted")
 r.field=field
 r.valid=at(C.ValidatedInput(a,{width=400,hint=L("至少 3 个字符，回车确认","Enter at least 3 characters, then press Return"),
  value="Lychee",live=true,validate=function(s) if #s<3 then return L("名称太短","Name too short") end end}),20,348)
 local b=card(p,456,0,442,451,L("参数","Values"))
 local options={{value=1,label=L("紧凑","Compact")},{value=2,label=L("默认","Default")},{value=3,label=L("宽松","Comfortable")}}
 r.choice=at(C.Choice(b,230,options),20,62);r.choice:SetValue(2,options[2].label)
 r.stepper=at(C.NumberStepper(b,{value=8}),275,68)
 local value=label(b,"65%",356,140,64,"label","text")
 hint(b,L("不透明度","Opacity"),20,140,286)
 r.slider=at(C.Slider(b,402,0,100,1,function(v) ui:SetText(value,math.floor(v+.5).."%") end),20,166)
 r.slider:SetValue(65)
 r.row=at(C.FormRow(b,L("每行上限","Items per row"),function(parent) return C.NumberStepper(parent,{value=5}) end,
  {width=402,detail=L("超过数量时换行","Wrap additional items")}),20,224)
 hint(b,L("启用范围","Visibility"),20,318,360)
 r.chips=at(C.ChipGroup(b,options,{width=402,value=2}),20,352)
 local d=card(p,0,467,898,217,L("色样与说明","Swatches and notes"))
 local palette={}
 for i,key in ipairs({"primary","warning","good","blue","violet400","muted"}) do palette[i]={value=i,color=key} end
 r.swatches=at(C.SwatchGroup(d,palette,{value=1}),20,82)
 r.notes=at(C.Edit(d,494,112,true),382,65)
 r.notes.box:SetText(L("内容随面板宽度自动换行。\n在此输入的内容仅用于预览。","This note wraps within its available width.\nEdits here only change the preview."))
 hint(d,L("仅预览选择，不修改主题","Preview only. The theme stays unchanged."),20,144,335)
end)
