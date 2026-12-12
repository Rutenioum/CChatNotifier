local _addonName, _addon = ...;
local L = _addon:GetLocalization();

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
local mmicon = _G.CChatNotifierMMIcon;
if not mmicon then
    mmicon = CreateFrame("Button", "CChatNotifierMMIcon", Minimap);
end
mmicon:SetParent(Minimap);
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
mmicon.icon:SetTexture([[Interface\AddOns\CChatNotifier\img\logo]]);
mmicon.icon:SetTexCoord(0.05, 0.95, 0.05, 0.95);
mmicon.icon:SetPoint("CENTER",0,1);


--------------------------------
-- UI functions
--------------------------------

-- Open on click
mmicon:SetScript("OnClick", function(self, arg1)
    _addon:MainUI_OpenList();
end)

-- Tooltip
mmicon:SetScript("OnEnter", function(self, arg1)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT", 3, -10);
	GameTooltip:SetText(L["UI_MMB_OPEN"]);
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
	if CChatNotifier_settings.snapToMinimap then
		self:SetScript("OnUpdate", OnUpdateHandler);
	end
	self:StartMoving();
end)

mmicon:SetScript("OnDragStop", function(self) 
	self:SetScript("OnUpdate", nil);
	self:StopMovingOrSizing();
end)


--------------------------------
-- Addon functions
--------------------------------

--- Snap minimap button to minimap from current position
function _addon:MinimapButtonSnap()
	local x, y = mmicon:GetCenter();
	SnapPosition(x, y);
end

--- Update texture to reflect state
function _addon:MinimapButtonUpdate()
    if CChatNotifier_settings.isActive then
        mmicon.icon:SetTexture([[Interface\AddOns\CChatNotifier\img\logo]]);
    else
        mmicon.icon:SetTexture([[Interface\AddOns\CChatNotifier\img\logoo]]);
    end
    if CChatNotifier_settings.showMinimapButton then
        mmicon:Show();
    else
        mmicon:Hide();
    end
end
