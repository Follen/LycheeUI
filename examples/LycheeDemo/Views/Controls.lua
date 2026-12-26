local _,ns=...
local ui,frame=ns.ui,ns.frame
local C=ui.C
local title=C.Text(frame,"LycheeUI", "title","text")
title:SetPoint("TOPLEFT",20,-16)
local selected=false
local function toggle(b)
 selected=not selected
 b:SetActive(selected)
end
local button=C.Button(frame,"Select",118,toggle,{
 classes={"action","selected:hover:bg-accent selected:pressed:bg-accent-pressed","@360/demo:w-160"},
})
button:SetPoint("BOTTOMLEFT",20,16)
local alternate=false
local blue={demoAccent={.36,.62,1,1}}
local reset={demoAccent=false}
local color=C.Button(frame,"Color",104,function()
 alternate=not alternate
 ui:SetColors(alternate and blue or reset)
end,{classes="chip hover:bg-field @max-318/demo:w-80"})
color:SetPoint("LEFT",button,"RIGHT",8,0)
local close=C.Button(frame,"×",40,function() frame:Hide() end,{classes="chip hover:bg-danger"})
close:SetPoint("BOTTOMRIGHT",-20,16)
frame:SetScript("OnHide",function() ui:Hide() end)
frame:SetScript("OnShow",function() ui:Resume() end)
function ns.SetLabelTone(tone)
 C.Classes(title,"text-"..tone)
end
ns.button,ns.label,ns.color=button,title,color
