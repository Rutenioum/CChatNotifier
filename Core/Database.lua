local name, A = ...
A.version = "2.1.0"
A.interface = GetBuildInfo and select(4, GetBuildInfo()) or 0
A.secret = issecretvalue or function() return false end
A.sounds = {
    none={}, tell={"TELL_MESSAGE",3081}, invite={"IG_PLAYER_INVITE",880},
    raid={"RAID_WARNING",8959}, ready={"READY_CHECK",8960},
    quest={"IG_QUEST_LIST_COMPLETE",878}, ping={"MAP_PING",3175},
}
A.defaults = {
    enabled=true, language="auto", matchMode="literal", antiSpamMode="sender_message",
    antiSpamWindow=45, chatFrame=1, sound="tell", classColor=true, shorten=true,
    showMinimapButton=true, snapToMinimap=true, outputFormat="", width=480, height=440,
}
local modes = {sender=true, sender_message=true, message=true}

function A:LoadDB()
    if type(ChatBeaconDB) ~= "table" then ChatBeaconDB={} end
    local db = ChatBeaconDB
    db.schemaVersion = 1
    if type(db.settings) ~= "table" then db.settings={} end
    if type(db.rules) ~= "table" then db.rules={} end
    self.cfg, self.rules = db.settings, db.rules
    local cfg = self.cfg
    for k,v in pairs(self.defaults) do
        if type(cfg[k]) ~= type(v) then cfg[k]=v end
    end
    if not self.sounds[cfg.sound] then cfg.sound="tell" end
    if not modes[cfg.antiSpamMode] then cfg.antiSpamMode="sender_message" end
    if cfg.matchMode ~= "pattern" then cfg.matchMode="literal" end
    cfg.antiSpamWindow=math.max(0, math.min(300, math.floor(cfg.antiSpamWindow)))
    if cfg.chatFrame < 1 or cfg.chatFrame ~= math.floor(cfg.chatFrame) then cfg.chatFrame=1 end
    if not self.locales[cfg.language] then cfg.language="auto" end
    self:SelectLocale(cfg.language)
    for key,row in pairs(db.rules) do
        if type(key) ~= "string" or type(row) ~= "table" then
            db.rules[key]=nil
        else
            row.enabled=row.enabled~=false
        end
    end
    self:RefreshColors()
end

function A:Changed()
    self:BuildIndex()
    self:UpdateListening()
    if self.RefreshUI then self:RefreshUI() end
end

function A:SetOption(key, value)
    local cfg=self.cfg
    if cfg[key]==value then return end
    cfg[key]=value
    if key=="matchMode" or key=="antiSpamMode" or key=="antiSpamWindow" then
        self:ResetSpam()
    end
    if key=="outputFormat" then self:RefreshColors() end
    if key=="matchMode" then return self:Changed() end
    if key=="enabled" then self:UpdateListening() end
    if key=="snapToMinimap" then
        if value then self:MinimapButtonSnap() end
        cfg.mapX,cfg.mapY=self.W.offset(self.MinimapButton,value and Minimap or UIParent)
    end
    self:RefreshUI()
end
