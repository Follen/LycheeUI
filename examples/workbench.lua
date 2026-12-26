-- Consumer example. Add this file to the consumer's TOC after embeds.xml.
-- The caller supplies the existing Context and parent, and owns the returned view.
local addon,ns=...
function ns.BuildWorkbench(ui,parent)
 local C,T=ui.C,ui.Theme
 local samples={12,44,28,80,62,48,49,25,30,73,55,95,58,61,90,28}
 local choices={{value="primary",color="primary"},{value="blue",color="blue"},{value="good",color="good"}}
 local icons={"go-left","go-right","role-tank","role-healer","role-dps","status-info","timer","calendar"}
 local function Init(cell)
  cell.icon=C.Sprite(cell,icons[1],T.iconButtonSize)
  cell.icon:SetPoint("CENTER")
 end
 local function Paint(cell,i)
  cell.icon:SetSprite(icons[(i-1)%#icons+1])
 end
 local function Gallery(page)
  local grid=C.VirtualGrid(page,{width=384,height=212,minWidth=40,cellHeight=40,
   initialize=Init,render=Paint})
  grid:SetPoint("TOPLEFT")
  grid:SetCount(10000)
  page.grid=grid
  function page:Release() self.grid:Release() end
 end
 local function History(page)
  local meter=C.Meter(page,{width=384,value=60,total=100,forecast=73,threshold=35})
  meter:SetPoint("TOPLEFT",0,-T.sectionGap)
  local chart=C.ColumnChart(page,{width=384,capacity=16,values=samples,max=100})
  chart:SetPoint("TOPLEFT",meter,"BOTTOMLEFT",0,-T.gap)
  local trend=C.RangePlot(page,{width=384,capacity=8,values=samples,max=100,color="blue"})
  trend:SetPoint("TOPLEFT",chart,"BOTTOMLEFT",0,-T.gap)
  function page:Update(value,forecast)
   meter:SetValue(value,100,forecast)
   samples[#samples]=value
   chart:SetValues(samples,0,100)
   trend:SetValues(samples,0,100)
  end
 end
 local function Settings(page)
  local dot=C.StatusDot(page,{color="primary"})
  dot:SetPoint("TOPLEFT",0,-T.sectionGap)
  local swatches=C.SwatchGroup(page,choices,{width=132,value="primary",
   onChange=function(token) dot:SetColor(token) end})
  swatches:SetPoint("LEFT",dot,"RIGHT",T.sectionGap,0)
  local state=C.StateView(page,{width=384})
  state:SetPoint("BOTTOMLEFT")
  local edit=C.ValidatedInput(page,{width=384,placeholder="输入名称",hint="回车提交，Esc 撤销",
   validate=function(s) if not s:match("%S") then return "请先填写名称" end end,
   onCommit=function(s) state:SetState("success","已保存",s) end})
  edit:SetPoint("TOPLEFT",0,-T.buttonHeight)
  page.edit=edit
  function page:Release() self.edit:Release();swatches:Release();state:Release() end
 end
 local tabs=C.Tabs(parent,{
  {value="gallery",label="图标",build=Gallery},
  {value="history",label="趋势",build=History},
  {value="settings",label="设置",build=Settings},
 },{width=384,height=270})
 tabs:SetPoint("CENTER")
 return tabs
end
