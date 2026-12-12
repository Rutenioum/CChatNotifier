local _,A=...
local L,W=A.L,A.W
local tabs={"overview","general","notify","help"}
local function reloadPrompt()
    StaticPopupDialogs.CHATBEACON_RELOAD={
        text=L.reload, button1=L.now, button2=L.later,
        OnAccept=function() ReloadUI() end, timeout=0, whileDead=true, hideOnEscape=true,
    }
    StaticPopup_Show("CHATBEACON_RELOAD")
end

local function create(parent)
    local cfg=A.cfg
    local panel=CreateFrame("Frame",nil,parent)
    panel:SetSize(490,394)
    panel:SetPoint("TOP",0,-48)
    local pages,buttons,refresh={},{},{}
    local function page(key,i)
        local p=CreateFrame("Frame",nil,panel)
        p:SetPoint("TOPLEFT",0,-44)
        p:SetPoint("BOTTOMRIGHT")
        p:Hide()
        pages[key]=p
        buttons[key]=W.button(panel,(i-1)*123,0,120,L[key],function() panel:selectPage(key) end)
    end
    for i,key in ipairs(tabs) do page(key,i) end

    local function picker(p,y,key,values)
        W.text(p,4,y+6,194,L[key])
        local btn=W.button(p,200,y,282,"",nil)
        btn:RegisterForClicks("LeftButtonUp","RightButtonUp")
        W.tip(btn,function() return L.hint end)
        local function choose(delta)
            local options=key=="chatFrame" and A.frames or values
            local at=1
            for i,item in ipairs(options) do
                if item[1]==cfg[key] then at=i; break end
            end
            if delta then
                at=(at-1+delta)%#options+1
                local value=options[at][1]
                if cfg[key]~=value then
                    if key=="chatFrame" then A.target=value end
                    A:SetOption(key,value)
                    if key=="language" then reloadPrompt() end
                    if key=="sound" then A:PlaySound() end
                end
            end
            btn:SetText(options[at][2])
        end
        btn:SetScript("OnClick",function(_,click) choose(click=="RightButton" and -1 or 1) end)
        table.insert(refresh,function() choose() end)
    end
    local function choices(...)
        local result={}
        for _,k in ipairs({...}) do result[#result+1]={k,L[k]} end
        return result
    end
    local function check(p,y,key)
        local btn=W.button(p,4,y,478,"",function() A:SetOption(key,not cfg[key]) end)
        table.insert(refresh,function()
            btn:SetText((cfg[key] and "|cff72e6ae[+] " or "|cffaaaaaa[-] ")..L[key].."|r")
        end)
    end
    local overview=pages.overview
    local status=W.text(overview,8,6,470,"")
    status:SetSpacing(8)
    W.button(overview,4,225,228,L.rules,function() A:OpenList() end)
    W.button(overview,250,225,232,L.test,function() A:PostNotification(A:Preview()) end)
    W.text(overview,8,275,472,"Rutenioum   ·   CChatNotifier / coolmodi","GameFontNormal")

    local general=pages.general
    check(general,0,"enabled")
    picker(general,36,"language",{{"auto",L.auto},{"zhCN","简体中文"},{"zhTW","繁體中文"},
        {"enUS","English"},{"deDE","Deutsch"}})
    picker(general,72,"matchMode",choices("literal","pattern"))
    picker(general,108,"antiSpamMode",choices("sender_message","sender","message"))
    W.text(general,4,150,190,L.interval)
    local seconds=W.input(general,200,144,78,3)
    seconds:SetNumeric(true)
    panel.seconds=seconds
    local function applyTime(self)
        local value=tonumber(self:GetText()) or cfg.antiSpamWindow
        value=math.min(300,math.max(0,math.floor(value)))
        self:SetText(tostring(value))
        A:SetOption("antiSpamWindow",value)
    end
    seconds:SetScript("OnEnterPressed",function(self) self:ClearFocus(); applyTime(self) end)
    seconds:SetScript("OnEditFocusLost",applyTime)
    seconds:SetScript("OnEscapePressed",function(self)
        self:SetText(tostring(cfg.antiSpamWindow))
        self:ClearFocus()
    end)
    for i,v in ipairs({0,10,30,45,60,120,180,300}) do
        W.button(general,4+(i-1)*60,181,56,tostring(v),function()
            seconds:SetText(tostring(v))
            seconds:ClearFocus()
            A:SetOption("antiSpamWindow",v)
        end)
    end
    check(general,222,"showMinimapButton")
    check(general,258,"snapToMinimap")
    W.text(general,4,302,474,L.hint,"GameFontNormalSmall")

    local notify=pages.notify
    picker(notify,0,"chatFrame")
    picker(notify,35,"sound",choices("none","tell","invite","raid","ready","quest","ping"))
    check(notify,70,"classColor")
    check(notify,104,"shorten")
    W.text(notify,4,149,476,L.format)
    local box=W.input(notify,4,170,478,400)
    panel.formatBox=box
    local preview=W.text(notify,4,212,476,"")
    local function update()
        preview:SetText(A:Preview(box:GetText()))
    end
    local function revert()
        box:SetText(cfg.outputFormat)
        box:SetCursorPosition(0)
        update()
    end
    box:SetScript("OnTextChanged",update)
    box:SetScript("OnEnterPressed",function(self)
        if strtrim(self:GetText())~="" then A:SetOption("outputFormat",self:GetText()) end
        self:ClearFocus()
        revert()
    end)
    box:SetScript("OnEscapePressed",function(self) self:ClearFocus(); revert() end)
    W.button(notify,4,282,228,L.reset,function()
        A:SetOption("outputFormat",L.defaultFormat)
        revert()
    end)
    W.button(notify,250,282,232,L.test,function()
        A:PostNotification(A:Preview(box:GetText()))
    end)
    A:BuildHelp(pages.help)
    function panel:refresh()
        status:SetText(A:Status())
        if not seconds:HasFocus() then seconds:SetText(tostring(cfg.antiSpamWindow)) end
        for _,fn in ipairs(refresh) do fn() end
    end
    function panel:selectPage(key)
        self.selected=key
        for _,k in ipairs(tabs) do
            pages[k]:SetShown(k==key)
            buttons[k]:SetEnabled(k~=key)
        end
        if key=="notify" then revert() end
        self:refresh()
    end
    panel:selectPage("overview")
    return panel
end

function A:RefreshUI()
    self:MinimapButtonUpdate()
    if self.list and self.list:IsShown() then self.list:refresh() end
    if self.panel and self.panel:IsVisible() then self.panel:refresh() end
end

local function attach(parent,key)
    A:RefreshFrames()
    if not A.panel then A.panel=create(parent) end
    A.panel:SetParent(parent)
    A.panel:ClearAllPoints()
    A.panel:SetPoint("TOP",parent,"TOP",0,-48)
    A.panel:selectPage(key)
end

function A:RegisterSettings()
    if self.category or not (Settings and Settings.RegisterCanvasLayoutCategory
        and Settings.RegisterAddOnCategory and Settings.OpenToCategory) then return end
    local canvas=CreateFrame("Frame")
    canvas:Hide()
    canvas:SetScript("OnShow",function(self)
        attach(self,A.requested or "overview")
        A.requested=nil
    end)
    local category=Settings.RegisterCanvasLayoutCategory(canvas,"ChatBeacon")
    Settings.RegisterAddOnCategory(category)
    self.category=category.GetID and category:GetID() or category.ID
    self.canvas=canvas
end

function A:OpenSettings(key)
    self:RegisterSettings()
    if self.list then self.list:Hide() end
    if self.category then
        self.requested=key
        local ok=pcall(Settings.OpenToCategory,self.category)
        if ok then
            if self.canvas:IsVisible() then attach(self.canvas,key); self.requested=nil end
            return
        end
    end
    if not self.options then self.options=W.window("ChatBeaconOptions","ChatBeacon",526,460) end
    attach(self.options,key)
    self.options:Show()
    self.options:Raise()
end
