local _, A = ...
local L, secret = A.L, A.secret

local frame=CreateFrame("Frame")
local unlimited = A.interface == 16001

function A:DisplayName(author)
    if unlimited then return author end
    return author:match("^[^-]+") or author
end

local function ReadGUID(value)
    if not secret(value) and type(value) == "string" and value ~= "" then return value end
end

local function SearchMessage(event, msg, author, language, channel, _, _, _, _, _, _, lineID, guid)
    local cfg = A.cfg
    if not cfg.enabled or secret(msg) or secret(author) or type(msg) ~= "string"
        or type(author) ~= "string" then return end
    local seen,lineKey=A:SeenLine(event,lineID)
    if seen then return end
    guid = ReadGUID(guid)
    local short = A:DisplayName(author)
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
    local now,text=GetTime(),msg:lower()
    local blocked,byName,byID=A:Throttled(unlimited and short or author,guid,text,now)
    if blocked then return end
    local word,hits=A:Match(msg,text)
    if not hits then return end
    local source=event=="CHAT_MSG_CHANNEL" and A:Channel(channel) or L.nearby
    local formatted=A:FormNotifyMsg(word,source,author,msg,hits[1][1],hits[1][2],guid,hits)
    if A:PostNotification(formatted) then A:Remember(lineKey,now,byName,byID) end
end

frame:SetScript("OnEvent",function(_,event,...) SearchMessage(event,...) end)

local function ChatFilter(_, event, ...)
    SearchMessage(event, ...)
    return false
end

local events = {"CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_CHANNEL"}
local mode
function A:UpdateListening()
    local active = self.loggedIn and self.cfg.enabled and #self.index.groups>0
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
    self.mode=mode
    self:MinimapButtonUpdate()
end
