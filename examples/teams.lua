local addon, ns = ...
local LycheeUI = assert(ns.LycheeUI)
assert(LycheeUI.version >= 20105)
local window = CreateFrame("Frame", nil, UIParent)
window:SetSize(380, 240)
window:SetPoint("CENTER")
window:Hide()

local ctx = LycheeUI:CreateContext({
    addon = addon,
    parent = window,
    themeDefaults = {contentInset=16, actionWidth=96},
})
ctx:SetWindow(window)
local C, T = ctx.C, ctx.Theme
C.Panel(window, "panel", "panelRadius")
local title = C.Text(window, "队伍", "titleFontSize", "text")
title:SetPoint("TOPLEFT", T.contentInset, -T.contentInset)

local close = C.Button(window, "关闭", T.actionWidth, function()
    window:Hide()
end, {variant="compact"})
close:SetPoint("TOPRIGHT", -T.contentInset, -T.contentInset)
window:HookScript("OnHide", function() ctx:Hide() end)

local list = C.List(window, window:GetWidth()-2*T.contentInset,
                    160, T.listRowHeight)
list:SetPoint("BOTTOMLEFT", T.contentInset, T.contentInset)
local data = {}
local function render(row, key)
    local item = data[key]
    ctx:SetText(row.title, item.name)
    ctx:SetText(row.meta, item.note or "")
end
function ns.ShowTeams(keys, records, changedKeys)
    data = records
    if not window:IsShown() then
        ctx:Resume()
        list:SetItems(keys, render)
        window:Show()
    else
        list:SetItems(keys, render, changedKeys)
    end
end
function ns.HideTeams()
    window:Hide()
end
