local _, A = ...
local L = A.L
local C = {
    windowBg={0.07,0.08,0.10,0.96}, sidebarBg={0.05,0.06,0.08,0.98},
    headerBg={0.09,0.10,0.13,1}, cardBg={0.11,0.12,0.15,0.95},
    rowBg={0.09,0.10,0.13,0.72}, rowAltBg={0.11,0.12,0.16,0.72},
    rowHoverBg={0.17,0.19,0.24,0.90}, inputBg={0.05,0.06,0.08,1},
    border={0.22,0.25,0.30,0.92}, borderDim={0.16,0.18,0.22,0.85},
    accent={0.88,0.72,0.32,1}, accentBg={0.88,0.72,0.32,0.16},
    btnBg={0.15,0.17,0.21,1}, btnHoverBg={0.21,0.24,0.30,1},
    primaryBg={0.58,0.45,0.16,0.92}, primaryHov={0.72,0.56,0.20,0.98},
    danger={0.88,0.30,0.30,1}, dangerBg={0.42,0.13,0.14,0.90},
    dangerHov={0.58,0.18,0.19,0.96}, success={0.32,0.82,0.48,1},
    cyan={0.34,0.78,0.94,1}, text={0.94,0.95,0.97,1},
    muted={0.62,0.66,0.72,1}, dim={0.44,0.48,0.54,1}, clear={0,0,0,0},
}
local W={}
A.W=W
function W.offset(f,parent)
    local x,y=f:GetCenter()
    local a,b=parent:GetCenter()
    if x and y and a and b then return x-a,y-b end
end
function W.restore(f,x,y,parent)
    if type(x)=="number" and type(y)=="number" then
        f:ClearAllPoints()
        f:SetPoint("CENTER",parent,"CENTER",x,y)
    end
end

local function place(f,x,y,w,h)
    f:SetPoint("TOPLEFT",x,-y)
    f:SetSize(w,h)
    return f
end
local function frame(parent,x,y,w,h,kind)
    return place(CreateFrame(kind or "Frame",nil,parent),x,y,w,h)
end
local function paint(t,color)
    if t.SetColorTexture then t:SetColorTexture(unpack(color))
    else t:SetTexture(unpack(color)) end
end
local function rect(parent,x,y,w,h,color)
    local t=place(parent:CreateTexture(nil,"ARTWORK"),x,y,w,h)
    paint(t,color)
    return t
end
local function SetFlatBackdrop(f,bg,border)
    if not f.flat then
        local base=f:CreateTexture(nil,"BACKGROUND")
        base:SetAllPoints()
        f.flat={base}
        for _,edge in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
            local t=f:CreateTexture(nil,"BORDER")
            if edge=="TOP" or edge=="BOTTOM" then
                t:SetPoint(edge.."LEFT",0,0)
                t:SetPoint(edge.."RIGHT",0,0)
                t:SetHeight(1)
            else
                t:SetPoint("TOP"..edge,0,-1)
                t:SetPoint("BOTTOM"..edge,0,1)
                t:SetWidth(1)
            end
            table.insert(f.flat,t)
        end
    end
    paint(f.flat[1],bg)
    for i=2,5 do paint(f.flat[i],border or C.clear) end
    return f
end
local function label(p,x,y,w,h,text,color,font,align)
    local t=place(p:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight"),x,y,w,h)
    t:SetJustifyH(align or "LEFT")
    t:SetJustifyV("MIDDLE")
    t:SetWordWrap(false)
    t:SetTextColor(unpack(color or C.text))
    t:SetText(text or "")
    return t
end
local function tip(f,text)
    if not GameTooltip or not text then return end
    GameTooltip:SetOwner(f,"ANCHOR_RIGHT")
    GameTooltip:SetText(text,1,1,1,true)
    GameTooltip:Show()
end
local function untip()
    if GameTooltip then GameTooltip:Hide() end
end
local variants={
    default={C.btnBg,C.btnHoverBg,C.border,C.text},
    primary={C.primaryBg,C.primaryHov,C.accent,C.text},
    danger={C.dangerBg,C.dangerHov,C.danger,C.text},
    ghost={C.clear,C.rowHoverBg,C.clear,C.muted},
}
local function CreateButton(p,x,y,w,h,caption,action,variant)
    local b=frame(p,x,y,w,h,"Button")
    b.title=label(b,3,0,w-6,h,caption,C.text,"GameFontHighlight","CENTER")
    b.style=variant or "default"
    function b:repaint()
        local v=variants[self.style]
        local bg,edge,fg=v[1],v[3],v[4]
        if self.active then bg,edge,fg=C.accentBg,C.accent,C.accent
        elseif self.over then bg,fg=v[2],C.text end
        if self.disabled then bg,edge,fg=C.rowBg,C.borderDim,C.dim end
        SetFlatBackdrop(self,bg,edge)
        self.title:SetTextColor(unpack(self.fg or fg))
    end
    function b:SetDisabledState(disabled)
        self.disabled=disabled
        self:SetEnabled(not disabled)
        self:repaint()
    end
    b:SetScript("OnEnter",function(self) self.over=true; self:repaint(); tip(self,self.hint) end)
    b:SetScript("OnLeave",function(self) self.over=false; self:repaint(); untip() end)
    b:SetScript("OnClick",function(self,click)
        if not self.disabled and action then action(self,click) end
    end)
    b:repaint()
    return b
end
local function CreatePill(p,x,y,w,caption,action)
    local b=CreateButton(p,x,y,w,26,caption,action)
    function b:select(active,text)
        self.active=active
        if text then self.title:SetText(text) end
        self:repaint()
    end
    return b
end
local focused
local function blur()
    if focused then focused:ClearFocus() end
end
local function CreateInputBox(p,x,y,w,limit,placeholder,onChange)
    local box=frame(p,x,y,w,30,"EditBox")
    box:SetAutoFocus(false)
    box:SetFontObject("ChatFontNormal")
    box:SetTextInsets(9,9,0,0)
    box:SetMaxLetters(limit)
    box:SetTextColor(unpack(C.text))
    SetFlatBackdrop(box,C.inputBg,C.border)
    local hint=label(box,10,0,w-20,30,placeholder,C.dim,"GameFontHighlightSmall")
    box:SetScript("OnEditFocusGained",function(self)
        focused=self
        SetFlatBackdrop(self,C.inputBg,C.accent)
    end)
    box:SetScript("OnEditFocusLost",function(self)
        if focused==self then focused=nil end
        SetFlatBackdrop(self,C.inputBg,C.border)
        if self.commit then self:commit() end
    end)
    box:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    box:SetScript("OnTextChanged",function(self)
        hint:SetShown(self:GetText()=="")
        if onChange then onChange(self:GetText()) end
    end)
    return box
end
local function card(p,y,h,title)
    local c=SetFlatBackdrop(frame(p,0,y,562,h),C.cardBg,C.borderDim)
    if title then
        label(c,14,1,530,32,title,C.accent,"GameFontNormal")
        rect(c,12,33,538,1,C.border)
    end
    return c
end
local function checkMark(p,x,y)
    local b=frame(p,x,y,18,18)
    local strokes={}
    for i=0,3 do strokes[#strokes+1]=rect(b,3+i,8+i,2,2,C.accent) end
    for i=1,7 do strokes[#strokes+1]=rect(b,6+i,11-i,2,2,C.accent) end
    function b:set(value,disabled)
        SetFlatBackdrop(self,value and C.accentBg or C.inputBg,
            disabled and C.borderDim or value and C.accent or C.border)
        for _,stroke in ipairs(strokes) do
            stroke:SetShown(value)
            paint(stroke,disabled and C.dim or C.accent)
        end
    end
    return b
end
local function CreateOptionRow(p,y,key,options)
    options=options or {}
    local b=frame(p,1,y,560,40,"Button")
    local x=14+(options.indent or 0)
    local box=checkMark(b,x,11)
    local text=label(b,x+29,2,390,18,L[key])
    local detail=label(b,x+29,20,425,17,L[key.."Tip"],C.muted,"GameFontHighlightSmall")
    if options.tag then
        label(b,448,0,96,40,options.tag,options.tagColor or C.danger,"GameFontHighlightSmall","RIGHT")
    end
    function b:refresh()
        self.locked=options.parent and not A:ReadOption(options.parent)
        self:SetEnabled(not self.locked)
        box:set(A:ReadOption(key),self.locked)
        text:SetTextColor(unpack(self.locked and C.dim or C.text))
        detail:SetTextColor(unpack(self.locked and C.dim or C.muted))
        SetFlatBackdrop(self,self.over and not self.locked and C.rowHoverBg or C.rowBg)
    end
    b:SetScript("OnClick",function(self) if not self.locked then A:ToggleOption(key) end end)
    b:SetScript("OnEnter",function(self)
        self.over=true; self:refresh()
        tip(self,L[key].."\n"..L[key.."Tip"].."\n"..L.scope)
    end)
    b:SetScript("OnLeave",function(self) self.over=false; self:refresh(); untip() end)
    return b
end

local function CreateSlimScrollBar(parent,x,y,height,scroll)
    local track=frame(parent,x,y,8,height,"Button")
    SetFlatBackdrop(track,C.inputBg)
    local thumb=rect(track,0,0,8,20,C.accent)
    function track:sync(offset,maximum,visible)
        self.maximum=maximum
        self.size=math.max(20,height*visible/(visible+maximum))
        self.top=maximum>0 and (height-self.size)*offset/maximum or 0
        thumb:SetHeight(self.size)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPLEFT",0,-self.top)
        thumb:SetShown(maximum>0)
    end
    local function cursor()
        local _,cy=GetCursorPosition()
        return track:GetTop()-cy/track:GetEffectiveScale()
    end
    local function drag(self)
        scroll(math.floor((cursor()-self.grab)*self.maximum/(height-self.size)+0.5))
    end
    local function stop(self) self:SetScript("OnUpdate",nil) end
    track:SetScript("OnMouseDown",function(self)
        if self.maximum==0 then return end
        local dy=cursor()-self.top
        self.grab=(dy>=0 and dy<=self.size) and dy or self.size/2
        drag(self)
        self:SetScript("OnUpdate",drag)
    end)
    track:SetScript("OnMouseUp",stop)
    track:SetScript("OnHide",stop)
    return track
end

local function CreateVirtualList(parent,x,y,w,count,height,buildRow,emptyText)
    local list=frame(parent,x,y,w,count*height)
    list.pool,list.items,list.offset={},{},0
    local empty=label(list,0,0,w,count*height,emptyText,C.muted,nil,"CENTER")
    list.empty=empty
    local bar=CreateSlimScrollBar(list,w-8,0,count*height,function(offset) list:scroll(offset) end)
    for i=1,count do
        local row=frame(list,0,(i-1)*height,w-14,height-1,"Button")
        row:SetScript("OnEnter",function(self)
            SetFlatBackdrop(self,C.rowHoverBg)
            tip(self,self.hint)
        end)
        row:SetScript("OnLeave",function(self) SetFlatBackdrop(self,self.normal); untip() end)
        buildRow(row,w-14,height)
        list.pool[i]=row
    end
    function list:scroll(to)
        local maximum=math.max(0,#self.items-count)
        self.offset=math.floor(math.min(maximum,math.max(0,to)))
        empty:SetShown(#self.items==0)
        bar:sync(self.offset,maximum,count)
        for i,row in ipairs(self.pool) do
            local n=i+self.offset
            local item=self.items[n]
            if item then
                row.normal=n%2==1 and C.rowBg or C.rowAltBg
                SetFlatBackdrop(row,row.normal)
                row:bind(item)
                row:Show()
            else row:Hide() end
        end
    end
    function list:update(items,offset)
        self.items=items
        self:scroll(offset or self.offset)
    end
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel",function(self,d) self:scroll(self.offset-d*2) end)
    return list
end

local function setEscapeTarget(name)
    for i,v in ipairs(UISpecialFrames) do
        if v=="ChatBeaconWindow" or v=="ChatBeaconOverlay" then
            UISpecialFrames[i]=name
            return
        end
    end
    table.insert(UISpecialFrames,name)
end
local function buildOverlay(root)
    local shade=CreateFrame("Frame","ChatBeaconOverlay",root)
    shade:Hide()
    shade:SetAllPoints()
    shade:SetFrameLevel(root:GetFrameLevel()+30)
    shade:EnableMouse(true)
    shade:EnableMouseWheel(true)
    shade:SetScript("OnMouseWheel",function() end)
    SetFlatBackdrop(shade,{0,0,0,0.65})
    local dialog=CreateFrame("Frame",nil,shade)
    dialog:SetPoint("CENTER")
    SetFlatBackdrop(dialog,C.windowBg,C.accent)
    local heading=label(dialog,20,12,344,28,"",C.accent,"GameFontNormalLarge")
    local message=label(dialog,20,44,344,62,"")
    message:SetWordWrap(true)
    local cancel=CreateButton(dialog,20,118,164,32,L.cancel,function() shade:Hide() end)
    local ok=CreateButton(dialog,200,118,164,32,"",function()
        local fn=shade.accept
        shade:Hide()
        fn()
    end)
    local list=CreateVirtualList(dialog,16,50,352,6,36,function(row,width,h)
        local title=label(row,12,0,width-24,h,"")
        function row:bind(pair)
            self.value=pair[1]
            title:SetText(pair[2])
            title:SetTextColor(unpack(shade.selected==self.value and C.accent or C.text))
            self.hint=pair[2]
        end
        row:SetScript("OnClick",function(self)
            local key=shade.key
            shade:Hide()
            local changed=A:ApplyChoice(key,self.value)
            if key=="language" and changed then
                root:confirm(L.language,L.reload,L.now,ReloadUI,false,L.later)
            end
        end)
    end,L.noResults)
    CreateButton(dialog,346,8,30,30,"×",function() shade:Hide() end,"ghost")
    shade:SetScript("OnHide",function(self)
        self.accept=nil
        setEscapeTarget("ChatBeaconWindow")
    end)
    local function show(title,selecting)
        blur()
        heading:SetText(title)
        dialog:SetSize(384,selecting and 282 or 168)
        message:SetShown(not selecting)
        cancel:SetShown(not selecting)
        ok:SetShown(not selecting)
        list:SetShown(selecting)
        setEscapeTarget("ChatBeaconOverlay")
        shade:Show()
    end
    function root:confirm(title,body,caption,fn,risk,back)
        shade.accept=fn
        message:SetText(body)
        ok.style=risk and "danger" or "primary"
        ok:repaint()
        ok.title:SetText(caption)
        cancel.title:SetText(back or L.cancel)
        show(title,false)
    end
    function root:choose(key)
        shade.key,shade.selected=key,A:ReadOption(key)
        local options=A:Choices(key)
        local pos=0
        for i,v in ipairs(options) do if v[1]==shade.selected then pos=i-1 end end
        show(L[key],true)
        list:update(options,pos)
    end
    root.overlay=shade
    shade.ok,shade.cancel=ok,cancel
end

local function summary(p)
    local strip=card(p,0,56)
    local keys={"total","on","paused","blocks"}
    local colors={C.text,C.success,C.muted,C.accent}
    local values={}
    for i,k in ipairs(keys) do
        local x=(i-1)*140
        if i>1 then rect(strip,x,12,1,32,C.border) end
        label(strip,x+4,4,132,19,L[k],C.muted,"GameFontHighlightSmall","CENTER")
        values[i]=label(strip,x+4,22,132,29,"",colors[i],"GameFontNormalLarge","CENTER")
    end
    function strip:refresh(stats)
        for i,v in ipairs({stats.total,stats.active,stats.paused,stats.blocks}) do
            values[i]:SetText(tostring(v))
        end
    end
    return strip
end
local function picker(root,parent,y,key)
    label(parent,14,y,200,32,L[key])
    local b=CreateButton(parent,217,y,331,31,"",function() root:choose(key) end)
    function b:refresh()
        self.title:SetText(A:Selection(key).."   ›")
        self.hint=A:Selection(key)
    end
    return b
end
local function overview(root,p)
    local strip=summary(p)
    local status=card(p,68,216,L.summary)
    local keys={"enabled","matchMode","antiSpamMode","chatFrame","sound"}
    local values={}
    for i,k in ipairs(keys) do
        local y=35+(i-1)*36
        label(status,14,y,202,35,L[k],C.muted)
        values[i]=label(status,218,y,328,35,"",C.text,nil,"RIGHT")
        if i>1 then rect(status,14,y,534,1,C.borderDim) end
    end
    local quick=card(p,296,166,L.commands)
    label(quick,14,40,534,28,"/cb  ·  /cbcfg  ·  /cb test  ·  /cb status  ·  /cb frames",C.cyan)
    local errors=label(quick,14,71,534,28,"",C.muted)
    CreateButton(quick,14,115,260,34,L.rules,function() A:ShowUI("rules") end,"primary")
    CreateButton(quick,286,115,262,34,L.test,function() A:PostNotification(A:Preview()) end)
    function p:refresh(stats)
        strip:refresh(stats)
        values[1]:SetText(stats.state)
        values[1]:SetTextColor(unpack(stats.listening and C.success or C.muted))
        for i=2,5 do
            local extra=i==3 and "  ·  "..A:ReadOption("antiSpamWindow").." s" or ""
            values[i]:SetText(A:Selection(keys[i])..extra)
        end
        errors:SetText(L.invalid.."  "..stats.invalid.."     ·     "..L.scope.."     ·     "..A.interface)
    end
end

local function general(root,p)
    local strip=summary(p)
    local match=card(p,66,222,L.matching)
    local ui=card(p,298,164,L.appearance)
    local controls={
        CreateOptionRow(match,35,"enabled",{tag=L.scope,tagColor=C.cyan}),
        picker(root,match,80,"matchMode"),
        picker(root,match,116,"antiSpamMode"),
        picker(root,ui,39,"language"),
        CreateOptionRow(ui,78,"showMinimapButton"),
        CreateOptionRow(ui,119,"snapToMinimap",{indent=22,parent="showMinimapButton"}),
    }
    label(match,14,151,200,30,L.interval,C.muted)
    local seconds=CreateInputBox(match,218,151,90,3,"45")
    seconds:SetNumeric(true)
    function seconds:commit()
        self:SetText(tostring(A:ApplySeconds(self:GetText())))
    end
    seconds:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    seconds:SetScript("OnEscapePressed",function(self)
        self:SetText(tostring(A:ReadOption("antiSpamWindow")))
        self:ClearFocus()
    end)
    local choices={}
    for i,n in ipairs({0,10,30,45,60,120,180,300}) do
        local btn=CreatePill(match,14+(i-1)*67,188,62,tostring(n),function()
            seconds:SetText(tostring(n))
            blur()
            A:ApplySeconds(n)
        end)
        choices[n]=btn
    end
    p.seconds=seconds
    function p:refresh(stats)
        strip:refresh(stats)
        for _,control in ipairs(controls) do control:refresh() end
        local current=A:ReadOption("antiSpamWindow")
        if not seconds:HasFocus() then seconds:SetText(tostring(current)) end
        for n,b in pairs(choices) do b:select(n==current) end
    end
end

local function notifications(root,p)
    local delivery=card(p,0,199,L.delivery)
    local controls={
        picker(root,delivery,40,"chatFrame"),
        picker(root,delivery,76,"sound"),
        CreateOptionRow(delivery,113,"classColor"),
        CreateOptionRow(delivery,154,"shorten"),
    }
    local fmt=card(p,210,252,L.format)
    local preview=label(fmt,14,109,534,51,"",C.text,"ChatFontNormal")
    preview:SetWordWrap(true)
    local errorText=label(fmt,14,164,534,26,"",C.danger,"GameFontHighlightSmall")
    label(fmt,14,81,534,22,L.preview,C.muted,"GameFontHighlightSmall")
    local function update(text)
        errorText:SetText("")
        preview:SetText(A:Preview(text))
    end
    local box=CreateInputBox(fmt,14,42,534,400,L.format,update)
    p.formatBox=box
    local function revert()
        box:SetText(A:ReadOption("outputFormat"))
        box:SetCursorPosition(0)
        update(box:GetText())
    end
    local function save()
        if A:ApplyFormat(box:GetText()) then blur(); revert()
        else errorText:SetText(L.formatError) end
    end
    box:SetScript("OnEnterPressed",save)
    box:SetScript("OnEscapePressed",function() blur(); revert() end)
    CreateButton(fmt,14,204,134,32,L.save,save,"primary")
    CreateButton(fmt,158,204,185,32,L.test,function()
        A:PostNotification(A:Preview(box:GetText()))
    end)
    CreateButton(fmt,353,204,195,32,L.reset,function()
        root:confirm(L.reset,L.resetBody,L.reset,function() A:ApplyFormat(); revert() end,true)
    end,"ghost")
    function p:refresh()
        for _,control in ipairs(controls) do control:refresh() end
        if not self.initialized then revert(); self.initialized=true end
    end
end

local function rules(root,p)
    local entry=card(p,0,97,L.rules)
    local query,filter,editing="","all",nil
    local warning=label(entry,14,71,530,22,"",C.danger,"GameFontHighlightSmall")
    local input=CreateInputBox(entry,14,39,332,120,L.saveHint.."  "..L.example)
    local add,cancel,list,search
    local function reset()
        editing=nil
        input:SetText("")
        input:ClearFocus()
        warning:SetText("")
        add.title:SetText(L.add)
        cancel:SetDisabledState(true)
    end
    local function submit()
        local raw=strtrim(input:GetText())
        local ok,err=A:SaveRule(raw,editing)
        if not ok then
            warning:SetText(L[err])
            input:SetFocus()
            return
        end
        reset()
        filter,query="all",""
        search:SetText("")
        p.reveal=raw
        root:render()
    end
    add=CreateButton(entry,356,39,92,30,L.add,submit,"primary")
    cancel=CreateButton(entry,456,39,92,30,L.cancel,reset,"ghost")
    input:SetScript("OnEnterPressed",submit)
    input:SetScript("OnEscapePressed",reset)
    p.input,p.submit=input,add
    reset()
    local pills={}
    for i,key in ipairs({"all","on","paused","global"}) do
        pills[key]=CreatePill(p,(i-1)*96,110,91,"",function()
            filter=key
            list.offset=0
            root:render()
        end)
        pills[key].title:SetFontObject("GameFontHighlightSmall")
    end
    search=CreateInputBox(p,388,108,174,120,L.search,function(text)
        query=text
        if list then list.offset=0; A:QueueUIRefresh() end
    end)
    p.search,p.pills=search,pills
    local function buildRow(row,width,h)
        local box=checkMark(row,10,11)
        local text=label(row,40,0,width-218,h,"")
        CreateButton(row,width-171,6,84,28,L.edit,function()
            editing=row.key
            input:SetText(editing)
            input:SetFocus()
            warning:SetText("")
            add.title:SetText(L.save)
            cancel:SetDisabledState(false)
        end,"ghost")
        local remove=CreateButton(row,width-85,6,80,28,L.remove,function()
            if editing==row.key then reset() end
            A:RemoveRule(row.key)
        end,"ghost")
        remove.fg=C.danger
        row:SetScript("OnClick",function() A:ToggleRule(row.key) end)
        function row:bind(item)
            self.key,self.hint=item.key,item.key
            box:set(item.enabled,false)
            text:SetText((item.key:gsub("|","||")))
            local color=item.invalid and C.danger or not item.enabled and C.dim
                or item.global and C.accent or C.text
            text:SetTextColor(unpack(color))
        end
    end
    list=CreateVirtualList(p,0,150,562,6,42,buildRow,L.noResults)
    p.list=list
    local count=label(p,0,411,276,44,"",C.muted,"GameFontHighlightSmall")
    local toggle=CreateButton(p,277,420,133,32,"",function() A:ToggleOption("enabled") end)
    local clear=CreateButton(p,420,420,142,32,L.clear,function()
        root:confirm(L.clear,L.clearBody,L.clear,function()
            reset()
            A:ClearRules()
        end,true)
    end,"danger")
    p.clear=clear
    function p:refresh(stats)
        local items,counts=A:RuleView(query,filter)
        for key,b in pairs(pills) do
            local caption=L[key].." ("..counts[key]..")"
            b:select(key==filter,caption)
            b.hint=caption
        end
        if self.reveal then
            for i,item in ipairs(items) do
                if item.key==self.reveal then list.offset=i-1; break end
            end
            self.reveal=nil
        end
        list.empty:SetText(stats.total==0 and L.empty or L.noResults)
        list:update(items)
        count:SetText(A:Stats())
        clear:SetDisabledState(stats.total==0)
        toggle.title:SetText(A:ReadOption("enabled") and L.pause or L.resume)
    end
end

local function help(root,p)
    local sections={
        {L.syntaxHead,L.syntax.."\n"..L.example},
        {L.matchMode,L.escape.."   ".."\\+10    5\\-10    A\\&B"},
        {L.format,L.tokens},
        {L.commands,A.commands},
    }
    local entries={}
    for _,section in ipairs(sections) do
        table.insert(entries,{title=true,text=section[1]})
        for paragraph in section[2]:gmatch("[^\n]+") do
            table.insert(entries,{text=paragraph})
        end
    end
    local list=CreateVirtualList(p,0,0,562,9,51,function(row,w,h)
        local text=label(row,12,0,w-24,h-1,"",C.text,"GameFontHighlightSmall")
        text:SetWordWrap(true)
        function row:bind(item)
            text:SetFontObject(item.title and "GameFontNormal" or "GameFontHighlightSmall")
            text:SetTextColor(unpack(item.title and C.accent or C.text))
            text:SetText(item.text)
            self.hint=item.text
        end
    end,L.empty)
    function p:refresh() list:update(entries) end
end

local pages={overview=overview,rules=rules,general=general,notify=notifications,help=help}
local function buildWindow()
    local root=CreateFrame("Frame","ChatBeaconWindow",UIParent)
    root:Hide()
    root:SetSize(760,540)
    root:SetFrameStrata("DIALOG")
    root:SetMovable(true)
    root:SetClampedToScreen(true)
    root:EnableMouse(true)
    root:SetPoint("CENTER")
    SetFlatBackdrop(root,C.windowBg,C.border)
    local x,y=A:Position()
    W.restore(root,x,y,UIParent)
    local header=SetFlatBackdrop(frame(root,1,1,758,46),C.headerBg)
    rect(header,0,45,758,1,C.border)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart",function() root:StartMoving() end)
    header:SetScript("OnDragStop",function()
        root:StopMovingOrSizing()
        local a,b=root:GetCenter()
        if a and b then
            local scale=root:GetEffectiveScale()/UIParent:GetEffectiveScale()
            A:SavePosition(a-UIParent:GetWidth()/2/scale,b-UIParent:GetHeight()/2/scale)
        end
    end)
    local icon=place(header:CreateTexture(nil,"ARTWORK"),14,7,32,32)
    icon:SetTexture(A.icon)
    icon:SetTexCoord(0.08,0.92,0.08,0.92)
    local title=label(header,56,0,174,45,"ChatBeacon",C.accent,"GameFontNormalLarge")
    local version=label(header,0,0,102,45,"v"..A.version,C.muted,"GameFontHighlightSmall")
    version:ClearAllPoints()
    version:SetPoint("LEFT",title,"LEFT",math.min(title:GetStringWidth()+12,180),0)
    local badge=SetFlatBackdrop(frame(header,470,10,235,25),C.inputBg,C.borderDim)
    local status=label(badge,4,0,227,25,"",C.cyan,"GameFontHighlightSmall","CENTER")
    local close=CreateButton(header,715,6,34,34,"×",function() A:HideUI() end,"ghost")
    close.title:SetFontObject("GameFontNormalLarge")
    local sidebar=SetFlatBackdrop(frame(root,1,47,166,492),C.sidebarBg)
    rect(sidebar,165,0,1,492,C.border)
    label(sidebar,15,437,138,21,"/cb    /cbcfg",C.muted,"GameFontHighlightSmall")
    label(sidebar,15,460,138,20,"/cb help",C.dim,"GameFontHighlightSmall")
    root.nav,root.pages={},{}
    for i,key in ipairs({"overview","rules","general","notify","help"}) do
        local b=frame(sidebar,0,16+(i-1)*42,165,38,"Button")
        local mark=rect(b,0,0,3,38,C.accent)
        local caption=label(b,16,0,key=="rules" and 105 or 145,38,L[key],C.text,"GameFontNormal")
        local number=label(b,120,0,36,38,"",C.muted,"GameFontHighlightSmall","RIGHT")
        function b:update()
            local selected=root.selected==key
            SetFlatBackdrop(self,selected and C.accentBg or self.over and C.rowHoverBg or C.clear)
            mark:SetShown(selected)
            caption:SetTextColor(unpack(selected and C.accent or self.over and C.text or C.muted))
            if key=="rules" then number:SetText(tostring(A:Summary().total)) end
        end
        b:SetScript("OnEnter",function(self) self.over=true; self:update() end)
        b:SetScript("OnLeave",function(self) self.over=false; self:update() end)
        b:SetScript("OnClick",function() A:ShowUI(key) end)
        root.nav[key]=b
    end
    buildOverlay(root)
    function root:render()
        if not self:IsShown() or not self.selected then return end
        local stats=A:Summary()
        status:SetText(stats.state.."  ·  "..stats.active.." / "..stats.total)
        for _,b in pairs(self.nav) do b:update() end
        self.pages[self.selected]:refresh(stats)
    end
    function root:select(key)
        if self.overlay:IsShown() then return end
        blur()
        if not self.pages[key] then
            local p=frame(self,182,62,562,462)
            p:Hide()
            local ok,err=pcall(pages[key],self,p)
            if not ok then error(err) end
            self.pages[key]=p
        end
        self.selected=key
        for k,p in pairs(self.pages) do p:SetShown(k==key) end
        self:render()
    end
    root:SetScript("OnHide",function(self)
        self.overlay:Hide()
        blur()
        untip()
    end)
    setEscapeTarget("ChatBeaconWindow")
    return root
end

local function report(err)
    print("|cffff7676ChatBeacon UI|r  "..tostring(err))
end

function A:RefreshUI()
    self:MinimapButtonUpdate()
    if self.window and self.window:IsShown() then self.window:render() end
end
function A:QueueUIRefresh()
    if self.pendingUI or not self.window or not self.window:IsShown() then return end
    if not (C_Timer and C_Timer.After) then return self:RefreshUI() end
    self.pendingUI=true
    C_Timer.After(0.15,function()
        self.pendingUI=nil
        if self.window:IsShown() then self.window:render() end
    end)
end

function A:ShowUI(key)
    local ok,err=pcall(function()
        if not self.window then self.window=buildWindow() end
        local f=self.window
        self:RefreshFrames()
        if f.SetScale then
            f:SetScale(math.min(1,UIParent:GetWidth()/772,UIParent:GetHeight()/552))
        end
        f:Show()
        f:Raise()
        f:select(pages[key] and key or "rules")
    end)
    if not ok then report(err) end
    return ok
end
function A:HideUI()
    if self.window then self.window:Hide() end
end
function A:ToggleUI(key)
    if self.window and self.window:IsShown() then self:HideUI()
    else self:ShowUI(key or (self.window and self.window.selected)) end
end

local function closeSystemOptions()
    for _,key in ipairs({"SettingsPanel","InterfaceOptionsFrame","GameMenuFrame"}) do
        local panel=_G[key]
        if panel and panel:IsShown() then
            if HideUIPanel then HideUIPanel(panel) else panel:Hide() end
        end
    end
end

local function launch()
    local ok,err=pcall(closeSystemOptions)
    if not ok then report(err) end
    A:ShowUI("overview")
end

local function registerLauncher()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory)
        and not InterfaceOptions_AddCategory then return end
    local canvas=CreateFrame("Frame")
    canvas.name="ChatBeacon"
    canvas:Hide()
    label(canvas,20,18,380,34,"ChatBeacon  ·  v"..A.version,C.accent,"GameFontNormalLarge")
    A.launcher=CreateButton(canvas,20,66,230,34,L.open,launch,"primary")
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category=Settings.RegisterCanvasLayoutCategory(canvas,canvas.name)
        Settings.RegisterAddOnCategory(category)
    else
        InterfaceOptions_AddCategory(canvas)
    end
end

function A:InitUI()
    local ok,err=pcall(registerLauncher)
    if not ok then report(err) end
end
