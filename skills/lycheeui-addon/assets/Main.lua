-- Example local state only. It never announces readiness to a group.
local addon, ns = ...
local L = assert(ns.LycheeUI or _G.LycheeUI2, "Load LycheeUI 2.x before Main.lua")
local commandKey = addon:upper() .. "_LYCHEE_PANEL"
local panel

local function createPanel()
    local locale = GetLocale()
    local zh = locale == "zhCN" or locale == "zhTW"
    local ui = L:CreateContext({
        addon = addon,
        media = not ns.LycheeUI and L.media or nil,
        liveColors = true,
        utilities = { control = "rounded-full bg-interactive hover:bg-interactive-hover label-content" },
    })
    local C = ui.C
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(400, 188)
    frame:SetPoint("CENTER")
    frame:EnableMouse(true)
    C.Classes(frame, "bg-canvas rounded-xl border border-line shadow-md")

    local title = C.Text(frame, zh and "出发前检查" or "Preflight", "title", "text", 304)
    title:SetPoint("TOPLEFT", 24, -23)
    local close = C.Button(frame, "×", 40, function() frame:Hide() end, { variant = "ghost" })
    close:SetPoint("TOPRIGHT", -14, -14)

    local label = C.Text(frame, zh and "装备与补给" or "Gear and supplies", "body", "text", 220)
    label:SetPoint("LEFT", 24, 6)
    local pending = zh and "待确认" or "Pending"
    local done = zh and "已就绪" or "Ready"
    local status = C.Tag(frame, pending, { tone = "neutral" })
    status:SetPoint("RIGHT", -24, 6)

    local teal = { primary = { 0.035, 0.45, 0.39, 1 } }
    local original = { primary = false }
    local alternate, ready = false, false
    local palette = C.Button(frame, zh and "切换配色" or "Switch theme", 156, function()
        alternate = not alternate
        ui:SetColors(alternate and teal or original)
    end, { classes = "control" })
    palette:SetPoint("BOTTOMLEFT", 24, 22)
    local action = C.Button(frame, zh and "标记就绪" or "Mark ready", 180, function(button)
        ready = not ready
        button:SetActive(ready)
        ui:SetText(button.label, ready and (zh and "撤销确认" or "Undo") or (zh and "标记就绪" or "Mark ready"))
        status:SetText(ready and done or pending)
        status:SetTone(ready and "success" or "neutral")
    end, { classes = "rounded-full bg-accent hover:bg-accent-hover pressed:bg-accent-pressed label-contrast selected:bg-selected selected:hover:bg-selected-hover selected:pressed:bg-selected-pressed selected:label-content" })
    action:SetPoint("BOTTOMRIGHT", -24, 22)

    frame:SetScript("OnHide", function() ui:Hide() end)
    frame:SetScript("OnShow", function() ui:Resume() end)
    return frame
end

-- The first command constructs the view. Later commands reuse its state.
_G["SLASH_" .. commandKey .. "1"] = "/" .. addon:lower()
SlashCmdList[commandKey] = function()
    if not panel then
        panel = createPanel()
    else
        panel:SetShown(not panel:IsShown())
    end
end
