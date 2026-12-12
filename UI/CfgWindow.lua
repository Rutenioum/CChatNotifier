local name, addon = ...
local window

function addon:AttachSettingsWindow(panel)
    window = CreateFrame("Frame", "CCNSettingsWindow", UIParent, "BasicFrameTemplateWithInset")
    window:SetSize(780, 590)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:Hide()
    local title = window.TitleText or (window.TitleContainer and window.TitleContainer.TitleText)
    if title then title:SetText(name) end
    panel:SetParent(window)
    panel:SetPoint("TOPLEFT", 14, -32)
    panel:SetPoint("BOTTOMRIGHT", -14, 12)
    panel:SetScript("OnShow", panel.refresh)
    panel:Show()
    table.insert(UISpecialFrames, window:GetName())
end

function addon:OpenCfgWindow()
    if window then
        window:Show()
        window:Raise()
    else
        Settings.OpenToCategory(self:GetSettingsBuilder().categoryID)
    end
end

SLASH_CCNCFG1 = "/ccncfg"
SlashCmdList.CCNCFG = function() addon:OpenCfgWindow() end
