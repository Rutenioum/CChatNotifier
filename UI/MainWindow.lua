local _,A=...
local W,L=A.W,A.L

local function build()
    local cfg=A.cfg
    local f=W.window("ChatBeaconList","ChatBeacon  ·  "..L.title,480,440)
    A.list=f
    f:SetResizable(true)
    if f.SetResizeBounds then f:SetResizeBounds(470,310,950,900)
    else f:SetMinResize(470,310); f:SetMaxResize(950,900) end
    f:SetSize(math.max(470,math.min(950,cfg.width)),math.max(310,math.min(900,cfg.height)))
    W.restore(f,cfg.x,cfg.y,UIParent)
    function f:savePosition()
        cfg.x,cfg.y=W.offset(self,UIParent)
        cfg.width,cfg.height=self:GetWidth(),self:GetHeight()
    end
    local grip=CreateFrame("Button",nil,f)
    grip:SetPoint("BOTTOMRIGHT")
    grip:SetSize(20,20)
    grip:SetNormalTexture("Interface/ChatFrame/UI-ChatIM-SizeGrabber-Up")
    grip:SetScript("OnMouseDown",function() f:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp",function() f:StopMovingOrSizing(); f:savePosition() end)

    local status=W.text(f,16,48,435,"")
    local box=W.input(f,16,72,nil,120)
    box:SetPoint("TOPRIGHT",f,"TOPRIGHT",-194,-72)
    local note=W.text(f,16,103,438,"","GameFontRedSmall")
    f.input=box
    local function cancel()
        f.editing=nil
        box:SetText("")
        box:ClearFocus()
        note:SetText("")
        f.submit:SetText(L.add)
    end
    local function submit()
        local input=strtrim(box:GetText())
        local ok,err=A:SaveRule(input,f.editing)
        if ok then
            cancel()
            f:refresh(input)
        else
            note:SetText(L[err])
            box:SetFocus()
        end
    end
    f.submit=W.button(f,nil,nil,82,L.add,submit)
    f.submit:SetPoint("TOPRIGHT",-106,-72)
    local back=W.button(f,nil,nil,86,L.cancel,cancel)
    back:SetPoint("TOPRIGHT",-16,-72)
    box:SetScript("OnEnterPressed",submit)
    box:SetScript("OnEscapePressed",cancel)
    local rows,offset={},0
    local empty=W.text(f,18,135,427,L.empty)
    local function makeRow(i)
        local row=CreateFrame("Frame",nil,f)
        row:SetPoint("TOPLEFT",14,-122-(i-1)*32)
        row:SetPoint("TOPRIGHT",-14,-122-(i-1)*32)
        row:SetHeight(31)
        if i%2==1 then W.fill(row,0.075,0.116,0.15) end
        row.toggle=W.button(row,2,2,36,"",function() A:ToggleRule(row.key) end)
        row.name=W.text(row,46,8,220,"")
        row.name:SetWordWrap(false)
        row:EnableMouse(true)
        W.tip(row,function() return row.key end)
        local edit=W.button(row,nil,nil,75,L.edit,function()
            f.editing=row.key
            f.submit:SetText(L.save)
            note:SetText("")
            box:SetText(row.key)
            box:SetFocus()
        end)
        edit:SetPoint("RIGHT",-83,0)
        local del=W.button(row,nil,nil,80,L.remove,function()
            if row.key==f.editing then cancel() end
            A:RemoveRule(row.key)
        end)
        del:SetPoint("RIGHT",-1,0)
        rows[i]=row
        return row
    end

    local function footer(x,width,text,fn)
        local btn=W.button(f,nil,nil,width,text,fn)
        btn:SetPoint("BOTTOMLEFT",x,14)
        return btn
    end
    local toggle=footer(14,108,"",function() A:SetOption("enabled",not cfg.enabled) end)
    footer(126,98,L.settings,function() A:OpenSettings("general") end)
    footer(228,84,L.help,function() A:OpenSettings("help") end)
    local confirm
    local clear=footer(316,134,L.clear,function(self)
        if confirm and GetTime()<confirm then
            confirm=nil
            self:SetText(L.clear)
            cancel()
            A:ClearRules()
        else
            confirm=GetTime()+4
            self:SetText(L.confirm)
            if C_Timer and C_Timer.After then C_Timer.After(4,function()
                if confirm and GetTime()>=confirm then confirm=nil; self:SetText(L.clear) end
            end) end
        end
    end)
    local function page(delta)
        offset=offset+delta
        f:refresh()
    end
    local up=W.button(f,nil,nil,36,"<",function() page(-f.count) end)
    up:SetPoint("TOPRIGHT",-100,-40)
    local down=W.button(f,nil,nil,36,">",function() page(f.count) end)
    down:SetPoint("TOPRIGHT",-60,-40)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(_,delta) page(-delta) end)
    function f:refresh(reveal)
        local list=A.index.rows
        self.count=math.max(1,math.floor((self:GetHeight()-174)/32))
        if reveal then
            for i,item in ipairs(list) do
                if item.word==reveal then offset=i-1; break end
            end
        end
        offset=math.max(0,math.min(offset,#list-self.count))
        status:SetWidth(self:GetWidth()-158)
        status:SetText(A:State().."  ·  "..A:Stats())
        toggle:SetText(cfg.enabled and L.pause or L.resume)
        empty:SetShown(#list==0)
        for i=1,math.max(#rows,self.count) do
            local item=list[offset+i]
            local row=rows[i] or makeRow(i)
            if item and i<=self.count then
                row.key=item.word
                local enabled=A.rules[row.key].enabled
                row.toggle:SetText(item.invalid and "?" or enabled and "+" or "-")
                row.name:SetWidth(self:GetWidth()-248)
                local color=not enabled and "|cff899198" or item.invalid and "|cffff6666"
                    or #item.required==0 and "|cffffb550" or "|cffe5f5ff"
                row.name:SetText(color..row.key.."|r")
                row:Show()
            else row:Hide() end
        end
    end
    f:SetScript("OnSizeChanged",function() f:refresh() end)
    f:SetScript("OnShow",function() f:refresh() end)
    f:SetScript("OnHide",function() confirm=nil; clear:SetText(L.clear) end)
end

function A:OpenList()
    if not self.list then build() end
    self.list:Show()
    self.list:Raise()
end
