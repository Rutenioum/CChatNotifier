local _, A=...
local L=A.L
A.commands="/cb   /cb rules   /cb overview   /cb general   /cb notify   /cbcfg   /cb help\n/cb add ".."…   /cb on   /cb off   /cb test   /cb status   /cb frames"

function A:State()
    if not self.cfg.enabled then return L.off end
    return L[self.mode or "idle"]
end

function A:Stats()
    local idx=self.index
    return L.counts:format(#idx.rows,idx.active,idx.paused)
end

function A:Status()
    local c=self.cfg
    return table.concat({
        "ChatBeacon "..self.version.."   ·   "..self.interface,
        self:State().."   ·   "..self:Stats(),
        L.blocks.."  "..#self.index.exclusions.."     "..L.invalid.."  "..self.index.invalid,
        L.matchMode.."  "..L[c.matchMode],
        L.antiSpamMode.."  "..L[c.antiSpamMode].."   "..c.antiSpamWindow.." s",
        L.chatFrame.."  "..c.chatFrame..(c.chatFrame~=self.target and " → "..self.target or ""),
        L.sound.."  "..L[c.sound],
    },"\n")
end

local function handle(input)
    local cmd,arg=strtrim(input or ""):match("^(%S*)%s*(.*)$")
    cmd=cmd:lower()
    if cmd=="" or cmd=="rules" then A:ShowUI("rules")
    elseif cmd=="general" or cmd=="notify" or cmd=="overview" then A:ShowUI(cmd)
    elseif cmd=="config" or cmd=="options" then A:ShowUI("general")
    elseif cmd=="add" then
        local ok,err=A:SaveRule(arg)
        print("ChatBeacon · "..(ok and L.added.." "..arg or L[err]))
    elseif cmd=="on" or cmd=="off" then
        A:SetOption("enabled",cmd=="on")
        print("ChatBeacon · "..A:State())
    elseif cmd=="test" then A:PostNotification(A:Preview())
    elseif cmd=="status" then print(A:Status())
    elseif cmd=="frames" then
        A:RefreshFrames()
        print(L.chatFrame.."  "..A.cfg.chatFrame.." → "..A.target)
        for _,item in ipairs(A.frames) do print((item[1]==A.target and "* " or "  ")..item[2]) end
    else A:ShowUI("help") end
end

local function bind(used,key,commands,fn)
    local count=0
    for _,cmd in ipairs(commands) do
        if not used[cmd] then
            count=count+1
            _G["SLASH_"..key..count]=cmd
        end
    end
    if count>0 then SlashCmdList[key]=fn end
end

function A:RegisterCommands()
    local used={}
    for k,v in pairs(_G) do
        if type(k)=="string" and k:match("^SLASH_") and not self.secret(v)
            and type(v)=="string" then used[v:lower()]=true end
    end
    bind(used,"CHATBEACON",{"/cb","/chatbeacon","/ccn"},handle)
    bind(used,"CHATBEACONCFG",{"/cbcfg","/ccncfg"},function() handle("config") end)
end
