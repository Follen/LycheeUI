local addon, ns = ...
local L = assert(ns.LycheeUI or _G.LycheeUI2)
assert(L.version >= 20105)
local ui = L:CreateContext({
    addon = addon,
    media = not ns.LycheeUI and L.media or nil,
    liveColors = true,
})
local C = ui.C
local box = CreateFrame("Frame", nil, UIParent)
box:SetSize(340, 100)
box:SetPoint("CENTER")
C.Classes(box, "bg-canvas rounded-xl shadow-md")
local status = C.Tag(box, "Ready", {tone = "success", icon = "mono-confirm"})
status:SetPoint("LEFT", 24, 0)
local enabled = false
local action = C.Button(box, "Enable", 138, function(button)
    enabled = not enabled
    button:SetActive(enabled)
    status:SetTone(enabled and "brand" or "success")
    status:SetText(enabled and "Active" or "Ready")
end, {
    classes = "bg-interactive hover:bg-interactive-hover selected:bg-selected selected:hover:bg-selected-hover selected:pressed:bg-selected-pressed label-content",
})
action:SetPoint("RIGHT", -24, 0)
box:SetScript("OnHide", function() ui:Hide() end)
box:SetScript("OnShow", function() ui:Resume() end)
ns.ui, ns.box, ns.action, ns.status = ui, box, action, status
