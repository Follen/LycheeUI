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
        liveTokens = true, materials = ns.Materials,
        utilities = { control = "bg-interactive hover:bg-interactive-hover label-content" },
    })
    local C = ui.C
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(400, 188)
    frame:SetPoint("CENTER")
    frame:EnableMouse(true)
    C.Classes(frame, "bg-canvas rounded-xl border border-line shadow-md")

    local title = C.Text(frame, zh and "月夜巡逻" or "Moon Watch", "title", "text", 304)
    title:SetPoint("TOPLEFT", 24, -23)
    local close = C.Button(frame, "×", 40, function() frame:Hide() end, { variant = "ghost" })
    close:SetPoint("TOPRIGHT", -14, -14)

    local label = C.Text(frame, zh and "夜巡装备" or "Gear and supplies", "body", "text", 220)
    label:SetPoint("LEFT", 24, 6)
    local pending = zh and "待确认" or "Pending"
    local done = zh and "已就绪" or "Ready"
    local status = C.Tag(frame, pending, { tone = "neutral" })
    status:SetPoint("RIGHT", -24, 6)

    local teal = { buttonHeight = 52, buttonRadius = 6, primary = { 0.035, 0.45, 0.39, 1 } }

    local alternate, ready = false, false
    local palette = C.Button(frame, zh and "切换配色" or "Switch theme", 108, function()
        alternate = not alternate
        if alternate then ui:SetTokens(teal) else ui:ResetTokens() end
    end, { classes = "control" })
    palette:SetPoint("BOTTOMLEFT", 24, 22)
    local action = C.Button(frame, zh and "标记就绪" or "Mark ready", 108, function(button)
        ready = not ready
        button:SetActive(ready)
        ui:SetText(button.label, ready and (zh and "撤销确认" or "Undo") or (zh and "标记就绪" or "Mark ready"))
        status:SetText(ready and done or pending)
        status:SetTone(ready and "success" or "neutral")
    end, { classes = "bg-accent hover:bg-accent-hover pressed:bg-accent-pressed label-contrast selected:bg-selected selected:hover:bg-selected-hover selected:pressed:bg-selected-pressed selected:label-content" })
    action:SetPoint("BOTTOMRIGHT", -24, 22)

    local textured = false
    local skin = C.Button(frame, zh and "切换材质" or "Texture", 108, function()
        textured = not textured
        ui:SetMaterial(action, "surface", textured and "@rock" or nil)
    end)
    skin:SetPoint("BOTTOMLEFT", 146, 22)
    MoonWatchPanel = {ui=ui, frame=frame, action=action, skin=skin, palette=palette, close=close, status=status}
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
