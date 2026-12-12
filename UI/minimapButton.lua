local _addonName, _addon = ...;
local L = _addon.L;

_addon.icon=[[Interface\AddOns\ChatBeacon\img\beacon]]
local atan2 = math.atan2;
if not atan2 then
    atan2 = function(y, x)
        if x > 0 then
            return math.atan(y / x);
        elseif x < 0 and y >= 0 then
            return math.atan(y / x) + math.pi;
        elseif x < 0 then
            return math.atan(y / x) - math.pi;
        elseif y > 0 then
            return math.pi / 2;
        elseif y < 0 then
            return -math.pi / 2;
        end
        return 0;
    end;
end

--------------------------------
-- Setup UI elements
--------------------------------
local mmicon = _G.ChatBeaconMinimap;
if not mmicon then
    mmicon = CreateFrame("Button", "ChatBeaconMinimap", Minimap);
end
mmicon:SetParent(Minimap);
mmicon:Hide()
_addon.MinimapButton = mmicon;

mmicon:SetClampedToScreen(true);
mmicon:SetMovable(true);
mmicon:EnableMouse(true);
mmicon:RegisterForDrag("LeftButton");
mmicon:RegisterForClicks("LeftButtonUp", "RightButtonUp");
mmicon:SetFrameStrata("LOW");
mmicon:SetWidth(31);
mmicon:SetHeight(31);
mmicon:SetFrameLevel(9);
mmicon:SetHighlightTexture([[Interface\Minimap\UI-Minimap-ZoomButton-Highlight]]);
mmicon:SetPoint("BOTTOMLEFT", Minimap, "BOTTOMLEFT", 0, 0);
mmicon.overlay = mmicon.overlay or mmicon:CreateTexture(nil, 'OVERLAY');
mmicon.overlay:SetWidth(53);
mmicon.overlay:SetHeight(53);
mmicon.overlay:SetTexture([[Interface\Minimap\MiniMap-TrackingBorder]]);
mmicon.overlay:SetPoint("TOPLEFT", 0,0);
mmicon.icon = mmicon.icon or mmicon:CreateTexture(nil, "BACKGROUND");
mmicon.icon:SetWidth(20);
mmicon.icon:SetHeight(20);
mmicon.icon:SetTexture(_addon.icon);
mmicon.icon:SetTexCoord(0.05, 0.95, 0.05, 0.95);
mmicon.icon:SetPoint("CENTER",0,1);


--------------------------------
-- UI functions
--------------------------------

-- Open on click
mmicon:SetScript("OnClick", function(self, arg1)
    _addon:OpenList();
end)

-- Tooltip
mmicon:SetScript("OnEnter", function(self, arg1)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT", 3, -10);
	GameTooltip:SetText(L.rules);
	GameTooltip:Show();
end)
mmicon:SetScript("OnLeave", function(self, arg1)
	GameTooltip:Hide();
end)

--- Snap icon to minimap
-- @param refX The x coordinate of the reference point
-- @param refY The y coordinate of the reference point
local function SnapPosition(refX, refY)
	local distTarget = (Minimap:GetWidth()/2 + mmicon:GetWidth()/2 - 5);
	local mmX, mmY = Minimap:GetCenter();
    if not (mmX and mmY and refX and refY) then return end
	local angle = atan2( refY-mmY, refX-mmX );
	mmicon:ClearAllPoints();
	mmicon:SetPoint("CENTER", Minimap, "CENTER", (math.cos(angle) * distTarget), (math.sin(angle) * distTarget));
end

local function OnUpdateHandler()
	local uiScale, cx, cy = UIParent:GetEffectiveScale(), GetCursorPosition();
	if uiScale and cx and cy then
		SnapPosition(cx/uiScale, cy/uiScale);
	end
end

mmicon:SetScript("OnDragStart", function(self)
	if _addon.cfg.snapToMinimap then
		self:SetScript("OnUpdate", OnUpdateHandler);
	end
	self:StartMoving();
end)

mmicon:SetScript("OnDragStop", function(self)
	self:SetScript("OnUpdate", nil);
	self:StopMovingOrSizing()
    if _addon.cfg.snapToMinimap then _addon:MinimapButtonSnap() end
    local relative=_addon.cfg.snapToMinimap and Minimap or UIParent
    _addon.cfg.mapX,_addon.cfg.mapY=_addon.W.offset(self,relative)
end)


--------------------------------
-- Addon functions
--------------------------------

--- Snap minimap button to minimap from current position
function _addon:MinimapButtonSnap()
	local x, y = mmicon:GetCenter();
	SnapPosition(x, y);
end

function _addon:InitMinimap()
    local cfg=self.cfg
    self.W.restore(mmicon,cfg.mapX,cfg.mapY,cfg.snapToMinimap and Minimap or UIParent)
    if cfg.snapToMinimap then self:MinimapButtonSnap() end
    self:MinimapButtonUpdate()
end

function _addon:MinimapButtonUpdate()
    mmicon.icon:SetDesaturated(not self.mode)
    mmicon:SetShown(self.cfg.showMinimapButton)
end
