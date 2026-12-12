local name, addon = ...
local L = addon:GetLocalization()
local frame = CreateFrame("Frame")
local cache, lastSeen = {}, {}
local secret = issecretvalue or function() return false end

local unlimited = GetBuildInfo and select(4, GetBuildInfo()) == 16001

local function DisplayName(author)
    if unlimited then return author end
    return author:match("^[^-]+") or author
end

local function ReadGUID(value)
    if not secret(value) and type(value) == "string" and value ~= "" then return value end
end

local aliases = {
    General = "GEN", Trade = "TR", LocalDefense = "LD", ["Local Defense"] = "LD",
    LookingForGroup = "LFG", WorldDefense = "WD",
}

local function ShortChannel(display)
    if secret(display) or type(display) ~= "string" then return "" end
    local clean = strtrim((display:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    local rest, numbered = clean:gsub("^%d+%.%s*", "")
    local base, region = rest:match("^(.-)%s+%-%s+(.+)$")
    base = base or rest
    if base:match("^大脚世界频道") or base:match("^大脚%d*$") then return "大脚" end
    if base:match("^寻求组队") or base:match("^组队%d*$") then return "组队" end
    if base:find("交易", 1, true) then return "交易" end
    if numbered > 0 then
        if aliases[base] then return aliases[base] end
        if region then return (region:gsub("%s+%d+$", "")) end
    end
    return rest
end

-- Compile enabled entries once per list change. Pure exclusions apply to all rows.
local function Rules()
    if cache.groups then return cache end
    cache = {groups = {}, exclusions = {}}
    for _, row in pairs(CChatNotifier_data) do
        if row.active then
            for _, word in ipairs(row.words) do
                for part in word:gsub("%s+or%s+", ","):gmatch("[^,]+") do
                    local group = {word = word, required = {}, excluded = {}}
                    for sign, raw in part:gmatch("([&+%-]?)([^&+%-]+)") do
                        local term = strtrim(raw)
                        if term ~= "" then
                            local list = sign == "-" and group.excluded or group.required
                            list[#list+1] = term
                        end
                    end
                    if #group.required > 0 then
                        table.insert(cache.groups, group)
                    else
                        for _, term in ipairs(group.excluded) do
                            table.insert(cache.exclusions, term)
                        end
                    end
                end
            end
        end
    end
    return cache
end

-- Keep byte offsets in the original message. Never highlight across control codes.
local hidden = {"|A.-|a", "|H.-|h", "|T.-|t", "|c%x%x%x%x%x%x%x%x", "|[hr]"}
local function HiddenRanges(msg)
    local ranges = {}
    if not msg:find("|", 1, true) then return ranges end
    for _, pattern in ipairs(hidden) do
        local pos = 1
        while true do
            local first, last = msg:find(pattern, pos)
            if not first then break end
            ranges[#ranges+1] = {first, last}
            pos = last + 1
        end
    end
    return ranges
end

local function Find(text, term, ranges)
    local pos = 1
    while pos <= #text do
        local ok, first, last = pcall(string.find, text, term, pos)
        if not ok then return false end
        if not first or last < first then return nil end
        local nextPos
        for _, r in ipairs(ranges) do
            if first <= r[2] and last >= r[1] then
                nextPos = r[2] + 1
                break
            end
        end
        if not nextPos then return first, last end
        if term:sub(1,1) == "^" then return nil end
        pos = nextPos
    end
end

local function MatchGroup(group, text, ranges)
    for _, term in ipairs(group.excluded) do
        if Find(text, term, ranges) ~= nil then return end
    end
    local hits = {}
    for _, term in ipairs(group.required) do
        local first, last = Find(text, term, ranges)
        if not first then return end
        hits[#hits+1] = {first, last}
    end
    table.sort(hits, function(a,b) return a[1] < b[1] end)
    return hits
end

--- Add new entry to the list
-- @param search The string to search for
function addon:AddToList(search)
    local ntable = {
        active = true,
        words = {}
    };
    
    for found in string.gmatch(search, "([^,]+)") do
        table.insert(ntable.words, strtrim(found):lower());
    end

    CChatNotifier_data[search] = ntable;
    cache = {}
    addon:MainUI_UpdateList();
end

--- Remove entry from list
-- @param search The string to remove
function addon:RemoveFromList(search)
    CChatNotifier_data[search] = nil;
    cache = {}
    addon:MainUI_UpdateList();
end

--- Toggle entry active state
-- @param search The search string to toggle
-- @return the new state
function addon:ToggleEntry(search)
    if CChatNotifier_data[search] ~= nil then
        cache = {}
        CChatNotifier_data[search].active = not CChatNotifier_data[search].active;
        return CChatNotifier_data[search].active;
    end
    return false;
end

--- Clear the whole list
function addon:ClearList()
    wipe(CChatNotifier_data);
    cache = {}
    addon:MainUI_UpdateList();
end

--- Form notification msg from msg format template
-- @param search The found keyword
-- @param source The source of the message
-- @param from The player it is from
-- @param msg The message from chat
-- @param searchstart Start position of found keyword in message
-- @param searchend End position of found keyword in message
-- @return The finished message string
function addon:FormNotifyMsg(search, source, from, msg, searchstart, searchend, guid, hits)
    local formed = self:FormatColors(CChatNotifier_settings.outputFormat)
    local cfg = CChatNotifier_settings
    local short = DisplayName(from)
    local player = string.format("|Hplayer:%s|h%s|h", from, short)
    if cfg.classColor and guid and GetPlayerInfoByGUID and RAID_CLASS_COLORS then
        local _, class = GetPlayerInfoByGUID(guid)
        local color = not secret(class) and RAID_CLASS_COLORS[class]
        if color and color.colorStr then player = "|c"..color.colorStr..player..cfg.sendercolor end
    end

    -- Merge overlapping terms, then insert extra highlights from right to left.
    if hits then
        local merged = {}
        for _, hit in ipairs(hits) do
            local prev = merged[#merged]
            if prev and hit[1] <= prev[2] then
                prev[2] = math.max(prev[2], hit[2])
            else
                merged[#merged+1] = hit
            end
        end
        for i = #merged, 2, -1 do
            local a,b = unpack(merged[i])
            msg = msg:sub(1,a-1)..cfg.mfcolor..msg:sub(a,b)..cfg.mecolor..msg:sub(b+1)
        end
        searchstart, searchend = unpack(merged[1])
    end
    local h, m = GetGameTime()
    local fields = {
        K = search, S = source, P = player, T = string.format("%02d:%02d", h, m),
        MS = msg:sub(1, searchstart-1), MF = msg:sub(searchstart, searchend),
        ME = msg:sub(searchend+1),
    }
    return (formed:gsub("{(%u+)}", fields))
end

function addon:PostNotification(text, frameNum)
    local target = _G["ChatFrame"..frameNum] or DEFAULT_CHAT_FRAME
    if strtrim(text) == "" then return self:PrintError(L["ERR_NOTIFY_FORMAT_MISSING"]) end
    if not target then return end
    target:AddMessage(text)
    local id = CChatNotifier_settings.soundId
    if type(id) == "number" and PlaySound then
        PlaySound(id, "Master")
    elseif type(id) == "string" and id ~= "" and PlaySoundFile then
        PlaySoundFile(id, "Master")
    end
    if FCF_StartAlertFlash then FCF_StartAlertFlash(target) end
end

-- One chat event can pass through multiple subscribed chat frames.
local recent, order, cursor = {}, {}, 1
local function RememberLine(key)
    if not key then return end
    local old = order[cursor]
    if old then recent[old] = nil end
    order[cursor], recent[key] = key, true
    cursor = cursor % 128 + 1
end

local cleanupAt = 0
local function SearchMessage(event, msg, author, language, channel, _, _, _, _, _, _, lineID, guid)
    local cfg = CChatNotifier_settings
    if not cfg.isActive or secret(msg) or secret(author) or type(msg) ~= "string"
        or type(author) ~= "string" then return end
    local lineKey
    if not secret(lineID) and type(lineID) == "number" and lineID > 0 then
        lineKey = event .. ":" .. lineID
        if recent[lineKey] then return end
    end
    guid = ReadGUID(guid)
    local short = DisplayName(author)
    local ownGUID = unlimited and guid and UnitGUID and ReadGUID(UnitGUID("player"))
    if ownGUID then
        if guid == ownGUID then return end
    else
        local me = UnitName("player")
        if not secret(me) and short == me then return end
    end
    local ignored = GlobalIgnoreDB and GlobalIgnoreDB.ignoreList
    if type(ignored) == "table" then
        for _, value in pairs(ignored) do
            if not secret(value) and value == author then return end
        end
    end
    local now = GetTime()
    if now >= cleanupAt then
        for player, entry in pairs(lastSeen) do
            if now - entry.time >= cfg.antiSpamWindow then lastSeen[player] = nil end
        end
        cleanupAt = now + 60
    end
    -- Keep the full-name index usable when a later event lacks a readable GUID.
    local guidKey = unlimited and guid and ("guid:" .. guid)
    local previous = guidKey and lastSeen[guidKey] or lastSeen[short]
    if previous and (not guidKey or not previous.guidKey or previous.guidKey == guidKey)
        and now - previous.time < cfg.antiSpamWindow then return end

    local rules = Rules()
    if #rules.groups == 0 then return end
    local text, ranges = msg:lower(), HiddenRanges(msg)
    for _, term in ipairs(rules.exclusions) do
        if Find(text, term, ranges) then return end
    end
    for _, group in ipairs(rules.groups) do
        local hits = MatchGroup(group, text, ranges)
        if hits then
            local source = event == "CHAT_MSG_CHANNEL" and ShortChannel(channel) or L["VICINITY"]
            RememberLine(lineKey)
            local entry = {time = now, guidKey = guidKey}
            lastSeen[short] = entry
            if guidKey then lastSeen[guidKey] = entry end
            addon:PostNotification(addon:FormNotifyMsg(group.word, source, author, msg,
                hits[1][1], hits[1][2], guid, hits), cfg.chatFrame)
            return
        end
    end
end

local function ChatFilter(_, event, ...)
    SearchMessage(event, ...)
    return false
end

local events = {"CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_CHANNEL"}
local mode
local function UpdateAddonState()
    local active = CChatNotifier_settings.isActive
    if active and not mode then
        mode = ChatFrame_AddMessageEventFilter and ChatFrame_RemoveMessageEventFilter and "filter" or "event"
        for _, event in ipairs(events) do
            if mode == "filter" then ChatFrame_AddMessageEventFilter(event, ChatFilter)
            else frame:RegisterEvent(event) end
        end
    elseif not active and mode then
        for _, event in ipairs(events) do
            if mode == "filter" then ChatFrame_RemoveMessageEventFilter(event, ChatFilter)
            else frame:UnregisterEvent(event) end
        end
        mode = nil
    end
    addon:MinimapButtonUpdate()
end

function addon:ToggleAddon()
    CChatNotifier_settings.isActive = not CChatNotifier_settings.isActive
    UpdateAddonState()
end

frame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        if (...) ~= name then return end
        self:UnregisterEvent(event)
        addon:SetupSettings()
        addon:MainUI_UpdateList()
        if CChatNotifier_settings.firstStart then
            addon:MainUI_OpenList()
            print(L["FIRST_START_MSG"])
            CChatNotifier_settings.firstStart = false
        end
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent(event)
        UpdateAddonState()
    else
        SearchMessage(event, ...)
    end
end)
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")

SLASH_CCHATNOTIFIER1 = "/ccn";
SlashCmdList["CCHATNOTIFIER"] = function(arg)
    addon:MainUI_OpenList();
end;


------------------------------------------------
-- Helper
------------------------------------------------

--- Print error message (red)
-- @param msg The message to print
function addon:PrintError(msg)
    print("|cFFFF3333" .. name .. ": " .. msg:gsub("|r", "|cFFFF3333"));
end