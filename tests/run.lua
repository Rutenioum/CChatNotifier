-- Run from the addon directory with Lua 5.1.
local function noop() end
local function widget()
    return setmetatable({Text={}, scripts={}, events={}}, {__index=function(_,k)
        if k == "CreateTexture" or k == "CreateFontString" then return widget end
        if k == "SetScript" then return function(self,key,v) self.scripts[key]=v end end
        if k == "RegisterEvent" then return function(self,e) self.events[e]=true end end
        if k == "UnregisterEvent" then return function(self,e) self.events[e]=nil end end
        if k == "GetName" then return function() return "CCNSettingsWindow" end end
        if k:match("^Get") then return function() return 20 end end
        return noop
    end})
end
local frames = {}
function CreateFrame()
    local f = widget()
    frames[#frames+1] = f
    f.Text = widget()
    f.TitleText = widget()
    return f
end
function strtrim(s) return s:match("^%s*(.-)%s*$") end
function wipe(t) for k in pairs(t) do t[k]=nil end end
function UnitName() return "Me" end
function GetLocale() return "zhCN" end
function GetGameTime() return 9,5 end
local now = 100
function GetTime() return now end
function GetChatWindowInfo() return "Main", nil,nil,nil,nil,nil,true end
local secretValue = {}
function issecretvalue(v) return v == secretValue end
NUM_CHAT_WINDOWS, UISpecialFrames, SlashCmdList = 1, {}, {}
SOUNDKIT = {TELL_MESSAGE=3081}
local output, audio
ChatFrame1 = {AddMessage=function(_,s) assert(not output) output=s end}
function PlaySound(id) audio=id end
function PlaySoundFile(path) audio=path end
local event = "CHAT_MSG_CHANNEL"
local addon = {MainUI_UpdateList=noop, MainUI_OpenList=noop, MinimapButtonUpdate=noop}
local main
for line in io.lines("CChatNotifier.toc") do
    local file = line:match("^([^#%s]+%.lua)")
    if file then
        local chunk = assert(loadfile(file))
        if not file:match("^UI/") or file == "UI/CfgWindow.lua" then
            chunk("CChatNotifier", addon)
            if file == "main.lua" then main=frames[#frames] end
        end
    end
end
local cfg = {firstStart=false, version="1.1", outputFormat="<ff66ff>[{T}] [{P}]: <ffffaa>{MS}<00ff00>{MF}<ffffaa>{ME}"}
CChatNotifier_settings = cfg
local dispatch = main.scripts.OnEvent
dispatch(main,"ADDON_LOADED","CChatNotifier")
assert(cfg.version=="1.2" and cfg.outputFormat:find("{S}"))
SlashCmdList.CCNCFG()
addon:GetSettingsBuilder():refresh()
dispatch(main,"PLAYER_LOGIN")
assert(main.events[event])
local function send(msg,channel,user)
    output,audio=nil,nil
    now=now+46
    local args = {msg,user or "Other","",channel or "1. 大脚世界频道85"}
    if main.events[event] then dispatch(main,event,unpack(args))
    else assert(filters[event](nil,event,unpack(args))==false) end
    return output
end
addon:AddToList("血色 + 自强-AA OR 祖尔&任务")
assert(send("自强血色50%"):find("50%%") and audio==3081)
assert(not send("自强血色aa"))
assert(send("祖尔任务"))
assert(not send("血色任务"))
addon:AddToList("-代练")
assert(not send("自强血色代练"))
addon:ToggleEntry("-代练")
assert(send("自强血色代练"))
addon:ClearList()
addon:AddToList("[,123,abc,血色")
assert(not send("|Hitem:123|h[装备]|h |T123|t |cff123456内容|r"))
assert(send("|Hitem:123|h[装备]|h 123"))
for raw, short in pairs({
    ["1. 大脚世界频道85"]="大脚", ["大脚世界频道85"]="大脚",
    ["2. 寻求组队85"]="组队", ["寻求组队85"]="组队",
    ["3. 大脚世界频道86"]="大脚", ["4. 寻求组队008"]="组队",
    ["2. |cff123456组队|r"]="组队", ["1. 大脚85"]="大脚",
    ["5. 自建频道85"]="自建频道85", ["1. 大脚世界频道"]="大脚",
    ["2. 寻求组队"]="组队", ["3. 交易 - 暴风城"]="交易",
    ["4. 综合 - 艾尔文森林 2"]="艾尔文森林", ["5. General - Stormwind"]="GEN",
    ["6. Local Defense"]="LD", ["6. LocalDefense"]="LD", ["7. Trade"]="TR",
    ["7. LookingForGroup"]="LFG", ["7. WorldDefense"]="WD", ["8. 自建频道"]="自建频道",
}) do
    assert(send("AbC",raw):find("["..short.."]",1,true),raw)
end
assert(not send(secretValue) and not send("abc",nil,secretValue))
assert(send("abc",secretValue))
assert(not send("abc",nil,"Me"))
GlobalIgnoreDB={ignoreList={"Other"}}
assert(not send("abc"))
GlobalIgnoreDB={}
assert(send("abc"))
now=now-45
assert(not send("abc"))
addon:ToggleAddon()
assert(not main.events[event])
filters={}
function ChatFrame_AddMessageEventFilter(e,f) assert(not filters[e]) filters[e]=f end
function ChatFrame_RemoveMessageEventFilter(e,f) assert(filters[e]==f) filters[e]=nil end
addon:ToggleAddon()
cfg.soundId="test.ogg"
assert(send("abc") and audio=="test.ogg")
cfg.soundId=""
assert(send("abc") and not audio)
addon:ToggleAddon()
assert(not next(filters))
addon:ToggleAddon()
assert(filters[event] and not main.events[event])
cfg.outputFormat="custom {MF}"
cfg.version="1.1"
UIDropDownMenu_SetWidth, UIDropDownMenu_SetText, UIDropDownMenu_Initialize = noop, noop, noop
UIDropDownMenu_CreateInfo, UIDropDownMenu_AddButton = widget, noop
Settings={RegisterCanvasLayoutCategory=function() return {GetID=function() return 42 end} end,
    RegisterAddOnCategory=noop, OpenToCategory=noop}
addon:SetupSettings()
assert(addon:GetSettingsBuilder().categoryID==42)
assert(send("AbC")=="custom AbC")
addon:ClearList()
addon:AddToList("血色,祖尔,-代练")
assert(not send("祖尔代练"))
assert(send("血色"))
addon:RemoveFromList("血色,祖尔,-代练")
assert(not send("血色"))
addon:AddToList("abc&def")
cfg.outputFormat="{MS}{MF}{ME}"
local result=send("ABC Def 50% {T}")
assert(result:find("ABC",1,true) and result:find("Def",1,true) and result:find("50% {T}",1,true))
cfg.outputFormat="{S}"
output=nil
now=now+46
filters.CHAT_MSG_SAY(nil,"CHAT_MSG_SAY","abc def","Another")
assert(output==addon:GetLocalization().VICINITY)
output=nil
cfg.outputFormat="{P}"
RAID_CLASS_COLORS={MAGE={colorStr="ff123456"}}
function GetPlayerInfoByGUID(guid) assert(guid=="GUID") return "Mage","MAGE" end
filters.CHAT_MSG_YELL(nil,"CHAT_MSG_YELL","abc def","Mage",nil,nil,nil,nil,nil,nil,nil,nil,1,"GUID")
assert(output:find("|cff123456",1,true))

print("PASS: TOC syntax, settings, channels, filters, matching, sound and migration")
