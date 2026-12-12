local _, A = ...
local L, secret = A.L, A.secret

local aliases = {
    General = "GEN", Trade = "TR", LocalDefense = "LD", ["Local Defense"] = "LD",
    LookingForGroup = "LFG", WorldDefense = "WD",
}

function A:Channel(display)
    if secret(display) or type(display) ~= "string" then return "" end
    if not self.cfg.shorten then return display end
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

function A:FormatColors(format)
    local default = format:match("<<(%x%x%x%x%x%x)>>")
    local reset = default and ("|cFF" .. default) or "|r"
    format = format:gsub("<<%x%x%x%x%x%x>>", reset):gsub("<>", reset)
    return (format:gsub("<(%x%x%x%x%x%x)>", "|cFF%1"))
end

local function colorBefore(format, token)
    local pos = format:find(token, 1, true)
    if not pos then return "|r" end
    local color = "|r"
    for code in format:sub(1, pos-1):gmatch("|([cr]%x*)") do
        if code:sub(1,1) == "r" then color = "|r"
        elseif #code >= 9 then color = "|" .. code:sub(1,9) end
    end
    return color
end

function A:RefreshColors()
    local cfg = self.cfg
    local format = self:FormatColors(cfg.outputFormat)
    self.mscolor = colorBefore(format, "{MS}")
    self.mfcolor = colorBefore(format, "{MF}")
    self.mecolor = colorBefore(format, "{ME}")
    self.sendercolor = colorBefore(format, "{P}")
end

function A:FormNotifyMsg(search, source, from, msg, searchstart, searchend, guid, hits, format)
    local formed = self:FormatColors(format or self.cfg.outputFormat)
    local cfg = self.cfg
    local short = self:DisplayName(from)
    local player = string.format("|Hplayer:%s|h%s|h", from, short)
    if cfg.classColor and guid and GetPlayerInfoByGUID and RAID_CLASS_COLORS then
        local _, class = GetPlayerInfoByGUID(guid)
        local color = not secret(class) and RAID_CLASS_COLORS[class]
        if color and color.colorStr then player = "|c"..color.colorStr..player..self.sendercolor end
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
            msg = msg:sub(1,a-1)..self.mfcolor..msg:sub(a,b)..self.mecolor..msg:sub(b+1)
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

function A:FrameOptions()
    local info=FCF_GetChatWindowInfo or GetChatWindowInfo
    local list={}
    for i=1,NUM_CHAT_WINDOWS or 10 do
        local frame=_G["ChatFrame"..i]
        if frame and frame.AddMessage then
            local title,shown,docked
            if info then
                local label,_,_,_,_,_,visible,_,attached=info(i)
                title,shown,docked=label,visible,attached
            end
            if i==1 or not info or shown or docked then
                if type(title)~="string" or title=="" or title=="NOTSET!" then
                    title=type(frame.name)=="string" and frame.name~="" and frame.name or L.window
                end
                list[#list+1]={i,i..". "..title}
            end
        end
    end
    if #list==0 then list[1]={1,"1. "..L.window} end
    return list
end

function A:RefreshFrames()
    self.frames=self:FrameOptions()
    self.target=1
    for _,entry in ipairs(self.frames) do
        if entry[1]==self.cfg.chatFrame then self.target=entry[1] end
    end
end

function A:PlaySound()
    local sound=self.sounds[self.cfg.sound]
    if not sound or not sound[1] or not PlaySound then return end
    local id=SOUNDKIT and SOUNDKIT[sound[1]] or sound[2]
    if id then PlaySound(id,"Master") end
end

function A:PostNotification(text)
    local frame=_G["ChatFrame"..self.target]
    if not frame or not frame.AddMessage then frame=DEFAULT_CHAT_FRAME or ChatFrame1 end
    if not frame or strtrim(text)=="" then return false end
    frame:AddMessage(text)
    self:PlaySound()
    if FCF_StartAlertFlash then FCF_StartAlertFlash(frame) end
    return true
end

function A:Preview(format)
    local first,last=L.sample:find(L.keyword,1,true)
    return self:FormNotifyMsg(L.keyword,L.channel,L.player,L.sample,first,last,nil,nil,format)
end
