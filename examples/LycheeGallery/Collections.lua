local addon,G=...
local C,ui,L,at,card,label,hint=G.C,G.ui,G.locale,G.at,G.card,G.label,G.hint
local function entries(n)
 local items={}
 for i=1,n do items[i]=i end
 return items
end
local function item(i) return L("项目 ","Item ")..("%02d"):format(i) end
local function bind(row,key)
 ui:SetText(row.title,item(key));ui:SetText(row.meta,L("可在列表中选择","Select this row"))
 if row.columns then ui:SetText(row.columns.count,key*12) end
end
G.Register("lists",L("列表与表格","Lists"),"list",function(p,r)
 local a=card(p,0,0,440,331,L("普通列表","List"))
 local function selectRow(key) r.selected=key end
 local first=at(C.List(a,400,256,nil,selectRow),20,62)
 C.Columns(first,{{key="count",width=80,x=273}},230)
 first:SetItems(entries(24),bind);first:Select(2)
 r.list=first
 local b=card(p,456,0,442,331,L("虚拟列表","Virtual list"))
 local second=at(C.VirtualList(b,402,256,nil,selectRow),20,62)
 second:SetItems(entries(10000),bind);second:Select(1)
 r.virtual=second
 local d=card(p,0,347,620,337,L("可排序表格","Sortable data"))
 local rows={}
 for i=1,80 do rows[i]={name=item(i),bytes=i*14,size=("%d KB"):format(i*14),total=("%d"):format(i*147)} end
 local columns={{key="name",label=L("名称","Name"),width=202,sortable=true},
   {key="size",label=L("大小","Size"),width=177,sortable=true,align="RIGHT"},
   {key="total",label=L("数量","Count"),width=155,align="RIGHT"}}
 local tableView
 local function sort(key,desc)
  r.sort,r.descending=key,desc
  if key=="size" then key="bytes" end
  table.sort(rows,function(a,b) if desc then return a[key]>b[key] end;return a[key]<b[key] end)
  tableView:SetItems(rows)
 end
 tableView=at(C.DataTable(d,columns,{width=576,height=250,rows=rows,onSort=sort}),20,66)
 r.table=tableView
 local e=card(p,636,347,262,337,L("独立控件","Standalone"))
 local head=at(C.TableHeader(e,{{key="left",label=L("项目","Item"),width=120},{key="right",label=L("数量","Count"),width=80}}),20,70)
 head:Layout(200)
 C.Header(e,L("章节标题","Sections"),20,-127,170)
 local sections={L("外观","Appearance"),L("快捷键","Bindings"),L("可见性","Visibility"),L("交互","Interaction"),L("声音","Sound"),L("文字","Text")}
 local visible={}
 for i=1,3 do visible[i]=label(e,"",30,127+i*30,176,"label") end
 local scroll=at(C.ScrollBar(e),222,130);scroll:SetHeight(104);scroll:SetMinMaxValues(0,3);scroll:SetValueStep(1)
 local function scrolled(_,offset)
  local top=math.floor(offset+.5)
  for i,line in ipairs(visible) do ui:SetText(line,sections[top+i]) end
 end
 scroll:HookScript("OnValueChanged",scrolled);scroll:SetValue(0);scrolled(scroll,0)
 local pager=at(C.Pagination(e,{pages=12,width=218}),20,268)
 r.header,r.scroll,r.pager=head,scroll,pager
end)

G.Register("browse",L("浏览与检索","Browse"),"find",function(p,r)
 local a=card(p,0,0,440,320,L("树形目录","Tree"))
 local items={}
 for i=1,5 do
  items[i]={key="g"..i,label=L("分组 ","Group ")..i,children={
   {key="a"..i,label=L("常用选项","Preferences")},
   {key="b"..i,label=L("管理预设","Manage presets")},
  }}
 end
 local tree=at(C.Tree(a,{items=items,width=400,height=216}),20,64)
 tree:Toggle("g1",true);r.tree=tree
 local b=card(p,456,0,442,320,L("命令面板","Command palette"))
 local actions={}
 local zh={"打开","查找","刷新","设置","分享","重置","导出","帮助"}
 for i,key in ipairs({"Open","Search","Refresh","Settings","Share","Reset","Export","Help"}) do
  local title=L(zh[i],key)
  actions[i]={label=title,key=key,search=title.." "..key.." "..key:lower()}
 end
 local chosen=hint(b,"",208,22,208)
 chosen:SetJustifyH("RIGHT")
 local function select(key,entry) r.command=key;ui:SetText(chosen,entry.label) end
 local palette=at(C.CommandPalette(b,{items=actions,width=402,height=232,placeholder=L("查找命令…","Find a command…"),onSelect=select}),20,64)
 r.palette=palette
 local c=card(p,0,336,898,348,L("虚拟网格","Virtual grid"))
 local glyphs={"clock","grid","save","link-out","guild","friend","role-tank","role-healer","role-dps","timer","fire","frost","zap","eye","key","map","coin","gem","voice","filter","share","copy","invite","edit","send","calendar","pin","trophy","tower","raid","find","back"}
 local grid=at(C.VirtualGrid(c,{columns=12,width=858,height=252,cellHeight=56,gap=8,
  render=function(cell,i)
   if not cell.image then
    C.Panel(cell,"surfaceContainer","compactRadius")
    cell.image=C.Sprite(cell,"clock",25);cell.image:SetPoint("CENTER")
   end
   ui:SetSprite(cell.image,glyphs[(i-1)%#glyphs+1])
  end
 }),20,66)
 grid:SetCount(10000);r.grid=grid
end)
