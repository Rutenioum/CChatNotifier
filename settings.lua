local _addonName, _addon = ...;
local L = _addon:GetLocalization();

local DEFAULTSETTINGS = {
    ["firstStart"] = true,
    ["isActive"] = true,
    ["chatFrame"] = 1,
    ["soundId"] = (SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or "sound/interface/itellmessage.ogg",
    ["showMinimapButton"] = true,
    ["snapToMinimap"] = true,
    ["outputFormat"] = L["CHAT_NOTIFY_FORMAT"], -- fill from localization
    ["version"] = "1.2.3",
    ["antiSpamWindow"] = 45,
    ["classColor"] = true,
};

local SOUNDS = {
    [""] = L["SOUND_NO_SOUND"],
    ["sound/Doodad/LightHouseFogHorn.ogg"] = "Fog horn", 		                    -- 567094
    ["sound/interface/itellmessage.ogg"] = "Whisper", 		                        -- 567421
    ["sound/character/dwarf/dwarfmale/dwarfmaledeatha.ogg"] = "Dwarf", 		        -- 539885
    ["sound/item/weapons/bow/arrowhitc.ogg"] = "Something", 	                    -- 567671
    ["sound/item/weapons/bow/arrowhita.ogg"] = "Something2",                        -- 567672
    ["sound/item/weapons/axe2h/m2haxehitmetalweaponcrit.ogg"] = "Hurts my ears"     -- 567653
};

for _, key in ipairs({"TELL_MESSAGE", "RAID_WARNING", "READY_CHECK", "IG_PLAYER_INVITE",
    "IG_QUEST_LIST_COMPLETE", "MAP_PING"}) do
    if SOUNDKIT and SOUNDKIT[key] then SOUNDS[SOUNDKIT[key]] = key end
end

local function AfterSettingsChange()
    _addon:RefreshColors()
    _addon:MinimapButtonUpdate()
    if CChatNotifier_settings.snapToMinimap then _addon:MinimapButtonSnap() end
end

function _addon:FormatColors(format)
    local default = format:match("<<(%x%x%x%x%x%x)>>")
    local reset = default and ("|cFF" .. default) or "|r"
    format = format:gsub("<<%x%x%x%x%x%x>>", reset):gsub("<>", reset)
    return (format:gsub("<(%x%x%x%x%x%x)>", "|cFF%1"))
end

local function colorBefore(format, token)
    local pos = format:find(token, 1, true)
    if not pos then return "|r" end
    local color = "|r"
    for code in format:sub(1, pos-1):gmatch("|([cr]%x*)") do
        if code:sub(1,1) == "r" then color = "|r"
        elseif #code >= 9 then color = "|" .. code:sub(1,9) end
    end
    return color
end

function _addon:RefreshColors()
    local cfg = CChatNotifier_settings
    local format = self:FormatColors(cfg.outputFormat)
    cfg.mscolor = colorBefore(format, "{MS}")
    cfg.mfcolor = colorBefore(format, "{MF}")
    cfg.mecolor = colorBefore(format, "{ME}")
    cfg.sendercolor = colorBefore(format, "{P}")
end

function _addon:SetupSettings()
    CChatNotifier_data = CChatNotifier_data or {}
    CChatNotifier_settings = CChatNotifier_settings or {}
    local cfg = CChatNotifier_settings
    local previousVersion = cfg.version
    for k, v in pairs(DEFAULTSETTINGS) do
        if cfg[k] == nil then cfg[k] = v end
    end
    local oldDefault = "<ff66ff>[{T}] [{P}]: <ffffaa>{MS}<00ff00>{MF}<ffffaa>{ME}"
    local migrateLegacy = previousVersion ~= DEFAULTSETTINGS.version
        and cfg.outputFormat == L["LEGACY_NOTIFY_FORMAT"]
    if cfg.outputFormat == "" or migrateLegacy or (GetLocale() == "zhCN" and (not previousVersion or previousVersion == "1.1")
        and cfg.outputFormat == oldDefault) then
        cfg.outputFormat = L["CHAT_NOTIFY_FORMAT"]
    end
    cfg.version = DEFAULTSETTINGS.version
    self:RefreshColors()

    -- 创建设置界面画布
    local settings = _addon:GetSettingsBuilder();
    settings:Setup(CChatNotifier_settings, DEFAULTSETTINGS, nil, [[Interface\AddOns\CChatNotifier\img\logos]], 192, 48, nil, 16);
    settings:SetAfterSaveCallback(AfterSettingsChange);  -- 设置保存后的回调函数

    -- 通用设置分组标题
    settings:MakeHeading(L["SETTINGS_HEAD_GENERAL"]);

    -- 聊天框选择下拉菜单（核心问题组件）
    settings:MakeDropdown("chatFrame", L["SETTINGS_CHATFRAME"], L["SETTINGS_CHATFRAME_TT"], 100, function() 
        -- 生成有效聊天窗口列表（过滤隐藏/未停靠的窗口）
        local chatWindows = {};
        if not GetChatWindowInfo then return {[1] = "ChatFrame1"} end
        for i = 1, NUM_CHAT_WINDOWS or 10 do
            local name, _, _, _, _, _, shown, _, docked = GetChatWindowInfo(i);
            if name and name ~= "" and (shown or docked)  then  -- 仅显示可见或已停靠的窗口
                chatWindows[i] = name;
            end
        end
        return chatWindows;
    end, 138);  -- 138为标签宽度

    -- 音效选择下拉菜单
    settings:MakeDropdown("soundId", L["SETTINGS_SOUNDID"], L["SETTINGS_SOUNDID_TT"], 100, function() 
        return SOUNDS;  -- 返回预定义的音效表
    end, 138);

    -- 第一行：小地图相关设置
    local row = settings:MakeSettingsRow();
    settings:MakeCheckboxOption("showMinimapButton", L["SETTINGS_MINIMAP"], L["SETTINGS_MINIMAP_TT"], row);  -- 显示小地图按钮
    settings:MakeCheckboxOption("snapToMinimap", L["SETTINGS_SNAP_MINIMAP"], L["SETTINGS_SNAP_MINIMAP_TT"], row);  -- 吸附到小地图
    settings:MakeCheckboxOption("classColor", L["Sender Class Color"], L["Set if color the sender's name by class"], row)  -- 按职业着色发送者名称

    -- 消息格式分组标题
    settings:MakeHeading(L["SETTINGS_HEAD_FORMAT"]);
    settings:MakeStringRow(L["SETTINGS_FORMAT_DESC"], "LEFT");  -- 格式说明文本

    -- 消息格式编辑框（带实时预览）
    local formatEdit = settings:MakeEditBoxOption("outputFormat", nil, 200, false, nil, nil, 0, nil);
    local prevString = settings:MakeStringRow();
    local function Preview()
        local cfg = CChatNotifier_settings
        local original = cfg.outputFormat
        cfg.outputFormat = formatEdit:GetText()
        _addon:RefreshColors()
        local keyword, message = L["PREVIEW_KEYWORD"], L["PREVIEW_MESSAGE"]
        local first, last = message:find(keyword, 1, true)
        local text = _addon:FormNotifyMsg(keyword, L["PREVIEW_CHANNEL"], L["PREVIEW_PLAYER"],
            message, first, last)
        cfg.outputFormat = original
        _addon:RefreshColors()
        return text
    end
    formatEdit:SetScript("OnTextChanged", function() prevString:SetText(Preview()) end)
    prevString:SetText(Preview())
    row = settings:MakeSettingsRow()
    settings:MakeButton(L["SETTINGS_TEST_CHAT"], function()
        _addon:PostNotification(Preview(), CChatNotifier_settings.chatFrame)
    end, row)

    -- 格式重置按钮
    settings:MakeButton(L["SETTINGS_FORMAT_RESET"], function() 
        CChatNotifier_settings.outputFormat = L["CHAT_NOTIFY_FORMAT"];  -- 重置为本地化默认格式
        _addon:RefreshColors()
        formatEdit:SetText(CChatNotifier_settings.outputFormat);
        formatEdit:SetCursorPosition(0);  -- 光标复位
    end, row);

    -- 防刷屏时间窗口滑动条
    local antispam = settings:MakeSliderOption("antiSpamWindow",L["Antispam Window"],L["Set the time window for blocking spam message.(seconds)"], 0, 60, 1, row)
end