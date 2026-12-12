local name,A=...
local frame=CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("UPDATE_CHAT_WINDOWS")
frame:SetScript("OnEvent",function(self,event,arg)
    if event=="ADDON_LOADED" then
        if arg~=name then return end
        self:UnregisterEvent(event)
        A:LoadDB()
        A:BuildIndex()
        A:RefreshFrames()
        A:InitMinimap()
    elseif event=="PLAYER_LOGIN" then
        self:UnregisterEvent(event)
        A.loggedIn=true
        A:RefreshFrames()
        A:UpdateListening()
        A:RegisterCommands()
        A:RegisterSettings()
        if not A.cfg.welcomed then
            print("ChatBeacon  /cb · /cb help")
            A.cfg.welcomed=true
        end
    elseif A.loggedIn then
        A:RefreshFrames()
        A:RefreshUI()
    end
end)
