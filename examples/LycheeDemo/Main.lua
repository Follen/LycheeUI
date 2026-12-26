local addon,ns=...
local L=assert(ns.LycheeUI or _G.LycheeUI2,"Install LycheeUI or embed the library in this addon")
local ui=L:CreateContext({
 addon=addon,media=not ns.LycheeUI and L.media or nil,
 liveColors=true,styleStats=ns.debugStyles,reducedMotion=ns.reducedMotion,
 themeDefaults={demoAccent={.22,.82,.70,1}},
 utilities={
  chip="rounded-full h-36 bg-card label-content",
  action="chip hover:bg-field selected:bg-$demoAccent selected:label-contrast",
 },
})
local frame=CreateFrame("Frame",nil,UIParent)
frame:SetSize(380,108)
frame:SetPoint("CENTER")
ui.C.Container(frame,"demo")
ui.C.Classes(frame,"bg-canvas rounded-xl border border-line shadow-md")
ns.ui,ns.frame=ui,frame
