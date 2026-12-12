-- From the repo root: lua5.1 tests/run.lua 16001 (or 50502).
local interface=tonumber(arg[1]) or 16001
local now,secret,output,audio=100,{},nil,nil
local frames,filters={},{}
local function noop() end
local methods={}
local function widget()
    return setmetatable({scripts={},events={},shown=true},{__index=methods})
end
for name in string.gmatch([[
SetJustifyV SetTextColor SetPoint SetAllPoints SetColorTexture SetFontObject SetTextInsets SetAutoFocus SetMaxLetters
SetNumeric SetCursorPosition SetWidth SetHeight SetWordWrap SetJustifyH SetSpacing SetEnabled
SetResizable SetResizeBounds SetFrameLevel SetFrameStrata SetClampedToScreen EnableMouse SetMovable
RegisterForDrag RegisterForClicks SetHighlightTexture SetTexture SetTexCoord SetDesaturated
ClearAllPoints SetParent Raise EnableMouseWheel SetNormalTexture SetFocus ClearFocus SetOwner
]],"%S+") do methods[name]=noop end
function methods:SetSize(w,h) self.w=w;self.h=h end
function methods:GetWidth() return self.w or 140 end
function methods:GetHeight() return self.h or 42 end
function methods:GetCenter() return 80,50 end
function methods:SetScript(k,fn) self.scripts[k]=fn end
function methods:RegisterEvent(k) self.events[k]=true end
function methods:UnregisterEvent(k) self.events[k]=nil end
function methods:GetStringWidth() return 106 end
function methods:GetFrameLevel() return 1 end
function methods:GetName() return self.name end
function methods:GetText() return self.text or "" end
function methods:SetText(t)
    self.text=t
    if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
end
function methods:HasFocus() return false end
function methods:IsVisible() return self.shown end
methods.IsShown=methods.IsVisible
function methods:Show()
    if self.shown then return end
    self.shown=true
    if self.scripts.OnShow then self.scripts.OnShow(self) end
end
function methods:Hide()
    self.shown=false
    if self.scripts.OnHide then self.scripts.OnHide(self) end
end
function methods:SetShown(v) if v then self:Show() else self:Hide() end end
methods.CreateTexture=widget
methods.CreateFontString=widget
function CreateFrame(kind,name,parent,template)
    assert(not template, template)
    local f=widget()
    f.name,f.kind=name,kind
    if name then _G[name]=f end
    frames[#frames+1]=f
    return f
end
function strtrim(s) return s:match("^%s*(.-)%s*$") end
function wipe(t) for k in pairs(t) do t[k]=nil end end
function GetBuildInfo() return nil,nil,nil,interface end
function GetLocale() return "zhCN" end
function UnitName() return "星辰 风语" end
function UnitGUID() return "self" end
function GetGameTime() return 9,5 end
function GetTime() return now end
function issecretvalue(v) return v==secret end
function PlaySound(id) audio=id end
function GetPlayerInfoByGUID(g) assert(g~=secret);return "Mage","MAGE" end
RAID_CLASS_COLORS={MAGE={colorStr="ff123456"}}
function GetChatWindowInfo(i) return i==1 and "" or "Trade",nil,nil,nil,nil,nil,true end
NUM_CHAT_WINDOWS=5
ChatFrame1={AddMessage=function(_,s) assert(not output);output=s end}
UIParent,Minimap,GameTooltip=widget(),widget(),widget()
function GameTooltip:SetText(value,...)
    assert(select("#",...)==0 and type(value)=="string")
    methods.SetText(self,value)
end
UISpecialFrames,SlashCmdList,StaticPopupDialogs={},{},{}
SLASH_OTHER1="/ccn"
local function installFilters()
    function ChatFrame_AddMessageEventFilter(event,fn) assert(not filters[event]);filters[event]=fn end
    function ChatFrame_RemoveMessageEventFilter(event,fn) assert(filters[event]==fn);filters[event]=nil end
end
if interface==16001 then
    installFilters()
    SettingsPanel=widget()
    Settings={
        RegisterCanvasLayoutCategory=function(f) return {GetID=function() return 17 end} end,
        RegisterAddOnCategory=noop,
        OpenToCategory=function() error("unexpected system settings") end,
    }
end
if interface==50502 then
    InterfaceOptionsFrame=widget()
    InterfaceOptions_AddCategory=function(panel) assert(panel.name=="ChatBeacon") end
    methods.SetColorTexture=nil
end
local queue={}
C_Timer={After=function(delay,fn) assert(delay==0.15); queue[#queue+1]=fn end}
local function flush()
    for _,fn in ipairs(queue) do fn() end
    queue={}
end
function InCombatLockdown() return true end
ChatBeaconDB={schemaVersion=1,settings={width=480,height=440,x=12,y=10},rules={}}
if arg[2]=="none" then Settings=nil; InterfaceOptions_AddCategory=nil end
if arg[2]=="failure" then
    Settings={RegisterCanvasLayoutCategory=function() error("mock registration failure") end,
        RegisterAddOnCategory=noop}
end
local function event(name,...)
    for _,f in ipairs(frames) do
        if f.events[name] then f.scripts.OnEvent(f,name,...) end
    end
end
local A={}
for line in io.lines("ChatBeacon.toc") do
    local path=line:match("^([^#%s]+%.lua)")
    if path then assert(loadfile(path))("ChatBeacon",A) end
end
-- A saved pattern profile must survive sorting even when all rows are invalid.
ChatBeaconDB.settings.matchMode="pattern"
for i=1,5 do ChatBeaconDB.rules["["..i]={enabled=true} end
event("ADDON_LOADED","ChatBeacon")
assert(A.index.invalid==5 and #A.index.rows==5 and #A.index.groups==0)
event("PLAYER_LOGIN")
local cfg=A.cfg
assert(ChatBeaconDB.settings==cfg and cfg.enabled and not A.mode)
assert(SLASH_CHATBEACON1=="/cb" and not SLASH_CHATBEACON3)
assert(A.MinimapButton and A.rules["[5"])
A:SetOption("matchMode","literal")
assert(A.mode and A.index.invalid==0 and #A.index.groups==5)
A:ClearRules()
local command=SlashCmdList.CHATBEACON
command("")
local root=A.window
assert(root and root:IsShown() and root.selected=="rules")
assert(root.w==760 and root.h==540 and #root.flat==5 and #UISpecialFrames==1)
assert(cfg.width==480 and cfg.x==12 and ChatBeaconDB.schemaVersion==1)
A.MinimapButton.scripts.OnClick()
assert(not root:IsShown())
if arg[2] then
    assert(A:ShowUI("overview"))
else
    A.launcher.scripts.OnClick(A.launcher)
    assert(not (SettingsPanel or InterfaceOptionsFrame):IsShown() and root.selected=="overview")
end
assert(root:IsShown() and #UISpecialFrames==1)
root.nav.rules.scripts.OnClick()
assert(root.selected=="rules")
command("rules")
local rules=root.pages.rules
local paused=rules.pills.paused
for i=1,3 do
    paused.scripts.OnEnter(paused)
    assert(not paused.hint)
    paused.scripts.OnLeave(paused)
end
for _,loc in pairs(A.locales) do
    local count=0
    for _,key in ipairs({"syntax","exclusions","escape"}) do
        for line in loc[key]:gmatch("[^\n]+") do
            assert(line:match("^([^|]+)|(.+)$"))
            count=count+1
        end
    end
    assert(count==9)
end
rules.submit.scripts.OnClick(rules.submit)
assert(not next(A.rules))
rules.input:SetText("foo")
rules.input.scripts.OnEnterPressed()
assert(A.rules.foo and A.mode)
rules.input:SetText("FOO")
rules.submit.scripts.OnClick(rules.submit)
assert(rules.input:GetText()=="FOO")
rules.input.scripts.OnEscapePressed(rules.input)
assert(rules.input:GetText()=="")
A:RemoveRule("foo")
assert(not A.mode)
for i=1,500 do A.rules["item"..i]={enabled=i%2==0} end
A.rules["-exclude"]={enabled=true}
A:Changed()
local list=rules.list
assert(#list.pool==6 and #list.items==501)
local first=list.pool[1]
for i=1,3 do
    first.scripts.OnEnter(first)
    assert(GameTooltip:IsShown() and GameTooltip:GetText()==first.key)
    first.scripts.OnLeave(first)
    assert(not GameTooltip:IsShown())
end
local created=#frames
list.scripts.OnMouseWheel(list,-1)
assert(list.offset==2)
list:scroll(1000)
assert(list.offset==495 and #frames==created)
flush()
rules.search:SetText("it")
rules.search:SetText("item50")
assert(#queue==1)
flush()
assert(#list.items==2 and list.offset==0)
rules.pills.paused.scripts.OnClick(rules.pills.paused)
assert(#list.items==0)
rules.search:SetText("")
flush()
assert(#list.items==250)
rules.pills.global.scripts.OnClick(rules.pills.global)
assert(#list.items==1)
rules.clear.scripts.OnClick(rules.clear)
assert(root.overlay:IsShown() and UISpecialFrames[1]=="ChatBeaconOverlay")
root.overlay.cancel.scripts.OnClick(root.overlay.cancel)
assert(#A.index.rows==501 and UISpecialFrames[1]=="ChatBeaconWindow")
rules.clear.scripts.OnClick(rules.clear)
root.overlay.ok.scripts.OnClick(root.overlay.ok)
assert(not next(A.rules))
local renders=0
local render=root.render
root.render=function(self) renders=renders+1; render(self) end
A:QueueUIRefresh()
A:HideUI()
flush()
assert(renders==0)
for _,key in ipairs({"overview","general","notify","help"}) do
    command(key)
    assert(root.selected==key and root.pages[key]:IsShown())
end
SlashCmdList.CHATBEACONCFG()
assert(root.selected=="general")
assert(A.locale=="zhCN")
local function chooseLanguage(code)
    root:choose("language")
    for _,row in ipairs(frames) do
        if row.value==code then
            row.scripts.OnClick(row)
            assert(cfg.language==code)
            return
        end
    end
    error(code)
end
local originalPrint,notice=print
print=function(msg) notice=msg end
local function checkLanguage(code,target)
    notice=nil
    chooseLanguage(code)
    assert(not root.overlay:IsShown())
    if target then
        assert(notice=="ChatBeacon  "..A.locales[target].manualReload)
    else
        assert(not notice)
    end
end
checkLanguage("enUS","enUS")
A:LoadDB()
assert(A.locale=="enUS")
local savedFormat=cfg.outputFormat
cfg.outputFormat="custom {P}"
checkLanguage("zhTW","zhTW")
checkLanguage("deDE","deDE")
checkLanguage("auto","zhCN")
checkLanguage("zhCN","zhCN")
checkLanguage("zhCN","zhCN")
A:LoadDB()
assert(A.locale=="zhCN" and cfg.outputFormat=="custom {P}")
checkLanguage("auto")
print=originalPrint
cfg.outputFormat=savedFormat
A:LoadDB()
local interval=root.pages.general.seconds
interval:SetText("999")
interval.scripts.OnEnterPressed(interval)
interval.scripts.OnEditFocusLost(interval)
assert(cfg.antiSpamWindow==300)
interval:SetText("45")
interval.scripts.OnEditFocusLost(interval)
assert(cfg.antiSpamWindow==45)
command("notify")
local edit=root.pages.notify.formatBox
edit:SetText("{P} {MF}")
edit.scripts.OnEnterPressed(edit)
assert(cfg.outputFormat=="{P} {MF}")
A:ApplyFormat()
root:choose("sound")
assert(root.overlay:IsShown())
root.overlay:Hide()
A:HideUI()
command("test")
assert(output:find("星辰 风语",1,true) and output:find("血色",1,true) and audio==3081)
output=nil
for _,locale in pairs(A.locales) do
    for k in pairs(A.locales.enUS) do assert(locale[k],k) end
    assert(locale.sample:find(locale.keyword,1,true))
end
assert(A:SaveRule("-代练"))
assert(not A.mode)
command("add 血色 + 自强-AA OR 祖尔&任务")
assert(A.mode==(interface==16001 and "filter" or "event"))
local channel="CHAT_MSG_CHANNEL"
local function line(msg,who,id,guid,source)
    output,audio=nil,nil
    local fn=filters[channel]
    if fn then
        assert(fn({},channel,msg,who or "Other","",source or "1. 大脚世界频道85",nil,nil,nil,nil,nil,nil,id,guid)==false)
    else
        event(channel,msg,who or "Other","",source or "1. 大脚世界频道85",nil,nil,nil,nil,nil,nil,id,guid)
    end
    return output
end
local function send(msg,source,who)
    now=now+46
    return line(msg,who,nil,nil,source)
end
assert(send("自强血色50%"):find("50%%"))
assert(not send("自强血色aa") and send("祖尔任务") and not send("血色任务"))
assert(not send("祖尔任务代练"))
A:ToggleRule("-代练")
assert(send("祖尔任务代练"))
A:ClearRules()
assert(not A.mode and not filters[channel])
assert(A:SaveRule("abc,123,血色"))
assert(not send("|A:abc:16:16|a") and send("|A:abc:16:16|a AbC"))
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
assert(not send(secret) and not send("abc",nil,secret))
assert(send("abc",secret))
assert(not send("abc",nil,UnitName()))
GlobalIgnoreDB={ignoreList={"Other"}}
assert(not send("abc"))
GlobalIgnoreDB={}
A:ClearRules()
assert(not A:SaveRule("aa&&b") and not A:SaveRule(string.rep("风",121)))
assert(A:SaveRule(string.rep("风",120)))
A:ClearRules()
assert(A:SaveRule("abc+DEF"))
assert(not A:SaveRule("ABC & def"))
A:ToggleRule("abc+DEF")
assert(not A.mode)
assert(A:SaveRule("abc"))
assert(not A:SaveRule("abc","abc+DEF"))
assert(A:SaveRule("abc & xyz","abc+DEF") and not A.rules["abc & xyz"].enabled)
A:ToggleRule("abc & xyz")
assert(A.index.rows[1].word=="abc & xyz")
assert(A:Match("abc XYZ","abc xyz")=="abc & xyz")
assert(send("abc XYZ"):find("|cFF00ff00XYZ",1,true))
A:ClearRules()
for _,pair in ipairs({{"1.5","1.5"},{"[魔纹布]","[魔纹布]"},{"100%","100%"},
    {[[\+10]],"+10"},{[[5\-10]],"5-10"},{[[a\,b]],"a,b"},{[[a\&b]],"a&b"},{[[a\\b]],[[a\b]]}}) do
    assert(A:SaveRule(pair[1]))
    assert(send(pair[2]),pair[1])
end
assert(not send("125"))
A:ClearRules()
A:SetOption("matchMode","pattern")
A:SetOption("matchMode","literal")
for _,raw in ipairs({"[1","[2","[3","[4","[5","100%","(abc","valid","[魔纹布]"}) do
    assert(A:SaveRule(raw))
end
A:SetOption("matchMode","pattern")
assert(A.index.invalid==7 and #A.index.rows==9 and #A.index.groups==2)
assert(send("valid"))
A:SetOption("matchMode","literal")
assert(A.index.invalid==0 and send("100%"))
A:ClearRules()
A:SetOption("matchMode","pattern")
for _,raw in ipairs({"(abc","((abc)","abc)","100%","x[abc","x%b(","x%fabc","x%f[","yes-(bad","x%1"}) do
    assert(not A:SaveRule(raw),raw)
end
for _,pair in ipairs({{"((abc))","abc"},{"%(abc%)","(abc)"},{"[(]","("},{"[]]","]"},
    {"%b()","(abc)"},{"%f[%a]abc","abc"},{"100%%","100%"},{"(a)%1","aa"}}) do
    assert(A:SaveRule(pair[1]),pair[1])
    assert(send(pair[2]),pair[1])
    A:ClearRules()
end
assert(A:SaveRule("1.5") and send("125"))
assert(not A:SaveRule("["))
assert(A:SaveRule("level %d%d") and send("Level 80"))
A:ClearRules()
A:SetOption("matchMode","literal")
command("off")
assert(not A.mode)
installFilters()
command("on")
assert(not A.mode)
assert(A:SaveRule("abc"))
assert(A.mode=="filter")
local b,c="星辰 月影","晨曦 风语"
A:SetOption("antiSpamWindow",0)
assert(line("abc",b,1,"B") and not line("abc",b,1,"B") and line("abc",b,2,"B"))
assert(line("abc",b,secret,secret) and line("abc",b,0))
for i=100,227 do assert(line("abc",b,i)) end
assert(line("abc",b,1))
if interface==16001 then
    assert(not line("abc","Alias",nil,"self"))
    assert(line("abc",b,nil,"B"):find("|Hplayer:"..b.."|h"..b.."|h|cFFff66ff]:",1,true))
else
    assert(not line("abc",UnitName().."-Realm"))
    assert(line("abc",b.."-Realm"):find("|Hplayer:"..b.."-Realm|h"..b.."|h",1,true))
end
GlobalIgnoreDB.ignoreList={b,"晨曦"}
assert(not line("abc",b) and line("abc",c))
GlobalIgnoreDB.ignoreList={}
A:SetOption("antiSpamWindow",45)
assert(line("abc",b,nil,"B") and not line("ABC",b,nil,secret))
assert(line("abc new",b,nil,"B") and line("abc",c,nil,"C"))
assert(not line("abc","Alias",nil,"B"))
now=now+45
assert(line("abc",b))
A:SetOption("antiSpamMode","sender")
assert(line("abc",b) and not line("abc new",b) and line("abc",c))
A:SetOption("antiSpamMode","message")
assert(line("abc",b) and not line("abc",c) and line("abc new",c))
for i=1,1025 do assert(line("abc"..i,b)) end
assert(line("abc",b))
cfg.chatFrame=5
A:RefreshFrames()
assert(A.target==1 and cfg.chatFrame==5)
ChatFrame5=ChatFrame1
event("UPDATE_CHAT_WINDOWS")
assert(A.target==5)
A:SetOption("sound","none")
assert(send("abc") and not audio)
A:SetOption("shorten",false)
assert(send("abc"):find("1. 大脚世界频道85",1,true))
cfg.language="deDE"
A:LoadDB()
assert(A.cfg.outputFormat==A.locales.deDE.defaultFormat and A.rules.abc.enabled)
cfg.outputFormat="custom {MF}"
cfg.language="zhTW"
A:LoadDB()
assert(A.locale=="zhTW" and cfg.outputFormat=="custom {MF}")
A:RemoveRule("abc")
assert(not A.mode and not next(filters))
for i=1,100 do A.rules["term"..i]={enabled=true} end
A:Changed()
local start=os.clock()
for i=1,10000 do assert(not line("unmatched "..i,b)) end
print(("PASS %d: UI, rules, locales, chat, cooldowns. 100 rules / 10000 misses %.3fs"):format(interface,os.clock()-start))
