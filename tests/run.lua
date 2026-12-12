-- Run from the addon directory with Lua 5.1.
local interface = tonumber(arg[1]) or 16001
function GetBuildInfo() return nil,nil,nil,interface end
local previews = 0
local function noop() end
local function widget()
    return setmetatable({Text={}, scripts={}, events={}}, {__index=function(_,k)
        if k == "CreateTexture" or k == "CreateFontString" then return widget end
        if k == "SetScript" then return function(self,key,v) self.scripts[key]=v end end
        if k == "RegisterEvent" then return function(self,e) self.events[e]=true end end
        if k == "UnregisterEvent" then return function(self,e) self.events[e]=nil end end
        if k == "SetText" then return function(self,text)
            self.value=text
            if type(text)=="string" and (text:find("|Hplayer:",1,true) or text=="custom 血色") then previews=previews+1 end
        end end
        if k == "GetName" then return function() return "CCNSettingsWindow" end end
        if k=="GetText" then return function(self) return self.value or "" end end
        if k:match("^Get") then return function() return 20 end end
        return noop
    end})
end
local frames = {}
local slider, listReady
function CreateFrame(kind, name, parent, template)
    assert(template ~= "HorizontalSliderTemplate", "missing HorizontalSliderTemplate")
    local f = widget()
    if kind == "Slider" then
        slider = f
        function f:SetOrientation(v) self.direction=v end
        function f:SetThumbTexture(v) self.thumb=v end
        function f:SetMinMaxValues(lo,hi) self.lo,self.hi=lo,hi end
        function f:SetValueStep(v) self.step=v end
        function f:SetValue(v)
            if self.current==v then return end
            self.current=v
            if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v) end
        end
        if interface==16001 then f.SetObeyStepOnDrag=false end
    end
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
local addon = {MainUI_UpdateList=function() listReady=true end, MainUI_OpenList=noop, MinimapButtonUpdate=noop, MinimapButtonSnap=noop}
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
local delayed={}
C_Timer={After=function(_,fn) delayed[#delayed+1]=fn end}
Minimap=widget()
CChatNotifierMMIcon=widget()
CChatNotifierMMIcon.icon=widget()
CChatNotifierMMIcon.overlay=widget()
assert(loadfile("UI/minimapButton.lua"))("CChatNotifier",addon)
local positioned=false
CChatNotifierMMIcon.SetPoint=function() positioned=true end
CChatNotifierMMIcon.GetCenter=noop
Minimap.GetCenter=noop
addon:MinimapButtonSnap()
assert(not positioned)
CChatNotifierMMIcon.GetCenter=function() return 10,20 end
addon:MinimapButtonSnap()
assert(not positioned)
Minimap.GetCenter=function() return 15,15 end
addon:MinimapButtonSnap()
assert(positioned)
local cfg = {firstStart=false, version="1.1", outputFormat="<ff66ff>[{T}] [{P}]: <ffffaa>{MS}<00ff00>{MF}<ffffaa>{ME}"}
CChatNotifier_settings = cfg
local dispatch = main.scripts.OnEvent
dispatch(main,"ADDON_LOADED","CChatNotifier")
assert(cfg.sendercolor=="|cFFff66ff", "sender color")
assert(previews>0, "initial preview")
local function testNotification()
    for _,button in ipairs(frames) do
        if button.value=="测试通知" then
            output=nil
            button.scripts.OnClick(button)
            assert(output:find("|Hplayer:星辰 风语|h星辰 风语|h",1,true), "dual-name preview")
            assert(output:find("[大脚]",1,true) and output:find("|cFF00ff00血色|cFFffffaa自强来个奶",1,true))
            assert(not output:find("!",1,true) and not output:find("！",1,true))
            output=nil
            return
        end
    end
    error("test notification button missing")
end
testNotification()
assert(cfg.version=="1.2.3" and cfg.outputFormat:find("{S}"))
assert(listReady)
local function checkSlider(initial)
    assert(slider.direction=="HORIZONTAL" and rawget(slider,"thumb"))
    assert(slider.lo==0 and slider.hi==60 and slider.step==1)
    assert(slider.current==initial and slider.curVal.value==initial)
    for _,v in ipairs({0,1,60}) do
        slider:SetValue(v)
        assert(cfg.antiSpamWindow==v and slider.curVal.value==v)
    end
    slider:SetValue(12.7)
    assert(cfg.antiSpamWindow==13 and slider.current==13 and slider.curVal.value==13)
end
checkSlider(45)
local builder=addon:GetSettingsBuilder()
local options={[1]="One",[2]="Two",[10]="Ten"}
local button=builder:MakeDropdown("chatFrame","Frame","Tip",100,function() return options end,138)
assert(button.scripts.OnEnter and button.scripts.OnLeave)
button.scripts.OnClick(button)
assert(cfg.chatFrame==2)
button.scripts.OnClick(button)
assert(cfg.chatFrame==10)
options[10]="Updated"
for _,fn in ipairs(delayed) do fn() end
assert(button.value=="Updated")
builder:default()
assert(cfg.antiSpamWindow==45 and slider.current==45 and slider.curVal.value==45)
assert(button.value=="One")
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
assert(not send("|A:abc:16:16|a"))
assert(send("|A:abc:16:16|a AbC"))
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
previews=0
cfg.antiSpamWindow=27
addon:SetupSettings()
checkSlider(27)
slider:SetValue(45)
assert(previews>0, "native initial preview")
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

local function line(who,id,guid)
    output=nil
    filters[event]({},event,"abc def",who,nil,"1. 大脚世界频道85",nil,nil,nil,nil,nil,nil,id,guid)
    return output
end
cfg.outputFormat=addon:GetLocalization().CHAT_NOTIFY_FORMAT
addon:RefreshColors()
cfg.antiSpamWindow=0
local a,b,c="星辰 风语","星辰 月影","晨曦 风语"
function UnitName() return a end
function UnitGUID() return "Self" end
function GetPlayerInfoByGUID() return "Mage","MAGE" end
assert(not line(a,10,"Self") and not line(a,10,secretValue))
if interface == 50502 then
    assert(not line(a.."-Realm",11,"Other"))
    local old=line(b.."-Realm",12,"Self")
    assert(old:find("|Hplayer:"..b.."-Realm|h"..b.."|h",1,true))
    assert(not line(b.."-Realm",12,"Self"))
    print("PASS: 50502 legacy names, settings and filters")
    return
end
assert(not line("Alias",11,"Self"))
local msg=line(b,12,"B")
assert(msg:find("|Hplayer:"..b.."|h"..b.."|h|cFFff66ff]:",1,true))
assert(not line(b,12,"B") and line(b,13,"B"))
for i=101,228 do assert(line(b,i,"B")) end
assert(line(b,12,"B"),"old IDs must expire")
assert(line(b,0) and line(b,0) and line(b,secretValue,secretValue))
GlobalIgnoreDB.ignoreList={b,"晨曦"}
assert(not line(b,14,"B") and line(c,15,"C"))
GlobalIgnoreDB.ignoreList={}
cfg.antiSpamWindow=45
now=now+50
assert(line(b,16,"B") and line(c,17,"C"))
assert(not line(b,18,secretValue) and not line(c,19))
assert(not line("Alias",20,"B"))
now=now+50
assert(line(c,21) and not line(c,22,"C"))
for _,case in ipairs({{"{P}","|r"},{"<112233>x<>[{P}]","|r"},
    {"<<112233>><abcdef>x<>[{P}]","|cFF112233"}}) do
    cfg.outputFormat=case[1]
    addon:RefreshColors()
    assert(cfg.sendercolor==case[2])
end
for _,lang in ipairs({"enUS","deDE","zhCN"}) do
    function GetLocale() return lang end
    local temp={}
    assert(loadfile("i18n/loc.lua"))("CChatNotifier",temp)
    for _,file in ipairs({"enUS","deDE","zhCN"}) do
        assert(loadfile("i18n/"..file..".lua"))("CChatNotifier",temp)
    end
    local loc=temp:GetLocalization()
    local format=loc.CHAT_NOTIFY_FORMAT
    assert(not format:find("!",1,true) and not format:find("！",1,true))
    assert(loc.PREVIEW_PLAYER:match("^%S+ %S+$"))
    assert(loc.PREVIEW_MESSAGE:find(loc.PREVIEW_KEYWORD,1,true))
    local previous=loc.LEGACY_NOTIFY_FORMAT
    assert(previous:find("!",1,true) or previous:find("！",1,true))
    local saved=CChatNotifier_settings
    temp.GetSettingsBuilder=addon.GetSettingsBuilder
    temp.FormNotifyMsg=addon.FormNotifyMsg
    assert(loadfile("settings.lua"))("CChatNotifier",temp)
    for _,suffix in ipairs({""," custom!"}) do
        CChatNotifier_settings={version="1.2.2",outputFormat=previous..suffix}
        temp:SetupSettings()
        assert(CChatNotifier_settings.outputFormat==(suffix=="" and format or previous..suffix))
    end
    CChatNotifier_settings=saved
    for file in io.lines("CChatNotifier.toc") do
        file=file:match("^([^#%s]+%.lua)")
        if file and not file:find("^i18n/") then
            for row in io.lines(file) do
                for key in row:gmatch('L%["(.-)"%]') do
                    assert(rawget(temp:GetLocalization(),key),lang.." "..key)
                end
            end
        end
    end
end
print("PASS: settings, locales, colors, channels, dual names, dedup, matching, sound and migration")
