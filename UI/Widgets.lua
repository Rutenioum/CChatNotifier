local _, A=...
local W={}
A.W=W

function W.fill(parent,r,g,b,a)
    local bg=parent:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(r,g,b,a or 1)
    return bg
end

function W.text(parent,x,y,width,label,font)
    local t=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    t:SetPoint("TOPLEFT",x,-y)
    t:SetWidth(width)
    t:SetJustifyH("LEFT")
    t:SetText(label or "")
    return t
end

function W.tip(f,get)
    f:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(get(),1,1,1,true)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave",function() GameTooltip:Hide() end)
end

function W.button(parent,x,y,w,label,fn)
    local button=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    button:SetSize(w,26)
    if x then button:SetPoint("TOPLEFT",x,-y) end
    button:SetText(label)
    button:SetScript("OnClick",fn)
    return button
end

function W.input(parent,x,y,width,max)
    local box=CreateFrame("EditBox",nil,parent)
    box:SetPoint("TOPLEFT",x,-y)
    if width then box:SetWidth(width) end
    box:SetHeight(26)
    W.fill(box,0.12,0.18,0.22)
    box:SetFontObject("GameFontHighlight")
    box:SetTextInsets(7,7,0,0)
    box:SetAutoFocus(false)
    box:SetMaxLetters(max)
    box:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    return box
end

function W.window(name,title,width,height)
    local f=CreateFrame("Frame",name,UIParent)
    f:Hide()
    f:SetSize(width,height)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        if self.savePosition then self:savePosition() end
    end)
    W.fill(f,0.025,0.047,0.072,0.98)
    local mark=f:CreateTexture(nil,"ARTWORK")
    mark:SetSize(26,26)
    mark:SetPoint("TOPLEFT",12,-9)
    mark:SetTexture(A.icon)
    W.text(f,46,14,width-90,title,"GameFontNormalLarge")
    local close=CreateFrame("Button",nil,f,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",-4,-4)
    close:SetScript("OnClick",function() f:Hide() end)
    table.insert(UISpecialFrames,name)
    return f
end

function W.restore(f,x,y,relative)
    if type(x)=="number" and type(y)=="number" then
        f:ClearAllPoints()
        f:SetPoint("CENTER",relative,"CENTER",x,y)
    end
end

function W.offset(f,relative)
    local x,y=f:GetCenter()
    local a,b=relative:GetCenter()
    if x and y and a and b then return x-a,y-b end
end
