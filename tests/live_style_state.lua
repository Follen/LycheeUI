local S=dofile("tests/stubs.lua");S.Install()
local ns={};dofile("tests/load.lua")("Live",ns)
local L=ns.LycheeUI
local ui=L:CreateContext({liveColors=true,reducedMotion=true})
local C,T=ui.C,ui.Theme
local host=CreateFrame("Frame",nil,UIParent);host:SetSize(440,300)
local green={.18,.65,.26,.8}
local pink={.83,.19,.45,.73}
local function matches(object,expected)
 local r,g,b,a=(object.GetTextColor or object.GetVertexColor)(object)
 assert(r==expected[1] and g==expected[2] and b==expected[3] and a==expected[4],
  table.concat({r,g,b,a},",").." expected "..table.concat(expected,","))
end
for _,kind in ipairs({"text","texture","glyph"}) do
 ui:ResetColors()
 local f
 if kind=="text" then f=C.Text(host,"A","body","text")
 elseif kind=="glyph" then f=C.Glyph(host,"mono-confirm",16,T.text)
 else f=C.Icon(host,20);L._VertexColor(f,T.text) end
 local o=f._lycheeTexture or f
 matches(o,T.text)
 C.Classes(f,"selected:text-primary")
 C.SetElementState(f,"selected",true)
 ui:SetColors({primary=green,text=pink})
 matches(o,green)
 C.SetElementState(f,"selected",false)
 matches(o,pink)
 ui:ResetColors()
 matches(o,T.text)
 C.Classes(f,"text-primary")
 ui:SetColors({primary=pink})
 matches(o,pink)
 C.ReleaseElement(f)
 matches(o,T.text)
 ui:SetColors({primary=green,text=pink})
 matches(o,pink)
 ui:ResetColors()
 matches(o,T.text)
 C.Classes(f,"text-primary")
 ui:SetColors({primary=pink})
 local writer=o.SetTextColor or o.SetVertexColor
 writer(o,unpack(green))
 C.ReleaseElement(f)
 matches(o,green)
 ui:ResetColors()
 matches(o,green)
end
local icon=C.Icon(host,16)
local style=C.Style(icon,{style={root={color="primary",alpha=.43}}})
ui:SetColors({primary=pink})
style:Apply(true)
matches(icon,{pink[1],pink[2],pink[3],.43})
assert(T.primary[4]==pink[4])
style:Release()
assert(T.primary[4]==pink[4])
print("Live style state restoration, external color writes and opacity passed")
