local addon,G=...
local C,ui,L,at,card,label,hint=G.C,G.ui,G.locale,G.at,G.card,G.label,G.hint
G.Register("charts",L("数值与趋势","Metrics"),"chart-bars",function(p,r)
 local a=card(p,0,0,898,189,L("进度与预测","Progress and forecast"))
 local bar=at(C.ProgressBar(a),20,78);bar:SetValue(72,100)
 local segments=at(C.SegmentedBar(a,7),20,104);segments:SetValue(4)
 local stack=at(C.StackedBar(a,{"primary","warning","good"}),20,130);stack:SetValues({52,28,20})
 local ring=at(C.ProgressRing(a),232,64);ring:SetValue(72,100)
 r.percent=C.Text(ring,"72%","title");r.percent:SetPoint("CENTER")
 local meter=at(C.Meter(a,{width=315,height=13}),364,83)
 meter:SetValue(42,100,64,18);meter:SetTicks({25,50,75},100)
 hint(a,L("当前、预测、额外缓冲","Current, forecast and buffer"),365,112,318)
 local vertical=at(C.Meter(a,{height=97,width=9,vertical=true}),710,53);vertical:SetValue(52,100)
 local backwards=at(C.Meter(a,{height=97,width=9,vertical=true,reverse=true}),735,53);backwards:SetValue(52,100)
 local seg=at(C.SegmentedBar(a,6,{direction="up",width=10,height=97}),767,53)
 seg:SetValue(4)
 r.ring,r.meter,r.bar=ring,meter,bar
 r.segments,r.stack,r.upright=segments,stack,seg
 local b=card(p,0,205,440,231,L("变化幅度","Change"))
 at(C.Stat(b,L("已完成","Completed"),"1,420"),20,64)
 local delta=at(C.Delta(b),315,95);delta:SetValue(1420,1311)
 local data={.28,.32,.3,.42,.37,.58,.50,.67,.59,.63,.41,.33,.45,.59,.81,.97,.66,.84,.52,.65,.72,.87,.81,.78,.91,.98}
 local columns=at(C.ColumnChart(b,{width=400,height=60,capacity=#data}),20,149)
 columns:SetValues(data)
 local c=card(p,456,205,442,231,L("范围分布","Range"))
 local plot=at(C.RangePlot(c,{width=402,height=122,capacity=24}),20,72)
 plot:SetValues(data)
 r.samples,r.plot,r.columns=data,plot,columns
 local d=card(p,0,452,441,232,L("活动频次","Activity"))
 local values={}
 for i=1,154 do values[i]=((i*31+math.floor(i/17)*23)%109)/108 end
 local heat=at(C.Heatmap(d,{width=401,height=142,columns=22,rows=7,gap=3}),20,67)
 heat:SetValues(values)
 local e=card(p,457,452,441,232,L("静态区间","Intervals"))
 local line=at(C.Timeline(e,{width=401,height=118,lanes=4,finish=30,gap=4}),20,67)
 line:SetIntervals({{start=0,finish=7},{start=10,finish=16},{start=19,finish=29},
 {start=2,finish=9,lane=2},{start=12,finish=22,lane=2},{start=5,finish=15,lane=3},
 {start=18,finish=25,lane=3},{start=14,finish=28,lane=4}})
 hint(e,"0",20,192,35);hint(e,"15",213,192,40);hint(e,"30",397,192,32)
end)
