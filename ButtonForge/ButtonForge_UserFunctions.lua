--[[
    ButtonForge WotLK User Functions / Compatibility Layer
    Added for the 3.3.5a backport alpha6 and extended through v1.69.012.

    This file intentionally starts from the original 0.9.4 WotLK codebase and adds
    low-risk user-facing helpers from newer ButtonForge versions: slash commands,
    profiles, a small public API bridge, and a few safe bar options.
]]

local Util = BFUtil;
local Const = BFConst;
local Bar = BFBar;

ButtonForgeGlobalProfiles = ButtonForgeGlobalProfiles or {};
ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
ButtonForgeDowngradeBackup = ButtonForgeDowngradeBackup or {};
ButtonForge_API1 = ButtonForge_API1 or {};

local function BF_Print(msg, r, g, b)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("ButtonForge: "..tostring(msg), r or 0.5, g or 1, b or 0, 1);
    end
end


local function BF_Trim(s)
    s = tostring(s or "");
    s = string.gsub(s, "^%s+", "");
    s = string.gsub(s, "%s+$", "");
    return s;
end

local function BF_Toboolean(value, current)
    if value == nil or value == "" then return true; end
    value = string.lower(tostring(value));
    if value == "on" or value == "true" or value == "1" or value == "yes" or value == "enable" or value == "enabled" then return true; end
    if value == "off" or value == "false" or value == "0" or value == "no" or value == "disable" or value == "disabled" then return false; end
    if value == "toggle" then return not current; end
    return nil;
end

local function BF_DeepCopy(orig)
    local orig_type = type(orig);
    local copy;
    if orig_type == "table" then
        copy = {};
        for orig_key, orig_value in next, orig, nil do
            copy[BF_DeepCopy(orig_key)] = BF_DeepCopy(orig_value);
        end
    else
        copy = orig;
    end
    return copy;
end

Util.deepcopy = Util.deepcopy or BF_DeepCopy;

-- v1.59.005: emergency recovery profile if the account/global SavedVariables
-- table loads empty while the per-character ButtonForge layout still exists.
-- This does not recover older lost profiles, but it creates a parachute profile
-- before WoW can keep saving an empty global profile list.
local function BF_AutoRecovery_CharKey()
    return (UnitName("player") or "Unknown").." - "..(GetRealmName() or "Unknown");
end

local function BF_AutoRecovery_ProfileCount()
    local count = 0;
    if type(ButtonForgeGlobalProfiles) == "table" then
        for _ in pairs(ButtonForgeGlobalProfiles) do count = count + 1; end
    end
    return count;
end

local function BF_AutoRecovery_CurrentBars()
    if type(ButtonForgeSave) ~= "table" or type(ButtonForgeSave.Bars) ~= "table" then return nil, 0, 0; end
    local bars = ButtonForgeSave.Bars;
    local meaningfulBars = 0;
    local buttons = 0;
    for i = 1, #bars do
        local bar = bars[i];
        if type(bar) == "table" then
            local hasShape = (tonumber(bar.Rows or 0) or 0) > 0 or (tonumber(bar.Cols or 0) or 0) > 0;
            local hasLabel = bar.Label and tostring(bar.Label) ~= "";
            local hasButtons = false;
            if type(bar.Buttons) == "table" then
                for b = 1, #bar.Buttons do
                    local btn = bar.Buttons[b];
                    if type(btn) == "table" and (btn.Mode or btn.KeyBinding or btn.SpellName or btn.ItemName or btn.MacroName or btn.CompanionName or btn.CustomActionName or btn.BonusActionId) then
                        buttons = buttons + 1;
                        hasButtons = true;
                    end
                end
            end
            if hasShape or hasLabel or hasButtons then meaningfulBars = meaningfulBars + 1; end
        end
    end
    return bars, meaningfulBars, buttons;
end

local function BF_AutoRecovery_UniqueKey(base)
    ButtonForgeGlobalProfiles = ButtonForgeGlobalProfiles or {};
    local key = string.upper(tostring(base or "AUTO_RECOVERY"));
    key = string.gsub(key, "[^A-Z0-9_%-]", "_");
    if not ButtonForgeGlobalProfiles[key] then return key; end
    local i = 2;
    while ButtonForgeGlobalProfiles[key.."_"..tostring(i)] do i = i + 1; end
    return key.."_"..tostring(i);
end

local function BF_AutoRecovery_Prune(maxKeep)
    maxKeep = maxKeep or 5;
    if type(ButtonForgeGlobalProfiles) ~= "table" then return; end
    local found = {};
    for key, profile in pairs(ButtonForgeGlobalProfiles) do
        if type(profile) == "table" and (profile.Recovery == true or string.find(tostring(profile.Name or ""), "^AUTO%-RECOVERY")) then
            table.insert(found, {Key = key, Sort = tostring(profile.RecoveryTimeKey or profile.Date or profile.Name or key)});
        end
    end
    table.sort(found, function(a, b) return tostring(a.Sort) > tostring(b.Sort); end);
    for i = maxKeep + 1, #found do
        ButtonForgeGlobalProfiles[found[i].Key] = nil;
    end
end

local function BF_AutoRecovery_SaveKeybindProfile(profileName, keyBase)
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    ButtonForgeGlobalSettings.KeybindProfiles = ButtonForgeGlobalSettings.KeybindProfiles or {};
    local bindings = {};
    local seen = {};
    local bars = ButtonForgeSave and ButtonForgeSave.Bars;
    if type(bars) ~= "table" then return; end
    for bi = 1, #bars do
        local bar = bars[bi];
        local barName = (bar and bar.Label and tostring(bar.Label) ~= "" and tostring(bar.Label)) or ("#"..tostring(bi));
        local buttons = bar and bar.Buttons;
        if type(buttons) == "table" then
            for slot = 1, #buttons do
                local btn = buttons[slot];
                local key = type(btn) == "table" and btn.KeyBinding;
                if key and key ~= "" then
                    table.insert(bindings, {Bar = barName, BarIndex = bi, Slot = slot, Key = tostring(key)});
                    seen[string.upper(tostring(key))] = true;
                end
            end
        end
    end
    local unique = 0;
    for _ in pairs(seen) do unique = unique + 1; end
    if #bindings > 0 then
        local keyProfileKey = string.upper(tostring(profileName or keyBase or "AUTO-RECOVERY"));
        ButtonForgeGlobalSettings.KeybindProfiles[keyProfileKey] = {
            Name = profileName,
            RecoveryKey = keyBase,
            Date = date("%d/%m/%Y %H:%M:%S"),
            Char = UnitName("player"),
            Realm = GetRealmName(),
            Recovery = true,
            Bindings = bindings,
            Count = #bindings,
            UniqueKeys = unique,
        };
    end
end

function Util.CreateEmergencyRecoveryProfile(force, reason)
    ButtonForgeGlobalProfiles = ButtonForgeGlobalProfiles or {};
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    ButtonForgeGlobalSettings.ActiveProfileByChar = ButtonForgeGlobalSettings.ActiveProfileByChar or {};

    local bars, barCount, buttonCount = BF_AutoRecovery_CurrentBars();
    if not bars or barCount <= 0 then return false; end
    if not force and BF_AutoRecovery_ProfileCount() > 0 then return false; end

    local charName = UnitName("player") or "Unknown";
    local realm = GetRealmName() or "Unknown";
    local className = select(2, UnitClass("player"));
    local visibleDate = date("%d/%m/%Y %H:%M");
    local keyDate = date("%Y-%m-%d_%H%M%S");
    local visibleName = "AUTO-RECOVERY - "..charName.." - "..visibleDate;
    local key = BF_AutoRecovery_UniqueKey("AUTO_RECOVERY_"..charName.."_"..keyDate);

    ButtonForgeGlobalProfiles[key] = {
        Name = visibleName,
        Date = visibleDate,
        Realm = realm,
        Char = charName,
        Class = className,
        Recovery = true,
        RecoveryReason = reason or "Global profiles were empty while character bars existed",
        RecoveryBuild = "WotLK 3.3.5a v1.59.005",
        RecoveryTimeKey = keyDate,
        BarCount = barCount,
        ButtonCount = buttonCount,
        Bars = BF_DeepCopy(bars),
    };
    ButtonForgeGlobalSettings.ActiveProfileByChar[BF_AutoRecovery_CharKey()] = visibleName;
    ButtonForgeGlobalSettings.LastAutoRecoveryProfile = visibleName;
    ButtonForgeGlobalSettings.LastAutoRecoveryKey = key;
    ButtonForgeGlobalSettings.LastAutoRecoveryDate = visibleDate;
    ButtonForgeGlobalSettings.LastAutoRecoveryReason = reason or "Global profiles were empty while character bars existed";
    BF_AutoRecovery_SaveKeybindProfile(visibleName, key);
    BF_AutoRecovery_Prune(5);

    BF_Print("Global profiles were empty, but current bars exist. Created emergency profile: "..visibleName, 1, 0.82, 0.2);
    return true;
end

local BF_AutoRecoveryFrame = CreateFrame("Frame");
BF_AutoRecoveryFrame:RegisterEvent("PLAYER_LOGIN");
BF_AutoRecoveryFrame:SetScript("OnEvent", function()
    Util.CreateEmergencyRecoveryProfile(false, "Global profiles were empty while character bars existed");
end);

-- Guard against loading saved variables created by the modern 1.x/Retail branch.
-- The 0.9.4 WotLK code is stable, but modern saved data can contain fields/options
-- this client should not try to interpret.
local BF_OriginalUpdateSavedData = Util.UpdateSavedData;
function Util.UpdateSavedData()
    if type(ButtonForgeSave) == "table" and type(ButtonForgeSave["Version"]) == "number" and ButtonForgeSave["Version"] > 0.9 then
        local charKey = (UnitName("player") or "Unknown").." - "..(GetRealmName() or "Unknown");
        ButtonForgeDowngradeBackup[charKey] = BF_DeepCopy(ButtonForgeSave);
        BFSave = nil;
        ButtonForgeSave = nil;
        BF_Print("Ignored newer Retail/1.x saved data and started a clean WotLK profile. Backup saved in ButtonForgeDowngradeBackup.", 1, 0.8, 0.2);
    end
    BF_OriginalUpdateSavedData();
end

-- Callback bridge for the public API.
Util.CallbackFunctions = Util.CallbackFunctions or {};
Util.CallbackArgs = Util.CallbackArgs or {};

local BF_NilCallbackArg = {};

function Util.RegisterCallback(callback, arg)
    if type(callback) ~= "function" then return; end
    table.insert(Util.CallbackFunctions, callback);
    Util.CallbackArgs[#Util.CallbackFunctions] = arg == nil and BF_NilCallbackArg or arg;
end

function Util.UnregisterCallback(callback, arg)
    for i = #(Util.CallbackFunctions), 1, -1 do
        local storedArg = Util.CallbackArgs[i];
        if storedArg == BF_NilCallbackArg then storedArg = nil; end
        if Util.CallbackFunctions[i] == callback and storedArg == arg then
            table.remove(Util.CallbackFunctions, i);
            table.remove(Util.CallbackArgs, i);
        end
    end
end

function Util.CallbackEvent(event, ...)
    local args = {...};
    for i = 1, #(Util.CallbackFunctions) do
        local cb = Util.CallbackFunctions[i];
        local cbarg = Util.CallbackArgs[i];
        if cbarg == BF_NilCallbackArg then cbarg = nil; end
        xpcall(function() cb(cbarg, event, unpack(args)); end, geterrorhandler());
    end
end

local BF_OriginalLoad = Util.Load;
function Util.Load(...)
    BF_OriginalLoad(...);
    Util.CallbackEvent("INITIALISED");
end

local BF_OriginalNewButton = Util.NewButton;
function Util.NewButton(...)
    local newButton = BF_OriginalNewButton(...);
    if newButton and newButton.Widget then
        Util.CallbackEvent("BUTTON_ALLOCATED", newButton.Widget:GetName());
    end
    return newButton;
end

local BF_OriginalDeallocateButton = Util.DeallocateButton;
function Util.DeallocateButton(value)
    local name = value and value.Widget and value.Widget:GetName();
    local result = BF_OriginalDeallocateButton(value);
    if name and result ~= false then
        Util.CallbackEvent("BUTTON_DEALLOCATED", name);
    end
    return result;
end

local function BF_FindBar(name)
    if not name or name == "" then return nil; end
    local index = tonumber(name);
    if index and Util.ActiveBars[index] then return Util.ActiveBars[index]; end
    local upperName = string.upper(name);
    for i = 1, #(Util.ActiveBars) do
        local bar = Util.ActiveBars[i];
        local label = bar.BarSave and bar.BarSave["Label"];
        if label and string.upper(label) == upperName then return bar; end
    end
    return nil;
end

local function BF_BarName(bar, i)
    if not bar then return "<none>"; end
    local label = bar.BarSave and bar.BarSave["Label"];
    if label and label ~= "" then return label; end
    return "#"..tostring(i or "?");
end

-- v1.52.002: make keybind text stay cleaner on very small bars / UI scale.
-- The old ActionButtonTemplate hotkey font can become jagged or unreadable when
-- both the bar and the global UI scale are small.  We keep the same key text,
-- but switch to a cleaner narrow font and compensate the local font size based
-- on the button's effective scale.
local function BF_GetButtonEffectiveScale(button)
    if button and button.Widget and button.Widget.GetEffectiveScale then
        local ok, scale = pcall(button.Widget.GetEffectiveScale, button.Widget);
        if ok and tonumber(scale) and tonumber(scale) > 0 then return tonumber(scale); end
    end
    local scale = 1;
    local bar = button and button.Widget and button.Widget:GetParent() and button.Widget:GetParent().ParentBar;
    if UIParent and UIParent.GetScale then
        local ok, uiScale = pcall(UIParent.GetScale, UIParent);
        if ok and tonumber(uiScale) and tonumber(uiScale) > 0 then scale = scale * tonumber(uiScale); end
    end
    if bar and bar.BarSave and tonumber(bar.BarSave["Scale"]) then
        scale = scale * tonumber(bar.BarSave["Scale"]);
    elseif bar and tonumber(bar.Scale) then
        scale = scale * tonumber(bar.Scale);
    end
    return scale;
end

local function BF_ApplyKeybindSmallScaleFont(button)
    if Util.ApplyTextStyleToButton then Util.ApplyTextStyleToButton(button); return; end
    if not button or not button.WHotKey then return; end
    local eff = BF_GetButtonEffectiveScale(button);
    local font = "Fonts\\FRIZQT__.TTF";
    local size = 12;
    local flags = "OUTLINE";

    if eff <= 0.42 then
        font = "Fonts\\ARIALN.TTF";
        size = 18;
    elseif eff <= 0.52 then
        font = "Fonts\\ARIALN.TTF";
        size = 16;
    elseif eff <= 0.65 then
        font = "Fonts\\ARIALN.TTF";
        size = 14;
    end

    if button.WHotKey.SetFont then button.WHotKey:SetFont(font, size, flags); end
    if button.WHotKey.SetShadowOffset then button.WHotKey:SetShadowOffset(0, 0); end
    if button.WHotKey.SetJustifyH then button.WHotKey:SetJustifyH("LEFT"); end
    if button.WHotKey.SetJustifyV then button.WHotKey:SetJustifyV("TOP"); end
    if button.WHotKey.SetWidth and button.Widget and button.Widget.GetWidth then
        local ok, width = pcall(button.Widget.GetWidth, button.Widget);
        if ok and tonumber(width) then button.WHotKey:SetWidth(math.max(24, tonumber(width) + 12)); end
    end
    if button.WHotKey.SetHeight and button.Widget and button.Widget.GetHeight then
        local ok, height = pcall(button.Widget.GetHeight, button.Widget);
        if ok and tonumber(height) then button.WHotKey:SetHeight(math.max(12, tonumber(height) * 0.45)); end
    end
end


local function BF_GetBarGap(bar)
    local gap = bar and bar.BarSave and tonumber(bar.BarSave["ButtonGap"]);
    if gap == nil then gap = Const.BG or 0; end
    if gap < 0 then gap = 0; end
    if gap > 64 then gap = 64; end
    return gap;
end

local function BF_RefreshButtonTextOptions(bar, button)
    if not bar or not button then return; end
    local save = bar.BarSave or {};
    if button.WName and button.Mode == "macro" then
        if save["MacroTextOn"] ~= false then
            button.WName:SetText(button.MacroName or (button.ButtonSave and button.ButtonSave["MacroName"]) or "");
            button.WName:Show();
        else
            button.WName:SetText("");
            button.WName:Hide();
        end
    end
    if button.WHotKey then
        local key = button.ButtonSave and button.ButtonSave["KeyBinding"];
        if key and key ~= "" then
            if save["KeyBindTextOn"] ~= false then
                button.WHotKey:SetText(GetBindingText(key, "KEY_", 1));
                BF_ApplyKeybindSmallScaleFont(button);
                button.WHotKey:Show();
            else
                button.WHotKey:Hide();
            end
        end
    end
end

local function BF_RefreshBarTextOptions(bar)
    if not bar or not bar.Buttons then return; end
    for i = 1, #bar.Buttons do
        BF_RefreshButtonTextOptions(bar, bar.Buttons[i]);
    end
end

local function BF_ApplyBarGap(bar, gap, silent)
    if not bar or not bar.BarSave or not bar.Buttons then return false; end
    if InCombatLockdown and InCombatLockdown() then
        if not silent then BF_Print("Cannot change button gap during combat.", 1, 0.2, 0.2); end
        return false;
    end
    gap = tonumber(gap);
    if gap == nil then gap = BF_GetBarGap(bar); end
    if gap < 0 then gap = 0; end
    if gap > 64 then gap = 64; end

    local bsize = (Const.BS or 36) + gap;
    local gfrac = 0;
    if bsize ~= 0 then gfrac = gap / bsize; end
    bar.BG = gap;
    bar.BSize = bsize;
    bar.GFrac = gfrac;
    bar.BarSave["ButtonGap"] = gap;

    local cols = tonumber(bar.Cols or bar.BarSave["Cols"] or 1) or 1;
    local rows = tonumber(bar.Rows or bar.BarSave["Rows"] or 1) or 1;
    for r = 1, rows do
        for c = 1, cols do
            local idx = (r - 1) * cols + c;
            local button = bar.Buttons[idx];
            if button and button.Widget then
                button.Widget:ClearAllPoints();
                button.Widget:SetPoint("TOPLEFT", bar.ButtonFrame, "TOPLEFT", (c - 1) * bsize, (1 - r) * bsize);
            end
        end
    end

    local scale = tonumber(bar.BarSave["Scale"] or 1) or 1;
    local left = bar.ControlFrame and bar.ControlFrame:GetLeft();
    local top = bar.ControlFrame and bar.ControlFrame:GetTop();
    local width = (cols * bsize - gap) * scale;
    local height = (rows * bsize - gap) * scale;

    if bar.ControlFrame then
        bar.ControlFrame:SetSize(width + Const.I2, height + Const.I2);
        if left and top then
            bar.ControlFrame:ClearAllPoints();
            bar.ControlFrame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top);
            bar.BarSave["Left"] = left;
            bar.BarSave["Top"] = top;
        end
    end
    if bar.Background and bar.ControlFrame then
        bar.Background:SetSize(bar.ControlFrame:GetWidth(), bar.ControlFrame:GetHeight());
        bar.Background:ClearAllPoints();
        bar.Background:SetPoint("TOPLEFT", bar.ControlFrame, "TOPLEFT");
    end
    if bar.TileTexture then
        bar.TileTexture:SetSize(width, height);
        bar.TileTexture:SetTexCoord(0, cols - gfrac, 0, rows - gfrac);
    end
    if bar.ReflowUI then bar:ReflowUI(); end
    return true;
end

local function BF_ShowBarInfo(bar)
    if not bar then
        BF_Print("Usage: /bufo -bar <name/#> -info");
        return;
    end
    local save = bar.BarSave or {};
    BF_Print("Bar info: "..BF_BarName(bar));
    BF_Print("Buttons: "..tostring((save["Rows"] or bar.Rows or 0) * (save["Cols"] or bar.Cols or 0)).."  rows="..tostring(save["Rows"] or bar.Rows).." cols="..tostring(save["Cols"] or bar.Cols));
    BF_Print("Scale="..tostring(save["Scale"] or 1).."  gap="..tostring(BF_GetBarGap(bar)).."  alpha="..tostring(save["Alpha"] or 1));
    BF_Print("Macro text="..tostring(save["MacroTextOn"] ~= false).."  keybind text="..tostring(save["KeyBindTextOn"] ~= false));
    BF_Print("Tooltips="..tostring(save["TooltipsOn"]).."  locked="..tostring(save["ButtonsLocked"]).."  empty buttons="..tostring(save["GridAlwaysOn"]));
    BF_Print("Visibility macro: "..tostring(save["VDriver"] or ""));
    if save["StanceGroup"] then BF_Print("Stance page: group="..tostring(save["StanceGroup"]).." page="..tostring(save["StancePage"]).." live="..tostring(save["StanceLiveVDriver"] or "")); end
    if save["Left"] and save["Top"] then
        BF_Print("Position: left="..tostring(math.floor(save["Left"] + 0.5)).." top="..tostring(math.floor(save["Top"] + 0.5)));
    end
end


local BF_ResolveStanceMode;
local function BF_GetStancePages(mode)
    mode = BF_ResolveStanceMode(mode);

    if mode == "warrior" then
        return {
            {Name="Battle", Condition="[stance:1] show; hide"},
            {Name="Defensive", Condition="[stance:2] show; hide"},
            {Name="Berserker", Condition="[stance:3] show; hide"},
        };
    elseif mode == "druid" then
        return {
            {Name="Caster", Condition="[nostance] show; hide"},
            {Name="Bear", Condition="[stance:1] show; hide"},
            {Name="Aquatic", Condition="[stance:2] show; hide"},
            {Name="Cat", Condition="[stance:3] show; hide"},
            {Name="Travel", Condition="[stance:4] show; hide"},
            {Name="MoonkinTree", Condition="[stance:5] show; hide"},
        };
    elseif mode == "rogue" then
        return {
            {Name="Normal", Condition="[nostealth] show; hide"},
            {Name="Stealth", Condition="[stealth] show; hide"},
        };
    elseif mode == "priest" then
        return {
            {Name="Normal", Condition="[nostance] show; hide"},
            {Name="Shadowform", Condition="[stance:1] show; hide"},
        };
    elseif mode == "deathknight" then
        return {
            {Name="Normal", Condition="[nostance] show; hide"},
            {Name="BloodPresence", Condition="[stance:1] show; hide"},
            {Name="FrostPresence", Condition="[stance:2] show; hide"},
            {Name="UnholyPresence", Condition="[stance:3] show; hide"},
        };
    elseif mode == "paladin" or mode == "hunter" or mode == "mage" or mode == "warlock" or mode == "shaman" then
        -- These classes do not normally need WotLK stance paging. Keeping a named mode
        -- makes Auto clearer in the GUI without creating hidden pages that never show.
        return {
            {Name="Normal", Condition="show"},
        };
    else
        return {
            {Name="Normal", Condition="[nostance] show; hide"},
            {Name="Stance1", Condition="[stance:1] show; hide"},
            {Name="Stance2", Condition="[stance:2] show; hide"},
            {Name="Stance3", Condition="[stance:3] show; hide"},
        };
    end
end

local function BF_FindStancePage(group, page)
    if not group or not page then return nil; end
    local g = string.upper(tostring(group));
    local p = string.upper(tostring(page));
    for i = 1, #(Util.ActiveBars) do
        local bar = Util.ActiveBars[i];
        local save = bar and bar.BarSave;
        if save and save["StanceGroup"] and save["StancePage"] then
            if string.upper(tostring(save["StanceGroup"])) == g and string.upper(tostring(save["StancePage"])) == p then
                return bar;
            end
        end
    end
    return nil;
end

local function BF_ListStancePages(group)
    if not group or group == true or group == "" then
        BF_Print("Usage: /bufo -liststancepages <group>");
        return;
    end
    local found = false;
    local g = string.upper(tostring(group));
    BF_Print("Stance pages for "..tostring(group)..":");
    for i = 1, #(Util.ActiveBars) do
        local bar = Util.ActiveBars[i];
        local save = bar and bar.BarSave;
        if save and save["StanceGroup"] and string.upper(tostring(save["StanceGroup"])) == g then
            found = true;
            BF_Print("- "..tostring(save["StancePage"]).." -> "..BF_BarName(bar, i).." : "..tostring(save["StanceLiveVDriver"] or save["VDriver"] or ""));
        end
    end
    if not found then BF_Print("No stance pages found for group: "..tostring(group), 1, 0.5, 0.2); end
end

local function BF_SetStancePageLive(bar, condition)
    if not bar or not bar.BarSave then return; end
    bar.BarSave["StanceLiveVDriver"] = condition;
    if bar.SetVD then bar:SetVD(condition); else bar.BarSave["VDriver"] = condition; end
end

local function BF_NormalizeStanceMode(mode)
    mode = string.lower(tostring(mode or "auto"));
    if mode == "death knight" or mode == "death_knight" or mode == "dk" then mode = "deathknight"; end
    return mode;
end


BF_ResolveStanceMode = function(mode)
    mode = BF_NormalizeStanceMode(mode);
    if mode ~= "auto" then return mode; end
    local _, class = UnitClass("player");
    class = class or "";
    if class == "WARRIOR" then return "warrior";
    elseif class == "DRUID" then return "druid";
    elseif class == "ROGUE" then return "rogue";
    elseif class == "PRIEST" then return "priest";
    elseif class == "DEATHKNIGHT" then return "deathknight";
    elseif class == "PALADIN" then return "paladin";
    elseif class == "HUNTER" then return "hunter";
    elseif class == "MAGE" then return "mage";
    elseif class == "WARLOCK" then return "warlock";
    elseif class == "SHAMAN" then return "shaman";
    end
    return "basic";
end

local function BF_EnsureAlpha44Settings()
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    ButtonForgeGlobalSettings.StanceGroupModes = ButtonForgeGlobalSettings.StanceGroupModes or {};
    ButtonForgeGlobalSettings.StanceGroupModeLocks = ButtonForgeGlobalSettings.StanceGroupModeLocks or {};
    if ButtonForgeGlobalSettings.AutoBackupRiskyActions == nil then ButtonForgeGlobalSettings.AutoBackupRiskyActions = true; end
    return ButtonForgeGlobalSettings;
end

local function BF_GroupKey(group)
    if not group or group == true or group == "" then return nil; end
    return string.upper(tostring(group));
end

local function BF_GetStoredStanceMode(group)
    local key = BF_GroupKey(group);
    if not key then return nil; end
    local settings = BF_EnsureAlpha44Settings();
    local mode = settings.StanceGroupModes and settings.StanceGroupModes[key];
    if mode and mode ~= "" then return BF_NormalizeStanceMode(mode); end
    return nil;
end

local function BF_SetStoredStanceMode(group, mode)
    local key = BF_GroupKey(group);
    if not key then return; end
    local settings = BF_EnsureAlpha44Settings();
    settings.StanceGroupModes[key] = BF_NormalizeStanceMode(mode or "auto");
end

local function BF_IsStanceGroupModeLocked(group)
    local key = BF_GroupKey(group);
    if not key then return false; end
    local settings = BF_EnsureAlpha44Settings();
    return settings.StanceGroupModeLocks and settings.StanceGroupModeLocks[key] and true or false;
end

function Util.GetStanceGroupMode(group)
    return BF_GetStoredStanceMode(group);
end

function Util.IsStanceGroupModeLocked(group)
    return BF_IsStanceGroupModeLocked(group);
end

function Util.SetStanceGroupModeLock(group, locked, mode, silent)
    local key = BF_GroupKey(group);
    if not key then
        BF_Print("Usage: /bufo -lockstancegroup <group> [-mode druid|warrior|...]");
        return false;
    end
    local settings = BF_EnsureAlpha44Settings();
    local resolved = mode and BF_ResolveStanceMode(mode) or BF_GetStoredStanceMode(group);
    if not resolved then
        for i = 1, #(Util.ActiveBars or {}) do
            local save = Util.ActiveBars[i] and Util.ActiveBars[i].BarSave;
            if save and save["StanceGroup"] and string.upper(tostring(save["StanceGroup"])) == key and save["StanceMode"] then
                resolved = save["StanceMode"];
                break;
            end
        end
    end
    resolved = BF_ResolveStanceMode(resolved or "auto");
    settings.StanceGroupModes[key] = resolved;
    settings.StanceGroupModeLocks[key] = locked and true or nil;
    if not silent then
        BF_Print((locked and "Locked" or "Unlocked").." stance group '"..tostring(group).."' mode="..tostring(resolved)..".");
    end
    return true;
end

local function BF_BuildWantedStancePageMap(pages)
    local wanted = {};
    for i = 1, #(pages or {}) do
        wanted[string.upper(tostring(pages[i].Name or ""))] = true;
    end
    return wanted;
end

local function BF_PruneForeignStancePages(group, pages, keepBar, mode)
    if not group or not pages then return 0; end
    if InCombatLockdown and InCombatLockdown() then return 0; end
    local g = string.upper(tostring(group));
    local wanted = BF_BuildWantedStancePageMap(pages);
    local seen = {};
    local targets = {};
    for i = 1, #(Util.ActiveBars or {}) do
        local bar = Util.ActiveBars[i];
        local save = bar and bar.BarSave;
        if bar ~= keepBar and save and save["StanceGroup"] and string.upper(tostring(save["StanceGroup"])) == g then
            local pageKey = string.upper(tostring(save["StancePage"] or ""));
            local remove = false;
            if pageKey == "" or not wanted[pageKey] then
                remove = true;
            elseif seen[pageKey] then
                remove = true;
            else
                seen[pageKey] = true;
            end
            if remove then table.insert(targets, bar); end
        end
    end
    for i = 1, #targets do
        if targets[i] and targets[i].BarSave then Util.DeallocateBar(targets[i]); end
    end
    return #targets;
end

local function BF_CreateStancePages(sourceBar, mode)
    if not sourceBar or not sourceBar.BarSave then
        BF_Print("Usage: /bufo -bar <name/#> -stancepages auto|warrior|druid|rogue|priest|deathknight|paladin|hunter|mage|warlock|shaman|basic");
        return;
    end
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot create stance pages during combat.", 1, 0.2, 0.2);
        return;
    end

    mode = BF_ResolveStanceMode(mode);
    local group = BF_BarName(sourceBar);
    local lockedMode = BF_GetStoredStanceMode(group);
    if BF_IsStanceGroupModeLocked(group) and lockedMode and lockedMode ~= mode then
        BF_Print("Stance group '"..tostring(group).."' is locked to "..tostring(lockedMode)..". Unlock it before rebuilding as "..tostring(mode)..".", 1, 0.35, 0.2);
        return;
    end
    BF_SetStoredStanceMode(group, mode);
    local pages = BF_GetStancePages(mode);
    if not pages or #pages == 0 then return; end

    -- A stance group can only safely represent ONE mode at a time.
    -- Re-running Create/Update in a different mode now rebuilds the group instead
    -- of appending off-class pages with overlapping [stance:n] drivers.
    local pruned = BF_PruneForeignStancePages(group, pages, sourceBar, mode);

    local sourceSave = sourceBar.BarSave;
    sourceSave["StanceGroup"] = group;
    sourceSave["StancePage"] = pages[1].Name;
    sourceSave["StancePageIndex"] = 1;
    sourceSave["StanceMode"] = tostring(mode or "auto");
    BF_SetStancePageLive(sourceBar, pages[1].Condition);

    for i = 2, #pages do
        local page = pages[i];
        local existing = BF_FindStancePage(group, page.Name);
        if existing then
            existing.BarSave["StanceGroup"] = group;
            existing.BarSave["StancePage"] = page.Name;
            existing.BarSave["StancePageIndex"] = i;
            existing.BarSave["StanceMode"] = tostring(mode or "auto");
            BF_SetStancePageLive(existing, page.Condition);
        else
            local copy = BF_DeepCopy(sourceSave);
            copy["Label"] = group.."-"..page.Name;
            copy["StanceGroup"] = group;
            copy["StancePage"] = page.Name;
            copy["StancePageIndex"] = i;
            copy["StanceMode"] = tostring(mode or "auto");
            copy["StanceLiveVDriver"] = page.Condition;
            copy["VDriver"] = page.Condition;
            copy["Order"] = #(Util.ActiveBars);
            if Util.EnsureSavedDataShape then Util.EnsureSavedDataShape(false); else ButtonForgeSave = ButtonForgeSave or {}; ButtonForgeSave.Bars = ButtonForgeSave.Bars or {}; end
            table.insert(ButtonForgeSave.Bars, copy);
            Util.NewBar(copy["Left"] or 0, copy["Top"] or 0, copy);
        end
    end

    local extra = "";
    if pruned and pruned > 0 then extra = "  Removed "..tostring(pruned).." off-mode/duplicate page(s)."; end
    BF_Print("Created/updated "..tostring(#pages).." stance pages for "..group.."."..extra.." Use /bufo -liststancepages "..group);
    BF_Print("Edit one page with: /bufo -stanceedit "..group.." -page "..pages[1].Name.."   Restore live mode with: /bufo -stancelive "..group);
end

local function BF_SetStanceEdit(group, pageName)
    if not group or group == true or not pageName or pageName == true then
        BF_Print("Usage: /bufo -stanceedit <group> -page <pageName>");
        return;
    end
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot edit stance pages during combat.", 1, 0.2, 0.2);
        return;
    end
    local g = string.upper(tostring(group));
    local p = string.upper(tostring(pageName));
    local found = false;
    local pageFound = false;
    for i = 1, #(Util.ActiveBars) do
        local bar = Util.ActiveBars[i];
        local save = bar and bar.BarSave;
        if save and save["StanceGroup"] and string.upper(tostring(save["StanceGroup"])) == g then
            found = true;
            if save["StancePage"] and string.upper(tostring(save["StancePage"])) == p then
                pageFound = true;
                if bar.SetVD then bar:SetVD("show"); else save["VDriver"] = "show"; end
            else
                if bar.SetVD then bar:SetVD("hide"); else save["VDriver"] = "hide"; end
            end
        end
    end
    if pageFound then
        BF_Print("Stance edit mode: showing "..tostring(group).." / "..tostring(pageName).." only. Use /bufo -stancelive "..tostring(group).." when finished.");
    elseif found then
        BF_Print("Page not found in group "..tostring(group)..": "..tostring(pageName), 1, 0.5, 0.2);
    else
        BF_Print("No stance pages found for group: "..tostring(group), 1, 0.5, 0.2);
    end
end

local function BF_SetStanceLive(group)
    if not group or group == true then
        BF_Print("Usage: /bufo -stancelive <group>");
        return;
    end
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot restore stance pages during combat.", 1, 0.2, 0.2);
        return;
    end
    local g = string.upper(tostring(group));
    local found = false;
    for i = 1, #(Util.ActiveBars) do
        local bar = Util.ActiveBars[i];
        local save = bar and bar.BarSave;
        if save and save["StanceGroup"] and string.upper(tostring(save["StanceGroup"])) == g then
            found = true;
            BF_SetStancePageLive(bar, save["StanceLiveVDriver"] or save["VDriver"] or "show");
        end
    end
    if found then BF_Print("Restored live stance visibility for "..tostring(group)..".");
    else BF_Print("No stance pages found for group: "..tostring(group), 1, 0.5, 0.2); end
end

local function BF_AlignStancePages(group, sourcePage)
    if not group or group == true then
        BF_Print("Usage: /bufo -stancealign <group> [-page <sourcePage>]");
        return;
    end
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot align stance pages during combat.", 1, 0.2, 0.2);
        return;
    end
    local source = nil;
    if sourcePage and sourcePage ~= true then source = BF_FindStancePage(group, sourcePage); end
    if not source then source = BF_FindBar(group) or BF_FindStancePage(group, "Battle") or BF_FindStancePage(group, "Normal") or BF_FindStancePage(group, "Caster"); end
    if not source or not source.BarSave then
        BF_Print("Could not find source page for group: "..tostring(group), 1, 0.5, 0.2);
        return;
    end
    local g = string.upper(tostring(group));
    local save = source.BarSave;
    local count = 0;
    for i = 1, #(Util.ActiveBars) do
        local bar = Util.ActiveBars[i];
        local bs = bar and bar.BarSave;
        if bs and bs["StanceGroup"] and string.upper(tostring(bs["StanceGroup"])) == g and bar ~= source then
            bs["Left"] = save["Left"];
            bs["Top"] = save["Top"];
            bs["Rows"] = save["Rows"];
            bs["Cols"] = save["Cols"];
            bs["Scale"] = save["Scale"];
            bs["ButtonGap"] = save["ButtonGap"];
            bs["MacroTextOn"] = save["MacroTextOn"];
            bs["KeyBindTextOn"] = save["KeyBindTextOn"];
            if bar.SetPosition then bar:SetPosition(save["Left"], save["Top"]); end
            if bar.SetNumButtons then bar:SetNumButtons(save["Cols"] or bar.Cols, save["Rows"] or bar.Rows); end
            if bar.SetScale then bar:SetScale(save["Scale"] or 1); end
            BF_ApplyBarGap(bar, save["ButtonGap"], true);
            BF_RefreshBarTextOptions(bar);
            count = count + 1;
        end
    end
    BF_Print("Aligned "..tostring(count).." stance pages to "..BF_BarName(source)..".");
end

-- Apply persisted user-function settings when a bar is configured.
if Bar and Bar.Configure then
    local BF_OriginalBarConfigure = Bar.Configure;
    function Bar:Configure(barSave)
        -- Runtime markers are invalid after constructing/recycling a bar.
        self.BFDualSpecButtonsSpec, self.BFDualSpecButtonsSave = nil, nil;
        self.BFDualSpecLayoutSpec, self.BFDualSpecLayoutSave = nil, nil;
        self.BFDualSpecCapturedSpec, self.BFDualSpecCapturedSave = nil, nil;
        BF_OriginalBarConfigure(self, barSave);
        if self.BarSave then
            if self.BarSave["ButtonGap"] == nil then self.BarSave["ButtonGap"] = Const.BG or 0; end
            BF_ApplyBarGap(self, self.BarSave["ButtonGap"], true);
            BF_RefreshBarTextOptions(self);
            if self.BarSave["Alpha"] then
                local a = tonumber(self.BarSave["Alpha"]);
                if a then
                    self.ControlFrame:SetAlpha(a);
                    self.ButtonFrame:SetAlpha(a);
                end
            end
        end
    end
end

-- The WotLK base was written around a global Const.BG. Reapply per-bar gap after
-- operations that internally use the global value so saved custom gaps survive.
if Bar and Bar.SetNumButtons then
    local BF_OriginalSetNumButtons = Bar.SetNumButtons;
    function Bar:SetNumButtons(cols, rows)
        local result = BF_OriginalSetNumButtons(self, cols, rows);
        BF_ApplyBarGap(self, self.BarSave and self.BarSave["ButtonGap"], true);
        BF_RefreshBarTextOptions(self);
        return result;
    end
end

if Bar and Bar.SetButtonsFromSave then
    local BF_OriginalSetButtonsFromSave = Bar.SetButtonsFromSave;
    function Bar:SetButtonsFromSave()
        local result = BF_OriginalSetButtonsFromSave(self);
        BF_ApplyBarGap(self, self.BarSave and self.BarSave["ButtonGap"], true);
        BF_RefreshBarTextOptions(self);
        return result;
    end
end

if Bar and Bar.SetScale then
    local BF_OriginalSetScale = Bar.SetScale;
    function Bar:SetScale(scale, noCheck)
        local result = BF_OriginalSetScale(self, scale, noCheck);
        BF_ApplyBarGap(self, self.BarSave and self.BarSave["ButtonGap"], true);
        BF_RefreshBarTextOptions(self);
        return result;
    end
end

if BFButton and BFButton.SetEnvMacro then
    local BF_OriginalSetEnvMacro = BFButton.SetEnvMacro;
    function BFButton:SetEnvMacro(index, name, body)
        local result = BF_OriginalSetEnvMacro(self, index, name, body);
        local bar = self.Widget and self.Widget:GetParent() and self.Widget:GetParent().ParentBar;
        if bar then BF_RefreshButtonTextOptions(bar, self); end
        return result;
    end
end

if BFButton and BFButton.SetKeyBind then
    local BF_OriginalSetKeyBind = BFButton.SetKeyBind;
    function BFButton:SetKeyBind(key)
        local result = BF_OriginalSetKeyBind(self, key);
        local bar = self.Widget and self.Widget:GetParent() and self.Widget:GetParent().ParentBar;
        if bar then BF_RefreshButtonTextOptions(bar, self); end
        return result;
    end
end


local function BF_ListBars()
    if #(Util.ActiveBars) == 0 then
        BF_Print("No bars exist yet. Use /bufo -createbar <name>");
        return;
    end
    BF_Print("Bars:");
    for i = 1, #(Util.ActiveBars) do
        local bar = Util.ActiveBars[i];
        local save = bar.BarSave or {};
        BF_Print(i..": "..BF_BarName(bar, i).."  rows="..tostring(save["Rows"] or bar.Rows).." cols="..tostring(save["Cols"] or bar.Cols).." scale="..tostring(save["Scale"] or 1).." gap="..tostring(BF_GetBarGap(bar)));
    end
end

local function BF_Tokenize(msg)
    local tokens = {};
    local i = 1;
    msg = msg or "";
    while i <= string.len(msg) do
        while i <= string.len(msg) and string.match(string.sub(msg, i, i), "%s") do i = i + 1; end
        if i > string.len(msg) then break; end
        local c = string.sub(msg, i, i);
        if c == '"' then
            local j = string.find(msg, '"', i + 1, true);
            if j then
                table.insert(tokens, string.sub(msg, i + 1, j - 1));
                i = j + 1;
            else
                table.insert(tokens, string.sub(msg, i + 1));
                break;
            end
        else
            local j = string.find(msg, "%s", i);
            if j then
                table.insert(tokens, string.sub(msg, i, j - 1));
                i = j + 1;
            else
                table.insert(tokens, string.sub(msg, i));
                break;
            end
        end
    end
    return tokens;
end

local function BF_ParseSlash(msg)
    local tokens = BF_Tokenize(msg);
    local flags = {};
    local order = {};
    local i = 1;
    while i <= #tokens do
        local token = tokens[i];
        if string.sub(token, 1, 1) == "-" then
            local key = string.lower(token);
            local val = true;
            if tokens[i + 1] and string.sub(tokens[i + 1], 1, 1) ~= "-" then
                val = tokens[i + 1];
                i = i + 1;
            end
            flags[key] = val;
            table.insert(order, key);
        end
        i = i + 1;
    end
    return flags, order;
end

local function BF_ProfileKey(name)
    if not name or name == true then return nil; end
    name = BF_Trim(name);
    if name == "" then return nil; end
    return string.upper(name);
end

local function BF_ProfileCharKey()
    return (UnitName("player") or "Unknown").." - "..(GetRealmName() or "Unknown");
end

local function BF_GetProfileRecord(profileName)
    local key = BF_ProfileKey(profileName);
    return key and ButtonForgeGlobalProfiles and ButtonForgeGlobalProfiles[key] or nil, key;
end

local function BF_EnsureSubProfileTable(profile)
    if type(profile) ~= "table" then return nil; end
    if type(profile.SubProfiles) ~= "table" then profile.SubProfiles = {}; end
    return profile.SubProfiles;
end

local function BF_GetSubProfileRecord(parentName, subName)
    local profile = BF_GetProfileRecord(parentName);
    if type(profile) ~= "table" or not subName or subName == true then return nil; end
    local subs = profile.SubProfiles;
    if type(subs) ~= "table" then return nil; end
    local key = BF_ProfileKey(subName);
    return key and subs[key] or nil, key, profile;
end

local function BF_SetActiveSubProfile(parentName, subName)
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    ButtonForgeGlobalSettings.ActiveProfileByChar = ButtonForgeGlobalSettings.ActiveProfileByChar or {};
    ButtonForgeGlobalSettings.ActiveSubProfileByChar = ButtonForgeGlobalSettings.ActiveSubProfileByChar or {};
    local parent = BF_GetProfileRecord(parentName);
    ButtonForgeGlobalSettings.ActiveProfileByChar[BF_ProfileCharKey()] = (parent and parent.Name) or tostring(parentName or "");
    if subName and subName ~= "" then
        ButtonForgeGlobalSettings.ActiveSubProfileByChar[BF_ProfileCharKey()] = {
            ParentProfile = (parent and parent.Name) or tostring(parentName or ""),
            SubProfile = tostring(subName),
            Date = date("%c"),
        };
    else
        ButtonForgeGlobalSettings.ActiveSubProfileByChar[BF_ProfileCharKey()] = nil;
    end
end

local function BF_ClearActiveSubProfile()
    if ButtonForgeGlobalSettings and type(ButtonForgeGlobalSettings.ActiveSubProfileByChar) == "table" then
        ButtonForgeGlobalSettings.ActiveSubProfileByChar[BF_ProfileCharKey()] = nil;
    end
end


-- v1.69.013: profile/subprofile snapshots include the visual text/cooldown
-- settings that live in ButtonForgeGlobalSettings.  These are intentionally
-- limited to profile-like presentation settings; account/navigation state such
-- as minimap position, active profile markers, backups, import/export caches,
-- and reports remain global and are not changed by loading a profile.
local BF_PROFILE_SETTING_KEYS = {
    "TextStyle",
    "CooldownText",
    "DrDamageIntegration",
};
local BF_PROFILE_SETTING_KEY_MAP = {};
for i = 1, #BF_PROFILE_SETTING_KEYS do BF_PROFILE_SETTING_KEY_MAP[BF_PROFILE_SETTING_KEYS[i]] = true; end

local function BF_MakeProfileSettingsSnapshot()
    local src = ButtonForgeGlobalSettings;
    if type(src) ~= "table" then return nil; end
    local out = {};
    local any = false;
    for i = 1, #BF_PROFILE_SETTING_KEYS do
        local key = BF_PROFILE_SETTING_KEYS[i];
        if src[key] ~= nil then
            out[key] = BF_DeepCopy(src[key]);
            any = true;
        end
    end
    return any and out or nil;
end

local function BF_ApplyProfileSettingsSnapshot(snapshot, templateOnly)
    if templateOnly then return; end
    if type(snapshot) ~= "table" or type(snapshot.Settings) ~= "table" then return; end
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    for key, value in pairs(snapshot.Settings) do
        if BF_PROFILE_SETTING_KEY_MAP[key] then
            ButtonForgeGlobalSettings[key] = BF_DeepCopy(value);
        end
    end
    if Util.RefreshButtonTextStyle then Util.RefreshButtonTextStyle(); end
    if Util.RefreshNativeCooldownText then Util.RefreshNativeCooldownText(); end
    if Util.RefreshDrDamage then Util.RefreshDrDamage(true); end
end

local function BF_MakeProfileSnapshot(name, parentName)
    if Util.SyncDualSpecLayoutSnapshots then Util.SyncDualSpecLayoutSnapshots("save profile snapshot"); end
    if Util.SyncDualSpecButtonSnapshots then Util.SyncDualSpecButtonSnapshots("save profile snapshot"); end
    return {
        Name = name,
        ParentProfile = parentName,
        Date = date("%c"),
        Realm = GetRealmName(),
        Char = UnitName("player"),
        Bars = BF_DeepCopy(ButtonForgeSave and ButtonForgeSave.Bars or {}),
        Settings = BF_MakeProfileSettingsSnapshot(),
    };
end

local function BF_ApplyProfileSnapshot(snapshot, label, templateOnly)
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot load a profile during combat.", 1, 0.2, 0.2);
        return false;
    end
    if type(snapshot) ~= "table" or type(snapshot.Bars) ~= "table" then
        BF_Print("Profile snapshot is empty or invalid: "..tostring(label or "unknown"), 1, 0.2, 0.2);
        return false;
    end
    ButtonForgeSave = ButtonForgeSave or {};
    ButtonForgeSave.UndoProfileBars = BF_DeepCopy(ButtonForgeSave.Bars or {});
    for i = #(Util.ActiveBars or {}), 1, -1 do
        Util.DeallocateBar(Util.ActiveBars[i]);
    end
    ButtonForgeSave.Bars = BF_DeepCopy(snapshot.Bars or {});
    BF_ApplyProfileSettingsSnapshot(snapshot, templateOnly);
    if templateOnly then
        for i = 1, #(ButtonForgeSave.Bars) do
            if type(ButtonForgeSave.Bars[i]) == "table" then
                ButtonForgeSave.Bars[i].DualSpecButtons = nil;
                ButtonForgeSave.Bars[i].DualSpecButtonMode = nil;
                ButtonForgeSave.Bars[i].DualSpecLastAppliedSpec = nil;
                ButtonForgeSave.Bars[i].DualSpecLayouts = nil;
                ButtonForgeSave.Bars[i].DualSpecLayoutMode = nil;
                ButtonForgeSave.Bars[i].DualSpecLastAppliedLayoutSpec = nil;
                ButtonForgeSave.Bars[i].DualSpecSharedButtons = nil;
            end
        end
    end
    for i = 1, #(ButtonForgeSave.Bars) do
        Util.NewBar(0, 0, ButtonForgeSave.Bars[i]);
    end
    if templateOnly then
        for i = 1, #(Util.ActiveButtons or {}) do
            if Util.ActiveButtons[i].Mode ~= "bonusaction" then
                Util.ActiveButtons[i]:SetCommandFromTriplet();
            end
        end
    else
        if Util.ApplyDualSpecLayouts then Util.ApplyDualSpecLayouts(false, "profile load", true); end
        if Util.ApplyDualSpecButtons then Util.ApplyDualSpecButtons(false, "profile load", true); end
    end
    if Util.RefreshCompanions then Util.RefreshCompanions(); end
    if Util.RefreshMacros then Util.RefreshMacros(); end
    if Util.RefreshEquipmentSets then Util.RefreshEquipmentSets(); end
    if Util.RefreshSpells then Util.RefreshSpells(); end
    if Util.RefreshGridStatus then Util.RefreshGridStatus(); end
    if Util.RefreshLiveButtonVisuals then Util.RefreshLiveButtonVisuals(true, true); end
    BF_Print("Loaded "..tostring(label or "profile")..".");
    return true;
end

function Util.SaveProfile(profileName)
    if not profileName or profileName == "" or profileName == true then
        BF_Print("Usage: /bufo -saveprofile <name>");
        return;
    end
    local key = BF_ProfileKey(profileName);
    if not key then BF_Print("Profile name is empty.", 1, 0.2, 0.2); return; end
    local existing = ButtonForgeGlobalProfiles[key];
    local profile = BF_MakeProfileSnapshot(profileName, nil);
    profile.ParentProfile = nil;
    -- v1.69.012: normal profile saves remain compatible but preserve the
    -- optional subprofile collection under that parent profile.
    if type(existing) == "table" and type(existing.SubProfiles) == "table" then
        profile.SubProfiles = BF_DeepCopy(existing.SubProfiles);
    end
    ButtonForgeGlobalProfiles[key] = profile;
    BF_ClearActiveSubProfile();
    BF_Print("Saved profile '"..profileName.."'.");
end

function Util.LoadProfile(profileName, templateOnly)
    if InCombatLockdown() then
        BF_Print("Cannot load a profile during combat.", 1, 0.2, 0.2);
        return;
    end
    if not profileName or profileName == "" or profileName == true then
        BF_Print("Usage: /bufo -loadprofile <name>");
        return;
    end
    local profile = ButtonForgeGlobalProfiles[string.upper(profileName)];
    if not profile then
        BF_Print("Profile not found: "..tostring(profileName), 1, 0.2, 0.2);
        return;
    end
    ButtonForgeSave.UndoProfileBars = BF_DeepCopy(ButtonForgeSave.Bars or {});
    for i = #(Util.ActiveBars), 1, -1 do
        Util.DeallocateBar(Util.ActiveBars[i]);
    end
    ButtonForgeSave.Bars = BF_DeepCopy(profile.Bars or {});
    BF_ApplyProfileSettingsSnapshot(profile, templateOnly);
    if templateOnly then
        for i = 1, #(ButtonForgeSave.Bars) do
            if type(ButtonForgeSave.Bars[i]) == "table" then
                ButtonForgeSave.Bars[i].DualSpecButtons = nil;
                ButtonForgeSave.Bars[i].DualSpecButtonMode = nil;
                ButtonForgeSave.Bars[i].DualSpecLastAppliedSpec = nil;
                ButtonForgeSave.Bars[i].DualSpecLayouts = nil;
                ButtonForgeSave.Bars[i].DualSpecLayoutMode = nil;
                ButtonForgeSave.Bars[i].DualSpecLastAppliedLayoutSpec = nil;
                ButtonForgeSave.Bars[i].DualSpecSharedButtons = nil;
            end
        end
    end
    for i = 1, #(ButtonForgeSave.Bars) do
        Util.NewBar(0, 0, ButtonForgeSave.Bars[i]);
    end
    if templateOnly then
        for i = 1, #(Util.ActiveButtons) do
            if Util.ActiveButtons[i].Mode ~= "bonusaction" then
                Util.ActiveButtons[i]:SetCommandFromTriplet();
            end
        end
    else
        if Util.ApplyDualSpecLayouts then Util.ApplyDualSpecLayouts(false, "profile load", true); end
        if Util.ApplyDualSpecButtons then Util.ApplyDualSpecButtons(false, "profile load", true); end
    end
    if Util.RefreshCompanions then Util.RefreshCompanions(); end
    if Util.RefreshMacros then Util.RefreshMacros(); end
    if Util.RefreshEquipmentSets then Util.RefreshEquipmentSets(); end
    if Util.RefreshSpells then Util.RefreshSpells(); end
    if Util.RefreshGridStatus then Util.RefreshGridStatus(); end
    if Util.RefreshLiveButtonVisuals then Util.RefreshLiveButtonVisuals(true, true); end
    BF_ClearActiveSubProfile();
    BF_Print("Loaded profile '"..profileName.."'.");
end

function Util.LoadProfileTemplate(profileName)
    Util.LoadProfile(profileName, true);
end

function Util.GetSubProfileNames(parentName)
    local names = {};
    local profile = BF_GetProfileRecord(parentName);
    local subs = profile and profile.SubProfiles;
    if type(subs) ~= "table" then return names; end
    for key, sub in pairs(subs) do
        if type(sub) == "table" then table.insert(names, sub.Name or key); else table.insert(names, key); end
    end
    table.sort(names, function(a, b) return string.lower(tostring(a)) < string.lower(tostring(b)); end);
    return names;
end

function Util.SaveSubProfile(parentName, subName)
    local parent, parentKey = BF_GetProfileRecord(parentName);
    if type(parent) ~= "table" then BF_Print("Parent profile not found: "..tostring(parentName), 1, 0.2, 0.2); return false; end
    if not subName or subName == "" or subName == true then BF_Print("Subprofile name is empty.", 1, 0.2, 0.2); return false; end
    local subKey = BF_ProfileKey(subName);
    if not subKey then BF_Print("Subprofile name is empty.", 1, 0.2, 0.2); return false; end
    local subs = BF_EnsureSubProfileTable(parent);
    local displayParent = parent.Name or parentName;
    local sub = BF_MakeProfileSnapshot(subName, displayParent);
    sub.SubProfiles = nil;
    subs[subKey] = sub;
    parent.Date = parent.Date or date("%c");
    BF_SetActiveSubProfile(displayParent, subName);
    BF_Print("Saved subprofile '"..tostring(subName).."' under profile '"..tostring(displayParent).."'.");
    return true;
end

function Util.LoadSubProfile(parentName, subName, templateOnly)
    local sub, subKey, parent = BF_GetSubProfileRecord(parentName, subName);
    if type(parent) ~= "table" then BF_Print("Parent profile not found: "..tostring(parentName), 1, 0.2, 0.2); return false; end
    if type(sub) ~= "table" then BF_Print("Subprofile not found: "..tostring(subName), 1, 0.2, 0.2); return false; end
    local parentDisplay = parent.Name or parentName;
    local subDisplay = sub.Name or subName;
    local ok = BF_ApplyProfileSnapshot(sub, "subprofile '"..tostring(parentDisplay).." > "..tostring(subDisplay).."'", templateOnly);
    if ok then BF_SetActiveSubProfile(parentDisplay, subDisplay); end
    return ok;
end

function Util.LoadSubProfileTemplate(parentName, subName)
    return Util.LoadSubProfile(parentName, subName, true);
end

function Util.DeleteSubProfile(parentName, subName)
    local sub, subKey, parent = BF_GetSubProfileRecord(parentName, subName);
    if type(parent) ~= "table" then BF_Print("Parent profile not found: "..tostring(parentName), 1, 0.2, 0.2); return false; end
    if not subKey or not parent.SubProfiles or not parent.SubProfiles[subKey] then BF_Print("Subprofile not found: "..tostring(subName), 1, 0.2, 0.2); return false; end
    parent.SubProfiles[subKey] = nil;
    local active = ButtonForgeGlobalSettings and ButtonForgeGlobalSettings.ActiveSubProfileByChar and ButtonForgeGlobalSettings.ActiveSubProfileByChar[BF_ProfileCharKey()];
    if active and BF_ProfileKey(active.ParentProfile) == BF_ProfileKey(parentName) and BF_ProfileKey(active.SubProfile) == subKey then BF_ClearActiveSubProfile(); end
    BF_Print("Deleted subprofile '"..tostring(subName).."' under profile '"..tostring(parent.Name or parentName).."'.");
    return true;
end

function Util.RenameSubProfile(parentName, oldSubName, newSubName)
    local sub, oldKey, parent = BF_GetSubProfileRecord(parentName, oldSubName);
    if type(parent) ~= "table" then BF_Print("Parent profile not found: "..tostring(parentName), 1, 0.2, 0.2); return false; end
    if type(sub) ~= "table" or not oldKey then BF_Print("Subprofile not found: "..tostring(oldSubName), 1, 0.2, 0.2); return false; end
    local newKey = BF_ProfileKey(newSubName);
    if not newKey then BF_Print("New subprofile name is empty.", 1, 0.2, 0.2); return false; end
    if newKey ~= oldKey and parent.SubProfiles and parent.SubProfiles[newKey] then BF_Print("Subprofile already exists under this parent: "..tostring(newSubName), 1, 0.2, 0.2); return false; end
    parent.SubProfiles[oldKey] = nil;
    sub.Name = tostring(newSubName);
    sub.ParentProfile = parent.Name or parentName;
    sub.Date = date("%c");
    parent.SubProfiles[newKey] = sub;
    local active = ButtonForgeGlobalSettings and ButtonForgeGlobalSettings.ActiveSubProfileByChar and ButtonForgeGlobalSettings.ActiveSubProfileByChar[BF_ProfileCharKey()];
    if active and BF_ProfileKey(active.ParentProfile) == BF_ProfileKey(parentName) and BF_ProfileKey(active.SubProfile) == oldKey then BF_SetActiveSubProfile(parent.Name or parentName, newSubName); end
    BF_Print("Renamed subprofile '"..tostring(oldSubName).."' -> '"..tostring(newSubName).."'.");
    return true;
end


BF_SubProfileActionFields = {
    "Mode", "SpellId", "SpellNameRank", "SpellName", "SpellBook",
    "ItemId", "ItemName", "ItemLink", "MacroIndex", "MacroName", "MacroBody",
    "BFMacroLibraryName", "BFMacroName", "BFMacroBody", "BFMacroIcon",
    "CompanionId", "CompanionType", "CompanionIndex", "CompanionName", "CompanionSpellName", "CompanionTexture", "CompanionUnresolved",
    "EquipmentSetId", "EquipmentSetName", "BonusActionId", "CustomActionName"
};
BF_SubProfileVisibilityFields = {
    "VDriver", "HVehicle", "HSpec1", "HSpec2", "HBonusBar", "TempVD", "TempVDSet", "StanceLiveVDriver", "StanceEditVDriver"
};
BF_SubProfileProfileSettingsFields = { "TextStyle", "CooldownText", "DrDamageIntegration" };

function BF_SubProfileCopyMode(mode)
    mode = string.lower(tostring(mode or "Full copy"));
    if string.find(mode, "layout") then return "layout"; end
    if string.find(mode, "button") then return "buttons"; end
    if string.find(mode, "keybind") then return "keybinds"; end
    if string.find(mode, "visibility") then return "visibility"; end
    return "full";
end

function BF_SubProfileBarKey(save, index)
    if type(save) == "table" and save.Label and save.Label ~= "" then return string.upper(tostring(save.Label)); end
    return "#"..tostring(index or "?");
end

function BF_SubProfileFindMatchingBar(bars, sourceSave, sourceIndex)
    if type(bars) ~= "table" then return nil, nil; end
    local label = type(sourceSave) == "table" and sourceSave.Label;
    if label and label ~= "" then
        local upper = string.upper(tostring(label));
        for i = 1, #bars do
            local b = bars[i];
            if type(b) == "table" and b.Label and string.upper(tostring(b.Label)) == upper then return b, i; end
        end
    end
    if bars[sourceIndex] then return bars[sourceIndex], sourceIndex; end
    return nil, nil;
end

function BF_SubProfileButtonCount(save)
    if type(save) ~= "table" then return 0; end
    local rows = tonumber(save.Rows or save["Rows"] or 0) or 0;
    local cols = tonumber(save.Cols or save["Cols"] or 0) or 0;
    local count = rows * cols;
    if count <= 0 and type(save.Buttons) == "table" then count = #save.Buttons; end
    return count;
end

function BF_SubProfileCopyProfileSettings(dst, src)
    if type(dst) ~= "table" or type(src) ~= "table" then return; end
    for i = 1, #BF_SubProfileProfileSettingsFields do
        local field = BF_SubProfileProfileSettingsFields[i];
        if src[field] ~= nil then dst[field] = BF_DeepCopy(src[field]); end
    end
end

function BF_SubProfileActionOnly(srcBtn, dstBtn)
    dstBtn = type(dstBtn) == "table" and dstBtn or {};
    for i = 1, #BF_SubProfileActionFields do dstBtn[BF_SubProfileActionFields[i]] = nil; end
    if type(srcBtn) == "table" then
        for i = 1, #BF_SubProfileActionFields do
            local f = BF_SubProfileActionFields[i];
            if srcBtn[f] ~= nil then dstBtn[f] = BF_DeepCopy(srcBtn[f]); end
        end
    end
    return dstBtn;
end

function BF_SubProfileApplyButtonContents(dstBar, srcBar)
    if type(dstBar) ~= "table" or type(srcBar) ~= "table" then return; end
    dstBar.Buttons = type(dstBar.Buttons) == "table" and dstBar.Buttons or {};
    local srcButtons = type(srcBar.Buttons) == "table" and srcBar.Buttons or {};
    local count = math.max(BF_SubProfileButtonCount(dstBar), BF_SubProfileButtonCount(srcBar), #srcButtons);
    for i = 1, count do
        local key = dstBar.Buttons[i] and dstBar.Buttons[i].KeyBinding;
        dstBar.Buttons[i] = BF_SubProfileActionOnly(srcButtons[i], dstBar.Buttons[i]);
        if key and key ~= "" then dstBar.Buttons[i].KeyBinding = key; end
    end
end

function BF_SubProfileApplyKeybinds(dstBar, srcBar)
    if type(dstBar) ~= "table" or type(srcBar) ~= "table" then return; end
    dstBar.Buttons = type(dstBar.Buttons) == "table" and dstBar.Buttons or {};
    local srcButtons = type(srcBar.Buttons) == "table" and srcBar.Buttons or {};
    local count = math.max(BF_SubProfileButtonCount(dstBar), BF_SubProfileButtonCount(srcBar), #srcButtons);
    for i = 1, count do
        dstBar.Buttons[i] = type(dstBar.Buttons[i]) == "table" and dstBar.Buttons[i] or {};
        local key = srcButtons[i] and srcButtons[i].KeyBinding;
        if key and key ~= "" then dstBar.Buttons[i].KeyBinding = key; else dstBar.Buttons[i].KeyBinding = nil; end
    end
end

function BF_SubProfileApplyVisibility(dstBar, srcBar)
    if type(dstBar) ~= "table" or type(srcBar) ~= "table" then return; end
    for i = 1, #BF_SubProfileVisibilityFields do
        local f = BF_SubProfileVisibilityFields[i];
        if srcBar[f] ~= nil then dstBar[f] = BF_DeepCopy(srcBar[f]); else dstBar[f] = nil; end
    end
end

function BF_SubProfileApplyLayout(dstBar, srcBar)
    if type(dstBar) ~= "table" or type(srcBar) ~= "table" then return BF_DeepCopy(srcBar); end
    local oldButtons = BF_DeepCopy(dstBar.Buttons or {});
    local newBar = BF_DeepCopy(srcBar);
    local count = BF_SubProfileButtonCount(newBar);
    newBar.Buttons = {};
    for i = 1, count do newBar.Buttons[i] = BF_DeepCopy(oldButtons[i] or {}); end
    return newBar;
end

function BF_SubProfileCopyPartial(source, dest, mode)
    local modeKey = BF_SubProfileCopyMode(mode);
    if modeKey == "full" then return BF_DeepCopy(source), true; end
    if type(dest) ~= "table" then return nil, false, "Destination subprofile must already exist for partial copy modes."; end
    local out = BF_DeepCopy(dest);
    out.Bars = type(out.Bars) == "table" and out.Bars or {};
    local srcBars = type(source.Bars) == "table" and source.Bars or {};
    if modeKey == "layout" then BF_SubProfileCopyProfileSettings(out, source); end
    local changed = 0;
    for i = 1, #srcBars do
        local srcBar = srcBars[i];
        if type(srcBar) == "table" then
            local dstBar, dstIndex = BF_SubProfileFindMatchingBar(out.Bars, srcBar, i);
            if modeKey == "layout" then
                local newBar = BF_SubProfileApplyLayout(dstBar, srcBar);
                if dstIndex then out.Bars[dstIndex] = newBar; else table.insert(out.Bars, newBar); end
                changed = changed + 1;
            elseif modeKey == "buttons" then
                if not dstBar then
                    table.insert(out.Bars, BF_DeepCopy(srcBar));
                else
                    BF_SubProfileApplyButtonContents(dstBar, srcBar);
                end
                changed = changed + 1;
            elseif modeKey == "keybinds" then
                if dstBar then BF_SubProfileApplyKeybinds(dstBar, srcBar); changed = changed + 1; end
            elseif modeKey == "visibility" then
                if dstBar then BF_SubProfileApplyVisibility(dstBar, srcBar); changed = changed + 1; end
            end
        end
    end
    if changed == 0 then return nil, false, "No matching bars were changed by this partial copy mode."; end
    return out, true;
end

function Util.CopySubProfile(sourceParentName, sourceSubName, destParentName, destSubName, mode)
    local source, sourceKey, sourceParent = BF_GetSubProfileRecord(sourceParentName, sourceSubName);
    if type(sourceParent) ~= "table" then BF_Print("Source parent profile not found: "..tostring(sourceParentName), 1, 0.2, 0.2); return false; end
    if type(source) ~= "table" then BF_Print("Source subprofile not found: "..tostring(sourceSubName), 1, 0.2, 0.2); return false; end
    local destParent = BF_GetProfileRecord(destParentName);
    if type(destParent) ~= "table" then BF_Print("Destination parent profile not found: "..tostring(destParentName), 1, 0.2, 0.2); return false; end
    local destKey = BF_ProfileKey(destSubName);
    if not destKey then BF_Print("Destination subprofile name is empty.", 1, 0.2, 0.2); return false; end
    if BF_ProfileKey(sourceParentName) == BF_ProfileKey(destParentName) and sourceKey == destKey then
        BF_Print("Source and destination subprofile are the same.", 1, 0.5, 0.2);
        return false;
    end
    local subs = BF_EnsureSubProfileTable(destParent);
    local existingDest = subs[destKey];
    local copy, ok, err = BF_SubProfileCopyPartial(source, existingDest, mode or "Full copy");
    if not ok or type(copy) ~= "table" then BF_Print("Copy subprofile failed: "..tostring(err or "unknown"), 1, 0.2, 0.2); return false; end
    copy.Name = tostring(destSubName);
    copy.ParentProfile = destParent.Name or destParentName;
    copy.Date = date("%c");
    copy.Char = UnitName("player");
    copy.Realm = GetRealmName();
    copy.SubProfiles = nil;
    subs[destKey] = copy;
    BF_Print("Copied subprofile '"..tostring(sourceParent.Name or sourceParentName).." > "..tostring(source.Name or sourceSubName).."' to '"..tostring(destParent.Name or destParentName).." > "..tostring(destSubName).."' ("..tostring(mode or "Full copy")..").");
    return true;
end

local function BF_ProfileBarLabel(barSave, index)
    if not barSave then return ""; end
    local label = barSave["Label"];
    if label and label ~= "" then return label; end
    return "#"..tostring(index or "?");
end

local function BF_FindBarSaveInList(bars, name)
    if type(bars) ~= "table" or not name or name == "" or name == true then return nil, nil; end
    local idx = tonumber(name);
    if idx and bars[idx] then return bars[idx], idx; end
    local upper = string.upper(tostring(name));
    for i = 1, #(bars) do
        local save = bars[i];
        local label = save and save["Label"];
        if label and string.upper(tostring(label)) == upper then return save, i; end
        if string.upper("#"..tostring(i)) == upper then return save, i; end
    end
    return nil, nil;
end

local function BF_EnsureButtonArray(buttons, count)
    local out = {};
    buttons = type(buttons) == "table" and buttons or {};
    for i = 1, count do
        out[i] = BF_DeepCopy(buttons[i] or {});
    end
    return out;
end

-- v1.60.000: transfer/import/export can now explicitly include or exclude
-- source keybinds.  This lets Template-only copy the bar shape while still
-- bringing over the source key layout when requested.
local function BF_ApplyKeybindCopyMode(targetButtons, sourceButtons, count, includeKeybinds, stripWhenDisabled)
    targetButtons = type(targetButtons) == "table" and targetButtons or {};
    sourceButtons = type(sourceButtons) == "table" and sourceButtons or {};
    for i = 1, count do
        targetButtons[i] = type(targetButtons[i]) == "table" and targetButtons[i] or {};
        if includeKeybinds then
            local key = sourceButtons[i] and sourceButtons[i]["KeyBinding"];
            if key and key ~= "" then
                targetButtons[i]["KeyBinding"] = key;
            else
                targetButtons[i]["KeyBinding"] = nil;
            end
        elseif stripWhenDisabled then
            targetButtons[i]["KeyBinding"] = nil;
        end
    end
    return targetButtons;
end

local function BF_MakeBarCopy(sourceSave, destName, templateOnly, existingDestSave, includeKeybinds)
    if type(sourceSave) ~= "table" then return nil; end
    local copy = BF_DeepCopy(sourceSave);
    local rows = tonumber(copy["Rows"] or 1) or 1;
    local cols = tonumber(copy["Cols"] or 1) or 1;
    if rows < 1 then rows = 1; end
    if cols < 1 then cols = 1; end
    local count = rows * cols;

    if destName and destName ~= "" and destName ~= true then
        copy["Label"] = tostring(destName);
    end

    if templateOnly then
        -- Template-only means layout/settings/visibility are copied, but the
        -- source button actions are not. If replacing an existing destination
        -- bar, preserve that destination's button contents where possible.
        copy["DualSpecButtons"] = nil;
        copy["DualSpecButtonMode"] = nil;
        copy["DualSpecLastAppliedSpec"] = nil;
        copy["DualSpecLayouts"] = nil;
        copy["DualSpecLayoutMode"] = nil;
        copy["DualSpecLastAppliedLayoutSpec"] = nil;
        copy["DualSpecSharedButtons"] = nil;
        local existingButtons = existingDestSave and existingDestSave["Buttons"];
        copy["Buttons"] = BF_EnsureButtonArray(existingButtons, count);
        -- Optional template+keybind mode: keep destination actions, copy source keys.
        BF_ApplyKeybindCopyMode(copy["Buttons"], sourceSave["Buttons"], count, includeKeybinds, false);
    else
        copy["Buttons"] = BF_EnsureButtonArray(sourceSave["Buttons"], count);
        -- Plain transfer/import/export modes intentionally strip source keys;
        -- the +keybinds modes preserve them.  Calls that omit includeKeybinds
        -- keep legacy behavior for duplicate/profile/export-string helpers.
        if includeKeybinds ~= nil then
            BF_ApplyKeybindCopyMode(copy["Buttons"], sourceSave["Buttons"], count, includeKeybinds, true);
        end
    end
    return copy;
end

local function BF_SetBarSaveInList(bars, newSave, destName)
    if type(bars) ~= "table" or type(newSave) ~= "table" then return nil; end
    local oldSave, index = BF_FindBarSaveInList(bars, destName or newSave["Label"]);
    if index then
        newSave["Order"] = oldSave and oldSave["Order"] or (index - 1);
        bars[index] = newSave;
        return index, true;
    end
    table.insert(bars, newSave);
    newSave["Order"] = #bars - 1;
    return #bars, false;
end

local function BF_RebuildBarsFromSave(newBars, skipVisualRefresh)
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot rebuild ButtonForge bars during combat.", 1, 0.2, 0.2);
        return false;
    end
    -- Util.DeallocateBar removes its BarSave from ButtonForgeSave.Bars, so keep
    -- the desired save-array separate and assign it after all old live bars are
    -- deallocated. This mirrors Util.LoadProfile's safe rebuild pattern.
    newBars = BF_DeepCopy(newBars or ButtonForgeSave.Bars or {});
    for i = #(Util.ActiveBars), 1, -1 do
        Util.DeallocateBar(Util.ActiveBars[i]);
    end
    ButtonForgeSave.Bars = newBars;
    for i = 1, #(ButtonForgeSave.Bars) do
        Util.NewBar(0, 0, ButtonForgeSave.Bars[i]);
    end
    if Util.RefreshCompanions then Util.RefreshCompanions(); end
    if Util.RefreshMacros then Util.RefreshMacros(); end
    if Util.RefreshEquipmentSets then Util.RefreshEquipmentSets(); end
    if Util.RefreshSpells then Util.RefreshSpells(); end
    if Util.RefreshGridStatus then Util.RefreshGridStatus(); end
    if (not skipVisualRefresh) and Util.RefreshLiveButtonVisuals then Util.RefreshLiveButtonVisuals(true, true); end
    return true;
end


-- Alpha44: safety polish, locked stance modes, auto-backups, setup reports, and keybind manager.
-- Alpha43: repair, scanner, and restore-point helpers.
local function BF_EnsureRepairStorage()
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    ButtonForgeGlobalSettings.RestorePoints = ButtonForgeGlobalSettings.RestorePoints or {};
    return ButtonForgeGlobalSettings.RestorePoints;
end

function Util.CreateRestorePoint(reason, silent)
    ButtonForgeSave = ButtonForgeSave or {};
    ButtonForgeSave.Bars = ButtonForgeSave.Bars or {};
    local points = BF_EnsureRepairStorage();
    local point = {
        Date = date("%c"),
        Reason = tostring(reason or "Manual"),
        Char = UnitName("player"),
        Realm = GetRealmName(),
        Bars = BF_DeepCopy(ButtonForgeSave.Bars or {}),
    };
    table.insert(points, 1, point);
    while #points > 10 do table.remove(points); end
    if not silent then BF_Print("Created restore point: "..point.Reason.." ("..tostring(#point.Bars).." bars)."); end
    return true;
end

function Util.RestoreLastRestorePoint()
    local points = BF_EnsureRepairStorage();
    local point = points[1];
    if not point or type(point.Bars) ~= "table" then
        BF_Print("No ButtonForge restore point exists yet.", 1, 0.5, 0.2);
        return false;
    end
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot restore ButtonForge bars during combat.", 1, 0.2, 0.2);
        return false;
    end
    Util.CreateRestorePoint("Before restore", true);
    if BF_RebuildBarsFromSave(point.Bars) then
        BF_Print("Restored ButtonForge layout from "..tostring(point.Date or "last restore point")..".");
        return true;
    end
    return false;
end

local function BF_ClampValue(v, minv, maxv, defaultv, integer)
    local n = tonumber(v);
    if not n then n = defaultv; end
    if not n then return nil; end
    if n < minv then n = minv; end
    if n > maxv then n = maxv; end
    if integer then n = math.floor(n + 0.5); end
    return n;
end

local function BF_GetRepairBarSaves()
    if ButtonForgeSave and type(ButtonForgeSave.Bars) == "table" then return ButtonForgeSave.Bars; end
    return {};
end

function Util.ClampLayoutValues(silent)
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot clamp bar layout during combat.", 1, 0.2, 0.2);
        return 0;
    end
    local changed = 0;
    local bars = BF_GetRepairBarSaves();
    for i = 1, #bars do
        local save = bars[i];
        if type(save) == "table" then
            local rows = BF_ClampValue(save["Rows"], 1, 40, 1, true);
            local cols = BF_ClampValue(save["Cols"], 1, 40, 12, true);
            local scale = BF_ClampValue(save["Scale"], 0.2, 3, 1, false);
            local alpha = BF_ClampValue(save["Alpha"], 0, 1, 1, false);
            local gap = BF_ClampValue(save["ButtonGap"], 0, 64, Const.BG or 0, true);
            if save["Rows"] ~= rows then save["Rows"] = rows; changed = changed + 1; end
            if save["Cols"] ~= cols then save["Cols"] = cols; changed = changed + 1; end
            if save["Scale"] ~= scale then save["Scale"] = scale; changed = changed + 1; end
            if save["Alpha"] ~= nil and save["Alpha"] ~= alpha then save["Alpha"] = alpha; changed = changed + 1; end
            if save["ButtonGap"] ~= nil and save["ButtonGap"] ~= gap then save["ButtonGap"] = gap; changed = changed + 1; end
            if type(save["Buttons"]) ~= "table" then save["Buttons"] = {}; changed = changed + 1; end
            if save["VDriver"] ~= nil and type(save["VDriver"]) ~= "string" then save["VDriver"] = ""; changed = changed + 1; end
            if save["Left"] == nil then save["Left"] = (UIParent:GetWidth() or 1024) * 0.45; changed = changed + 1; end
            if save["Top"] == nil then save["Top"] = (UIParent:GetHeight() or 768) * 0.55; changed = changed + 1; end
        end
    end
    if changed > 0 then BF_RebuildBarsFromSave(ButtonForgeSave.Bars); end
    if not silent then BF_Print("Clamped/repaired "..tostring(changed).." layout value(s)."); end
    return changed;
end

local function BF_GetGroupRecords()
    local groups = {};
    if not Util.ActiveBars then return groups; end
    for i = 1, #Util.ActiveBars do
        local bar = Util.ActiveBars[i];
        local save = bar and bar.BarSave;
        local group = save and save["StanceGroup"];
        if group and group ~= "" then
            local key = string.upper(tostring(group));
            groups[key] = groups[key] or { Name = group, Bars = {}, Modes = {} };
            table.insert(groups[key].Bars, bar);
            local mode = BF_NormalizeStanceMode(save["StanceMode"] or "auto");
            groups[key].Modes[mode] = (groups[key].Modes[mode] or 0) + 1;
        end
    end
    return groups;
end

local function BF_PickStanceMode(record)
    local stored = record and BF_GetStoredStanceMode(record.Name);
    if stored then return stored; end
    local best, bestCount = nil, 0;
    for mode, count in pairs(record.Modes or {}) do
        if count > bestCount and mode ~= "auto" then best, bestCount = mode, count; end
    end
    if best then return best; end
    for mode, count in pairs(record.Modes or {}) do
        if count > bestCount then best, bestCount = mode, count; end
    end
    return best or "auto";
end

function Util.RepairStanceGroups(silent)
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot repair stance groups during combat.", 1, 0.2, 0.2);
        return 0;
    end
    local repaired = 0;
    local groups = BF_GetGroupRecords();
    for _, record in pairs(groups) do
        local mode = BF_PickStanceMode(record);
        BF_SetStoredStanceMode(record.Name, mode);
        local pages = BF_GetStancePages(mode);
        local wanted = BF_BuildWantedStancePageMap(pages);
        local representative = nil;
        for i = 1, #(record.Bars or {}) do
            local save = record.Bars[i] and record.Bars[i].BarSave;
            if save and string.upper(tostring(save["StancePage"] or "")) == string.upper(tostring(pages[1] and pages[1].Name or "")) then
                representative = record.Bars[i];
                break;
            end
        end
        representative = representative or record.Bars[1];
        repaired = repaired + (BF_PruneForeignStancePages(record.Name, pages, representative, mode) or 0);
        local seen = {};
        for i = 1, #(Util.ActiveBars or {}) do
            local bar = Util.ActiveBars[i];
            local save = bar and bar.BarSave;
            if save and save["StanceGroup"] and string.upper(tostring(save["StanceGroup"])) == string.upper(tostring(record.Name)) then
                local page = tostring(save["StancePage"] or "");
                local pageKey = string.upper(page);
                if pageKey ~= "" and wanted[pageKey] and not seen[pageKey] then
                    seen[pageKey] = true;
                    for pi = 1, #pages do
                        if string.upper(tostring(pages[pi].Name)) == pageKey then
                            save["StancePage"] = pages[pi].Name;
                            save["StancePageIndex"] = pi;
                            save["StanceMode"] = mode;
                            save["StanceLiveVDriver"] = pages[pi].Condition;
                            BF_SetStancePageLive(bar, pages[pi].Condition);
                            repaired = repaired + 1;
                            break;
                        end
                    end
                end
            end
        end
    end
    if not silent then BF_Print("Repaired stance groups/pages: "..tostring(repaired).." change(s)."); end
    return repaired;
end

function Util.CleanOrphanStancePages(silent)
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot clean stance pages during combat.", 1, 0.2, 0.2);
        return 0;
    end
    local removed = 0;
    local seen = {};
    local targets = {};
    for i = 1, #(Util.ActiveBars or {}) do
        local bar = Util.ActiveBars[i];
        local save = bar and bar.BarSave;
        if save and (save["StanceGroup"] or save["StancePage"]) then
            if not save["StanceGroup"] or save["StanceGroup"] == "" or not save["StancePage"] or save["StancePage"] == "" then
                table.insert(targets, bar);
            else
                local key = string.upper(tostring(save["StanceGroup"])).."::"..string.upper(tostring(save["StancePage"]));
                if seen[key] then table.insert(targets, bar); else seen[key] = true; end
            end
        end
    end
    for i = 1, #targets do
        if targets[i] then Util.DeallocateBar(targets[i]); removed = removed + 1; end
    end
    if not silent then BF_Print("Removed "..tostring(removed).." orphan/duplicate stance page(s)."); end
    return removed;
end

function Util.RepairButtonLayers(silent)
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot repair button layers during combat.", 1, 0.2, 0.2);
        return 0;
    end
    local count = 0;
    for i = 1, #(Util.ActiveBars or {}) do
        local bar = Util.ActiveBars[i];
        if bar and bar.BarSave and bar.ButtonFrame then
            if BFConfigureLayer and BFConfigureLayer:IsShown() then
                bar.TempVDSet = true;
                if bar.SetVD then bar:SetVD(bar.BarSave["VDriver"] or ""); else bar.ButtonFrame:Show(); end
                if bar.ButtonFrame then bar.ButtonFrame:Show(); end
            else
                bar.TempVDSet = false;
                if bar.SetVD then bar:SetVD(bar.BarSave["StanceLiveVDriver"] or bar.BarSave["VDriver"] or ""); end
            end
            if bar.SetGridAlwaysOn then bar:SetGridAlwaysOn(bar.BarSave["GridAlwaysOn"] and true or false); end
            if BF_RefreshBarTextOptions then BF_RefreshBarTextOptions(bar); end
            count = count + 1;
        end
    end
    if Util.RefreshLiveButtonVisuals then Util.RefreshLiveButtonVisuals(true, true); end
    if not silent then BF_Print("Refreshed button visibility/layers for "..tostring(count).." bar(s)."); end
    return count;
end

function Util.ResetBrokenVisibilityDrivers(silent)
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot reset visibility drivers during combat.", 1, 0.2, 0.2);
        return 0;
    end
    local count = 0;
    for i = 1, #(Util.ActiveBars or {}) do
        local bar = Util.ActiveBars[i];
        local save = bar and bar.BarSave;
        if save then
            if save["StanceGroup"] and save["StancePage"] then
                if type(save["StanceLiveVDriver"]) ~= "string" or save["StanceLiveVDriver"] == "" or string.find(save["StanceLiveVDriver"], "Managed by Stance", 1, true) then
                    save["StanceLiveVDriver"] = (type(save["VDriver"]) == "string" and save["VDriver"] ~= "" and save["VDriver"]) or "show";
                    count = count + 1;
                end
                BF_SetStancePageLive(bar, save["StanceLiveVDriver"]);
            else
                if type(save["VDriver"]) ~= "string" or string.find(tostring(save["VDriver"]), "Managed by Stance", 1, true) then
                    save["VDriver"] = "";
                    if bar.SetVD then bar:SetVD(""); end
                    count = count + 1;
                end
            end
        end
    end
    if not silent then BF_Print("Reset "..tostring(count).." broken visibility driver(s)."); end
    return count;
end

function Util.ScanLayoutIssues()
    local report = {bars = 0, invalid = 0, stanceGroups = 0, duplicates = 0, bonusBars = 0, hiddenLayerRisk = 0};
    local seenPages = {};
    local groups = {};
    for i = 1, #(Util.ActiveBars or {}) do
        local bar = Util.ActiveBars[i];
        local save = bar and bar.BarSave;
        if save then
            report.bars = report.bars + 1;
            if save["BonusBar"] then report.bonusBars = report.bonusBars + 1; end
            local rows = tonumber(save["Rows"]);
            local cols = tonumber(save["Cols"]);
            local scale = tonumber(save["Scale"] or 1);
            if not rows or not cols or rows < 1 or cols < 1 or rows > 40 or cols > 40 or not scale or scale < 0.2 or scale > 3 or type(save["Buttons"]) ~= "table" then
                report.invalid = report.invalid + 1;
                BF_Print("Invalid layout value: "..BF_BarName(bar, i), 1, 0.75, 0.25);
            end
            if save["StanceGroup"] then
                groups[string.upper(tostring(save["StanceGroup"]))] = true;
                local key = string.upper(tostring(save["StanceGroup"])).."::"..string.upper(tostring(save["StancePage"] or ""));
                if seenPages[key] then
                    report.duplicates = report.duplicates + 1;
                    BF_Print("Duplicate stance page: "..BF_BarName(bar, i).." ("..key..")", 1, 0.5, 0.25);
                else
                    seenPages[key] = true;
                end
            end
            if bar.ButtonFrame and BFConfigureLayer and BFConfigureLayer:IsShown() and not bar.ButtonFrame:IsShown() then
                report.hiddenLayerRisk = report.hiddenLayerRisk + 1;
                BF_Print("Hidden button layer while editing: "..BF_BarName(bar, i), 1, 0.75, 0.25);
            end
        end
    end
    for _ in pairs(groups) do report.stanceGroups = report.stanceGroups + 1; end
    BF_Print("Layout scan: "..report.bars.." bars, "..report.stanceGroups.." stance group(s), "..report.bonusBars.." bonus bar(s).", 0.7, 1, 0.2);
    BF_Print("Issues: invalid="..report.invalid.." duplicate/orphan stance="..report.duplicates.." hidden-layer-risk="..report.hiddenLayerRisk..".", report.invalid + report.duplicates + report.hiddenLayerRisk > 0 and 1 or 0.7, 1, 0.2);
    return report;
end

function Util.RepairAllLayout()
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot repair ButtonForge layout during combat.", 1, 0.2, 0.2);
        return false;
    end
    Util.CreateRestorePoint("Before Repair All", true);
    Util.ClampLayoutValues(true);
    Util.CleanOrphanStancePages(true);
    Util.RepairStanceGroups(true);
    if BF_RepairBonusBars then BF_RepairBonusBars(); end
    Util.ResetBrokenVisibilityDrivers(true);
    Util.RepairButtonLayers(true);
    BF_Print("Repair All finished. A restore point was made first.", 0.7, 1, 0.2);
    return true;
end

local BF_CenterBarSaveOnScreen;

function Util.GetProfileBarNames(profileName)
    local names = {};
    local profile = profileName and ButtonForgeGlobalProfiles[string.upper(tostring(profileName))];
    if not profile or type(profile.Bars) ~= "table" then return names; end
    for i = 1, #(profile.Bars) do
        table.insert(names, BF_ProfileBarLabel(profile.Bars[i], i));
    end
    return names;
end

function Util.ImportBarFromProfile(profileName, sourceBarName, destBarName, templateOnly, includeKeybinds, centerCopy)
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot import bars during combat.", 1, 0.2, 0.2);
        return false;
    end
    if not profileName or profileName == "" or profileName == true then
        BF_Print("Usage: /bufo -importbarfromprofile <profile> -sourcebar <bar> [-destbar <bar>] [-mode full|template]");
        return false;
    end
    local profile = ButtonForgeGlobalProfiles[string.upper(tostring(profileName))];
    if not profile or type(profile.Bars) ~= "table" then
        BF_Print("Profile not found: "..tostring(profileName), 1, 0.2, 0.2);
        return false;
    end
    local srcSave = BF_FindBarSaveInList(profile.Bars, sourceBarName);
    if not srcSave then
        BF_Print("Source bar not found in profile: "..tostring(sourceBarName), 1, 0.2, 0.2);
        return false;
    end
    destBarName = (destBarName and destBarName ~= true and destBarName ~= "") and tostring(destBarName) or (srcSave["Label"] or tostring(sourceBarName));
    local finalBars = BF_DeepCopy(ButtonForgeSave.Bars or {});
    local existingSave = BF_FindBarSaveInList(finalBars, destBarName);
    local copy = BF_MakeBarCopy(srcSave, destBarName, templateOnly, existingSave, includeKeybinds);
    if centerCopy and BF_CenterBarSaveOnScreen then BF_CenterBarSaveOnScreen(copy); end
    ButtonForgeSave.UndoProfileBars = BF_DeepCopy(ButtonForgeSave.Bars or {});
    local index, replaced = BF_SetBarSaveInList(finalBars, copy, destBarName);
    if not BF_RebuildBarsFromSave(finalBars) then return false; end
    BF_Print((templateOnly and "Imported bar template" or "Imported full bar")..(includeKeybinds and " with keybinds" or "").." '"..tostring(sourceBarName).."' from profile '"..tostring(profileName).."' as '"..tostring(destBarName).."'"..(centerCopy and " (centered)" or "")..(replaced and " (replaced)." or " (created)."));
    return true, index;
end

function Util.ExportBarToProfile(profileName, sourceBarName, destBarName, templateOnly, includeKeybinds)
    if not profileName or profileName == "" or profileName == true then
        BF_Print("Usage: /bufo -exportbartoprofile <profile> -sourcebar <bar> [-destbar <bar>] [-mode full|template]");
        return false;
    end
    local profile = ButtonForgeGlobalProfiles[string.upper(tostring(profileName))];
    if not profile then
        BF_Print("Profile not found: "..tostring(profileName)..". Create/save the profile first.", 1, 0.2, 0.2);
        return false;
    end
    profile.Bars = profile.Bars or {};
    local sourceBar = BF_FindBar(sourceBarName);
    if not sourceBar or not sourceBar.BarSave then
        BF_Print("Current bar not found: "..tostring(sourceBarName), 1, 0.2, 0.2);
        return false;
    end
    destBarName = (destBarName and destBarName ~= true and destBarName ~= "") and tostring(destBarName) or BF_BarName(sourceBar);
    local existingSave = BF_FindBarSaveInList(profile.Bars, destBarName);
    local copy = BF_MakeBarCopy(sourceBar.BarSave, destBarName, templateOnly, existingSave, includeKeybinds);
    local index, replaced = BF_SetBarSaveInList(profile.Bars, copy, destBarName);
    profile.Date = date("%c");
    profile.Char = UnitName("player");
    profile.Realm = GetRealmName();
    BF_Print((templateOnly and "Exported bar template" or "Exported full bar")..(includeKeybinds and " with keybinds" or "").." '"..tostring(sourceBarName).."' to profile '"..tostring(profileName).."' as '"..tostring(destBarName).."'"..(replaced and " (replaced)." or " (created)."));
    return true, index;
end



-- Alpha36 utility helpers: duplicate bars/groups, presets, keybind scan, and Blizzard/Bartender action-bar import.
local function BF_IsTemplateFlag(value)
    local mode = string.lower(tostring(value or "full"));
    return mode == "template" or mode == "templateonly" or mode == "layout" or mode == "layoutonly" or mode == "empty" or
           mode == "templatekeys" or mode == "templatekeybinds" or mode == "templatewithkeys" or mode == "templatewithkeybinds" or
           mode == "template+keys" or mode == "template+keybinds" or mode == "layoutkeys" or mode == "layoutkeybinds";
end

local function BF_CopyModeIncludesKeybinds(mode, explicit)
    if explicit ~= nil and explicit ~= true then
        local v = BF_Toboolean(explicit, nil);
        if v ~= nil then return v; end
    end
    mode = string.lower(tostring(mode or ""));
    return mode == "fullkeys" or mode == "fullkeybinds" or mode == "fullwithkeys" or mode == "fullwithkeybinds" or
           mode == "full+keys" or mode == "full+keybinds" or mode == "keys" or mode == "keybinds" or
           mode == "templatekeys" or mode == "templatekeybinds" or mode == "templatewithkeys" or mode == "templatewithkeybinds" or
           mode == "template+keys" or mode == "template+keybinds" or mode == "layoutkeys" or mode == "layoutkeybinds";
end

local function BF_SanitiseBarSave(save)
    if type(save) ~= "table" then return save; end
    save["Order"] = save["Order"] or 0;
    save["Rows"] = tonumber(save["Rows"] or 1) or 1;
    save["Cols"] = tonumber(save["Cols"] or 1) or 1;
    if save["Rows"] < 1 then save["Rows"] = 1; end
    if save["Cols"] < 1 then save["Cols"] = 1; end
    if save["Scale"] == nil then save["Scale"] = 1; end
    if save["GridAlwaysOn"] == nil then save["GridAlwaysOn"] = true; end
    if save["ButtonsLocked"] == nil then save["ButtonsLocked"] = false; end
    if save["TooltipsOn"] == nil then save["TooltipsOn"] = true; end
    if save["HVehicle"] == nil then save["HVehicle"] = true; end
    if save["HSpec1"] == nil then save["HSpec1"] = false; end
    if save["HSpec2"] == nil then save["HSpec2"] = false; end
    if save["HBonusBar"] == nil then save["HBonusBar"] = true; end
    save["Buttons"] = type(save["Buttons"]) == "table" and save["Buttons"] or {};
    return save;
end

-- v1.56.000: optional duplicate placement helper for Tools > Duplicate.
-- ButtonForge stores TOPLEFT relative to UIParent's BOTTOMLEFT, so Top is the
-- screen-space Y value of the copied bar's top edge.
BF_CenterBarSaveOnScreen = function(save)
    if type(save) ~= "table" then return save; end
    local rows = tonumber(save["Rows"] or 1) or 1;
    local cols = tonumber(save["Cols"] or 1) or 1;
    local scale = tonumber(save["Scale"] or 1) or 1;
    local gap = tonumber(save["ButtonGap"] or (Const and Const.BG) or 0) or 0;
    if rows < 1 then rows = 1; end
    if cols < 1 then cols = 1; end
    if scale <= 0 then scale = 1; end
    local bs = ((Const and Const.BS) or 36) + gap;
    local inset = (Const and Const.I2) or 42;
    local width = (cols * bs - gap) * scale + inset;
    local height = (rows * bs - gap) * scale + inset;
    local screenW = (UIParent and UIParent.GetWidth and UIParent:GetWidth()) or 1024;
    local screenH = (UIParent and UIParent.GetHeight and UIParent:GetHeight()) or 768;
    save["Left"] = math.max(0, (screenW - width) / 2);
    save["Top"] = math.max(height, (screenH + height) / 2);
    return save;
end

function Util.DuplicateBar(sourceBarName, destBarName, templateOnly, centerCopy)
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot duplicate bars during combat.", 1, 0.2, 0.2);
        return false;
    end
    local sourceBar = BF_FindBar(sourceBarName);
    if not sourceBar or not sourceBar.BarSave then
        BF_Print("Source bar not found: "..tostring(sourceBarName), 1, 0.2, 0.2);
        return false;
    end
    destBarName = (destBarName and destBarName ~= true and destBarName ~= "") and tostring(destBarName) or (BF_BarName(sourceBar).." Copy");
    local finalBars = BF_DeepCopy(ButtonForgeSave.Bars or {});
    local existingSave = BF_FindBarSaveInList(finalBars, destBarName);
    local copy = BF_MakeBarCopy(sourceBar.BarSave, destBarName, templateOnly, existingSave);
    copy["StanceGroup"] = nil;
    copy["StancePage"] = nil;
    copy["StancePageIndex"] = nil;
    copy["StanceMode"] = nil;
    copy["StanceLiveVDriver"] = nil;
    if centerCopy then BF_CenterBarSaveOnScreen(copy); end
    BF_SanitiseBarSave(copy);
    ButtonForgeSave.UndoProfileBars = BF_DeepCopy(ButtonForgeSave.Bars or {});
    local index, replaced = BF_SetBarSaveInList(finalBars, copy, destBarName);
    if not BF_RebuildBarsFromSave(finalBars) then return false; end
    BF_Print((templateOnly and "Duplicated bar template" or "Duplicated full bar").." '"..tostring(sourceBarName).."' as '"..tostring(destBarName).."'"..(replaced and " (replaced)." or " (created)."));
    return true, index;
end

local function BF_FindStanceBarsInSaveList(bars, group)
    local out = {};
    if not group or group == true or group == "" or type(bars) ~= "table" then return out; end
    local g = string.upper(tostring(group));
    for i = 1, #bars do
        local save = bars[i];
        if save and save["StanceGroup"] and string.upper(tostring(save["StanceGroup"])) == g then
            table.insert(out, {save = save, index = i});
        end
    end
    table.sort(out, function(a,b)
        local ai = tonumber(a.save["StancePageIndex"] or 9999) or 9999;
        local bi = tonumber(b.save["StancePageIndex"] or 9999) or 9999;
        if ai == bi then return tostring(a.save["Label"] or "") < tostring(b.save["Label"] or ""); end
        return ai < bi;
    end);
    return out;
end

function Util.DuplicateStanceGroup(sourceGroup, destGroup, templateOnly, centerCopy)
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot duplicate stance groups during combat.", 1, 0.2, 0.2);
        return false;
    end
    if not sourceGroup or sourceGroup == true or sourceGroup == "" then
        BF_Print("Usage: /bufo -duplicatestancegroup <group> -destgroup <newGroup> [-mode full|template]", 1, 0.82, 0);
        return false;
    end
    destGroup = (destGroup and destGroup ~= true and destGroup ~= "") and tostring(destGroup) or (tostring(sourceGroup).." Copy");
    local finalBars = BF_DeepCopy(ButtonForgeSave.Bars or {});
    local srcRecords = BF_FindStanceBarsInSaveList(finalBars, sourceGroup);
    if #srcRecords == 0 then
        BF_Print("Source stance group not found: "..tostring(sourceGroup), 1, 0.2, 0.2);
        return false;
    end

    -- Replace an existing destination group as one unit, so the group never ends half-old/half-new.
    local destUpper = string.upper(tostring(destGroup));
    for i = #finalBars, 1, -1 do
        local save = finalBars[i];
        if save and save["StanceGroup"] and string.upper(tostring(save["StanceGroup"])) == destUpper then
            table.remove(finalBars, i);
        end
    end

    for i = 1, #srcRecords do
        local src = srcRecords[i].save;
        local page = src["StancePage"] or (i == 1 and "Caster" or tostring(i));
        local destName = (i == 1) and destGroup or (destGroup.."-"..page);
        local copy = BF_MakeBarCopy(src, destName, templateOnly, nil);
        copy["StanceGroup"] = destGroup;
        copy["StancePage"] = page;
        copy["StancePageIndex"] = tonumber(src["StancePageIndex"] or i) or i;
        copy["StanceMode"] = src["StanceMode"];
        copy["StanceLiveVDriver"] = src["StanceLiveVDriver"];
        copy["VDriver"] = src["StanceLiveVDriver"] or src["VDriver"];
        if centerCopy then
            BF_CenterBarSaveOnScreen(copy);
        else
            copy["Left"] = tonumber(src["Left"] or 0) + 30;
            copy["Top"] = tonumber(src["Top"] or 0) - 30;
        end
        BF_SanitiseBarSave(copy);
        table.insert(finalBars, copy);
    end
    for i = 1, #finalBars do if finalBars[i] then finalBars[i]["Order"] = i - 1; end end
    ButtonForgeSave.UndoProfileBars = BF_DeepCopy(ButtonForgeSave.Bars or {});
    if not BF_RebuildBarsFromSave(finalBars) then return false; end
    BF_Print((templateOnly and "Duplicated stance-group template" or "Duplicated full stance group").." '"..tostring(sourceGroup).."' as '"..tostring(destGroup).."' ("..tostring(#srcRecords).." pages)." );
    return true;
end

local function BF_NewPresetSave(label, rows, cols, scale, gap)
    local save = Util.NewBarSave and Util.NewBarSave() or {};
    save["Label"] = label;
    save["Rows"] = rows or 1;
    save["Cols"] = cols or 12;
    save["Scale"] = scale or 1;
    save["ButtonGap"] = gap or Const.BG or 0;
    save["GridAlwaysOn"] = true;
    save["ButtonsLocked"] = false;
    save["TooltipsOn"] = true;
    save["Buttons"] = BF_EnsureButtonArray({}, (save["Rows"] or 1) * (save["Cols"] or 12));
    return BF_SanitiseBarSave(save);
end

function Util.CreateBarPreset(presetName, destName)
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot create bar presets during combat.", 1, 0.2, 0.2);
        return false;
    end
    presetName = string.lower(tostring(presetName or "12 horizontal"));
    destName = (destName and destName ~= true and destName ~= "") and tostring(destName) or "Preset";
    local rows, cols, scale, gap = 1, 12, 1, Const.BG or 0;
    local stanceMode;
    if presetName == "12 vertical" or presetName == "vertical" then rows, cols = 12, 1;
    elseif presetName == "6 horizontal" or presetName == "1x6" then rows, cols, scale, gap = 1, 6, 1, 4;
    elseif presetName == "8 horizontal" or presetName == "1x8" then rows, cols, scale, gap = 1, 8, 1, 4;
    elseif presetName == "10 horizontal" or presetName == "1x10" then rows, cols, scale, gap = 1, 10, 1, 4;
    elseif presetName == "2x4 utility" or presetName == "2x4" then rows, cols, scale, gap = 2, 4, 0.9, 4;
    elseif presetName == "2x5 utility" or presetName == "2x5" then rows, cols, scale, gap = 2, 5, 0.9, 4;
    elseif presetName == "2x6" or presetName == "compact" then rows, cols, scale, gap = 2, 6, 0.9, 4;
    elseif presetName == "2x8 wide" or presetName == "2x8" then rows, cols, scale, gap = 2, 8, 0.85, 4;
    elseif presetName == "3x4" or presetName == "square" then rows, cols, scale, gap = 3, 4, 0.9, 4;
    elseif presetName == "3x6 grid" or presetName == "3x6" then rows, cols, scale, gap = 3, 6, 0.8, 4;
    elseif presetName == "4x4 square" or presetName == "4x4" then rows, cols, scale, gap = 4, 4, 0.8, 4;
    elseif presetName == "4x6 item grid" or presetName == "4x6" then rows, cols, scale, gap = 4, 6, 0.75, 4;
    elseif presetName == "5x5 big grid" or presetName == "5x5" then rows, cols, scale, gap = 5, 5, 0.7, 4;
    elseif presetName == "6x2 wide block" or presetName == "6x2" then rows, cols, scale, gap = 6, 2, 0.85, 4;
    elseif presetName == "mount grid" or presetName == "mount" then rows, cols, scale, gap = 3, 4, 0.9, 4;
    elseif presetName == "profession bar" or presetName == "professions" or presetName == "profession" then rows, cols, scale, gap = 1, 8, 0.85, 4;
    elseif presetName == "consumables" or presetName == "consumable bar" then rows, cols, scale, gap = 2, 6, 0.9, 4;
    elseif presetName == "buff bar" or presetName == "buffs" then rows, cols, scale, gap = 1, 10, 0.8, 4;
    elseif presetName == "druid stance group" or presetName == "druid" then rows, cols, scale, gap, stanceMode = 2, 12, 1, 4, "druid";
    else rows, cols = 1, 12; end

    local left = (UIParent:GetWidth() or 1024) * 0.42;
    local top = (UIParent:GetHeight() or 768) * 0.58;
    local save = BF_NewPresetSave(destName, rows, cols, scale, gap);
    save["Left"] = left;
    save["Top"] = top;
    if Util.EnsureSavedDataShape then Util.EnsureSavedDataShape(false); else ButtonForgeSave = ButtonForgeSave or {}; ButtonForgeSave.Bars = ButtonForgeSave.Bars or {}; end
    table.insert(ButtonForgeSave.Bars, save);
    local bar = Util.NewBar(left, top, save);
    if not bar then return false; end
    if stanceMode then BF_CreateStancePages(bar, stanceMode); end
    BF_Print("Created preset '"..tostring(presetName).."' as '"..tostring(destName).."'.");
    return true;
end

local function BF_SafeCall(fn, ...)
    if type(fn) ~= "function" then return false; end
    return pcall(fn, ...);
end

local function BF_NormaliseSpellBook(book)
    if book == BOOKTYPE_SPELL or book == "spell" or book == "SPELL" then return BOOKTYPE_SPELL or "spell"; end
    if book == BOOKTYPE_PET or book == "pet" or book == "PET" then return BOOKTYPE_PET or "pet"; end
    return nil;
end

local function BF_SafeFullSpellName(name, rank)
    if not name then return nil; end
    rank = rank or "";
    if Util.GetFullSpellName then
        local ok, out = pcall(Util.GetFullSpellName, name, rank);
        if ok and out then return out; end
    end
    return tostring(name).."("..tostring(rank)..")";
end

local function BF_SpellIdFromLink(link)
    if not link then return nil; end
    return select(3, string.find(tostring(link), "spell:(%d+)"));
end

local function BF_SafeGetSpellLink(a, b)
    if not GetSpellLink then return nil; end
    local ok, link = pcall(GetSpellLink, a, b);
    if ok then return link; end
    ok, link = pcall(GetSpellLink, a);
    if ok then return link; end
    return nil;
end

local function BF_SafeGetSpellInfo(a, b)
    if not GetSpellInfo then return nil; end
    local ok, name, rank, icon = pcall(GetSpellInfo, a, b);
    if ok and name then return name, rank, icon; end
    ok, name, rank, icon = pcall(GetSpellInfo, a);
    if ok and name then return name, rank, icon; end
    return nil;
end

local function BF_SafeGetSpellIdByNameRank(nameRank)
    if not (Util.GetSpellId and nameRank) then return nil; end
    local ok, id = pcall(Util.GetSpellId, nameRank);
    if ok then return id; end
    return nil;
end

local function BF_FindSpellBookEntry(name, rank, preferredBook)
    if not name then return nil; end
    local books = {};
    local seen = {};
    local function add(book)
        book = BF_NormaliseSpellBook(book);
        if book and not seen[book] then table.insert(books, book); seen[book] = true; end
    end
    add(preferredBook);
    add(BOOKTYPE_SPELL or "spell");
    add(BOOKTYPE_PET or "pet");

    local desiredRank = rank or "";
    local fallbackIndex, fallbackBook, fallbackRank;
    for b = 1, #books do
        local book = books[b];
        local i = 1;
        while true do
            local n, r = BF_SafeGetSpellInfo(i, book);
            if not n then break; end
            r = r or "";
            if n == name then
                if r == desiredRank then return i, book, r; end
                if not fallbackIndex then fallbackIndex, fallbackBook, fallbackRank = i, book, r; end
            end
            i = i + 1;
        end
    end
    return fallbackIndex, fallbackBook, fallbackRank;
end

local function BF_MakeSpellButtonSave(id, subType, slot)
    local bs = {};
    local book = BF_NormaliseSpellBook(subType);
    local name, rank, icon, link;

    -- WotLK action slots often return a spellbook index plus subtype ("spell"/"pet").
    -- Treat that as the primary source. Falling back to id-as-spellID is what caused
    -- many imported spells to become question marks.
    if book and id then
        name, rank, icon = BF_SafeGetSpellInfo(id, book);
        link = BF_SafeGetSpellLink(id, book);
    end
    if not name and id then
        name, rank, icon = BF_SafeGetSpellInfo(id);
        link = BF_SafeGetSpellLink(id);
    end

    if name then
        local spellBookIndex, spellBook, bookRank = BF_FindSpellBookEntry(name, rank, book);
        if spellBookIndex then
            -- Prefer the player's spellbook rank/index so the resulting BF button can be dragged,
            -- refreshed, and re-resolved using the same path as normal spell drops.
            name, rank = BF_SafeGetSpellInfo(spellBookIndex, spellBook);
            link = BF_SafeGetSpellLink(spellBookIndex, spellBook) or link;
            book = spellBook;
        end
        local nameRank = BF_SafeFullSpellName(name, rank);
        bs["Mode"] = "spell";
        bs["SpellId"] = BF_SpellIdFromLink(link) or BF_SafeGetSpellIdByNameRank(nameRank) or id;
        bs["SpellName"] = name;
        bs["SpellNameRank"] = nameRank;
        bs["SpellBook"] = book or BF_NormaliseSpellBook(subType) or (BOOKTYPE_SPELL or "spell");
        return bs;
    end

    -- Last-resort marker: keep the slot visible as missing rather than silently dropping it.
    -- This makes import failures obvious without creating an unclickable fake spell.
    local texture = GetActionTexture and GetActionTexture(slot) or nil;
    if texture then
        bs["Mode"] = nil;
        bs["ImportMissingActionTexture"] = texture;
    end
    return bs;
end

local function BF_ActionSlotToButtonSave(slot)
    local actionType, id, subType = GetActionInfo(slot);
    local bs = {};
    if not actionType or actionType == "" then return bs; end
    if actionType == "spell" and id then
        return BF_MakeSpellButtonSave(id, subType, slot);
    elseif actionType == "item" and id then
        local name, link = GetItemInfo(id);
        bs["Mode"] = "item";
        bs["ItemId"] = id;
        bs["ItemName"] = name;
        bs["ItemLink"] = link;
    elseif actionType == "macro" and id then
        local name, texture, body = GetMacroInfo(id);
        bs["Mode"] = "macro";
        bs["MacroIndex"] = id;
        bs["MacroName"] = name;
        bs["MacroBody"] = body;
    elseif actionType == "companion" and id then
        local ok, cid, cname, spellId, texture, active = pcall(GetCompanionInfo, subType, id);
        local spellName = (ok and spellId and GetSpellInfo(spellId)) or nil;
        bs["Mode"] = "companion";
        bs["CompanionIndex"] = id;
        bs["CompanionType"] = subType;
        bs["CompanionId"] = ok and cid or nil;
        bs["CompanionName"] = ok and cname or nil;
        bs["CompanionSpellName"] = spellName;
        bs["CompanionTexture"] = ok and texture or nil;
    elseif actionType == "equipmentset" then
        local name = id;
        if type(id) == "number" and GetEquipmentSetInfo then
            name = GetEquipmentSetInfo(id);
        end
        bs["Mode"] = "equipmentset";
        bs["EquipmentSetName"] = name;
    end
    return bs;
end

local function BF_GetRawActionSlot(barNo, buttonNo)
    return (barNo - 1) * 12 + buttonNo;
end

local function BF_GetBartenderStandardActionSlot(barNo, buttonNo)
    -- Bartender4's visible bar numbering follows the Blizzard visible-bar order,
    -- not the simple 1-12, 13-24, 25-36 raw slot order.
    -- Bar 2 is BottomLeft (slots 61-72), Bar 3 BottomRight (49-60),
    -- Bar 4 Right (37-48), Bar 5 Left (25-36), Bar 6 page 2 (13-24).
    local pageByBar = { [1] = 1, [2] = 6, [3] = 5, [4] = 4, [5] = 3, [6] = 2, [7] = 7, [8] = 8, [9] = 9, [10] = 10 };
    local page = pageByBar[tonumber(barNo or 1) or 1] or (tonumber(barNo or 1) or 1);
    return ((page - 1) * 12) + (tonumber(buttonNo or 1) or 1);
end

local function BF_IsBartenderFrame(frame)
    if not (frame and frame.GetName) then return false; end
    local name = frame:GetName();
    return name and (string.find(name, "^BT4Button%d+$") or string.find(name, "^Bartender4Button"));
end

local function BF_AddUniqueNumber(list, seen, value)
    value = tonumber(value);
    if value and value > 0 and not seen[value] then
        table.insert(list, value);
        seen[value] = true;
    end
end

local function BF_GetFrameAction(frame)
    if not frame then return nil; end
    local action;
    if frame.GetAttribute then
        local ok, val = pcall(frame.GetAttribute, frame, "action");
        if ok and val then action = val; end
        if not action then
            -- Some secure action buttons expose the active action through a state/page attribute.
            local attrs = { "actionID", "actionid", "id" };
            for i = 1, #attrs do
                ok, val = pcall(frame.GetAttribute, frame, attrs[i]);
                if ok and val then action = val; break; end
            end
        end
    end
    action = action or frame.action;
    if type(action) == "function" then
        local ok, val = pcall(action, frame);
        if ok then action = val; end
    end
    if not action and ActionButton_GetPagedID then
        local ok, val = pcall(ActionButton_GetPagedID, frame);
        if ok and val then action = val; end
    end
    -- For Blizzard buttons, GetID is usually the current action slot. For Bartender4
    -- BT4Button13+ this may be only the binding-button ID, so do not trust it there.
    if not action and not BF_IsBartenderFrame(frame) and frame.GetID then
        local ok, val = pcall(frame.GetID, frame);
        if ok and val then action = val; end
    end
    action = tonumber(action);
    if action and action > 0 then return action; end
    return nil;
end

local function BF_GetVisibleBartenderButtonFrame(barNo, buttonNo)
    local globalIndex = (barNo - 1) * 12 + buttonNo;
    local names = {
        "BT4Button"..tostring(globalIndex),
        "BT4Button"..tostring(barNo).."_"..tostring(buttonNo),
        "BT4Bar"..tostring(barNo).."Button"..tostring(buttonNo),
        "Bartender4Button"..tostring(globalIndex),
        "Bartender4Button"..tostring(barNo).."_"..tostring(buttonNo),
    };
    for i = 1, #names do
        local f = _G[names[i]];
        if f then return f; end
    end

    -- Best-effort Bartender4 object walk. Different WotLK builds expose their bars differently.
    local bt = _G["Bartender4"];
    if bt then
        local candidates = { bt.bars, bt.Bars, bt.barRegistry, bt.BarRegistry };
        if bt.GetModule then
            local ok, mod = pcall(bt.GetModule, bt, "ActionBars");
            if ok and mod then
                table.insert(candidates, mod.bars);
                table.insert(candidates, mod.Bars);
                table.insert(candidates, mod.barRegistry);
                table.insert(candidates, mod.BarRegistry);
            end
        end
        for c = 1, #candidates do
            local bars = candidates[c];
            local bar = bars and (bars[barNo] or bars[tostring(barNo)] or bars["bar"..tostring(barNo)] or bars["Bar"..tostring(barNo)]);
            local buttons = bar and (bar.buttons or bar.Buttons);
            local f = buttons and buttons[buttonNo];
            if f then return f; end
        end
    end
    return nil;
end

local function BF_GetVisibleBlizzardButtonFrame(barNo, buttonNo)
    local prefixByBar = {
        [1] = "ActionButton",
        [2] = "MultiBarBottomLeftButton",
        [3] = "MultiBarBottomRightButton",
        [4] = "MultiBarRightButton",
        [5] = "MultiBarLeftButton",
    };
    local prefix = prefixByBar[barNo];
    if not prefix then return nil; end
    return _G[prefix..tostring(buttonNo)];
end

local function BF_GetVisibleActionFrame(barNo, buttonNo, preferBartender)
    local frame;
    if preferBartender then
        frame = BF_GetVisibleBartenderButtonFrame(barNo, buttonNo);
        if not frame then frame = BF_GetVisibleBlizzardButtonFrame(barNo, buttonNo); end
    else
        frame = BF_GetVisibleBlizzardButtonFrame(barNo, buttonNo);
        if not frame then frame = BF_GetVisibleBartenderButtonFrame(barNo, buttonNo); end
    end
    return frame;
end

local function BF_GetVisibleActionSlot(barNo, buttonNo, preferBartender)
    local candidates = {};
    local seen = {};
    local frame = BF_GetVisibleActionFrame(barNo, buttonNo, preferBartender);
    BF_AddUniqueNumber(candidates, seen, BF_GetFrameAction(frame));
    if preferBartender or BF_IsBartenderFrame(frame) then
        BF_AddUniqueNumber(candidates, seen, BF_GetBartenderStandardActionSlot(barNo, buttonNo));
    end
    BF_AddUniqueNumber(candidates, seen, BF_GetRawActionSlot(barNo, buttonNo));
    return candidates[1];
end

local function BF_GetVisibleActionSlotCandidates(barNo, buttonNo, preferBartender)
    local candidates = {};
    local seen = {};
    local frame = BF_GetVisibleActionFrame(barNo, buttonNo, preferBartender);

    -- First try the actual visible secure frame action.
    BF_AddUniqueNumber(candidates, seen, BF_GetFrameAction(frame));

    -- If that frame is Bartender4, or the user selected visible/Bartender mode,
    -- add Bartender's standard visible-bar slot mapping. This fixes BT4 bars 2-6,
    -- where the button frame ID can be BT4Button13-24 but the real visible bar
    -- uses BottomLeft/BottomRight/Right/Left/page2 action slots instead of raw 13-24.
    if preferBartender or BF_IsBartenderFrame(frame) then
        BF_AddUniqueNumber(candidates, seen, BF_GetBartenderStandardActionSlot(barNo, buttonNo));
    end

    -- Last fallback: the strict raw 1-120 block.
    BF_AddUniqueNumber(candidates, seen, BF_GetRawActionSlot(barNo, buttonNo));
    return candidates, frame;
end

local function BF_GeometryClusterCount(values, tolerance)
    table.sort(values);
    local clusters = 0;
    local last;
    for i = 1, #values do
        local v = tonumber(values[i]);
        if v then
            if not last or math.abs(v - last) > tolerance then
                clusters = clusters + 1;
                last = v;
            else
                last = (last + v) / 2;
            end
        end
    end
    return clusters;
end

local function BF_GeometryAverageStep(values, tolerance)
    table.sort(values);
    local unique = {};
    local last;
    for i = 1, #values do
        local v = tonumber(values[i]);
        if v then
            if not last or math.abs(v - last) > tolerance then
                table.insert(unique, v);
                last = v;
            else
                last = (last + v) / 2;
                unique[#unique] = last;
            end
        end
    end
    if #unique < 2 then return nil; end
    local total = 0;
    for i = 2, #unique do total = total + math.abs(unique[i] - unique[i - 1]); end
    return total / (#unique - 1);
end

local function BF_DetectVisibleActionBarGeometry(barNo, preferBartender)
    local frames = {};
    local minL, maxR, maxT, minB;
    local totalW, totalH = 0, 0;
    local xs, ys = {}, {};
    for i = 1, 12 do
        local frame = BF_GetVisibleActionFrame(barNo, i, preferBartender);
        if frame and frame.GetLeft and frame.GetRight and frame.GetTop and frame.GetBottom then
            local l, r, t, b = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom();
            if l and r and t and b and r > l and t > b then
                table.insert(frames, frame);
                minL = minL and math.min(minL, l) or l;
                maxR = maxR and math.max(maxR, r) or r;
                maxT = maxT and math.max(maxT, t) or t;
                minB = minB and math.min(minB, b) or b;
                local w, h = r - l, t - b;
                totalW = totalW + w;
                totalH = totalH + h;
                table.insert(xs, (l + r) / 2);
                table.insert(ys, (t + b) / 2);
            end
        end
    end
    if #frames == 0 then return nil; end
    local avgW = totalW / #frames;
    local avgH = totalH / #frames;
    local tol = math.max(4, math.max(avgW, avgH) * 0.30);
    local cols = BF_GeometryClusterCount(xs, tol);
    local rows = BF_GeometryClusterCount(ys, tol);
    if cols < 1 then cols = 12; end
    if rows < 1 then rows = 1; end
    if cols * rows < #frames then rows = math.max(1, math.ceil(#frames / math.max(cols, 1))); end
    local baseSize = (Const and Const.BS) or 36;
    local scale = avgW / baseSize;
    if scale <= 0 then scale = 1; end
    if scale < 0.25 then scale = 0.25; end
    if scale > 3.0 then scale = 3.0; end
    local xStep = BF_GeometryAverageStep(xs, tol);
    local yStep = BF_GeometryAverageStep(ys, tol);
    local gapScreen;
    if xStep and cols > 1 then gapScreen = xStep - avgW; end
    if (not gapScreen or gapScreen < -2) and yStep and rows > 1 then gapScreen = yStep - avgH; end
    local gap = (Const and Const.BG) or 0;
    if gapScreen and gapScreen >= -2 then gap = gapScreen / scale; end
    gap = math.floor((tonumber(gap) or 0) + 0.5);
    if gap < 0 then gap = 0; end
    if gap > 64 then gap = 64; end
    return { Left = math.max(0, minL - ((Const and Const.I) or 6)), Top = maxT + ((Const and Const.I) or 6), Scale = scale, Rows = rows, Cols = cols, ButtonGap = gap, SourceFrameCount = #frames };
end

local function BF_ApplyImportedActionBarGeometry(save, geo)
    if type(save) ~= "table" or type(geo) ~= "table" then return false; end
    save["Left"] = geo.Left or save["Left"];
    save["Top"] = geo.Top or save["Top"];
    save["Scale"] = geo.Scale or save["Scale"];
    save["Rows"] = geo.Rows or save["Rows"];
    save["Cols"] = geo.Cols or save["Cols"];
    save["ButtonGap"] = geo.ButtonGap ~= nil and geo.ButtonGap or save["ButtonGap"];
    local count = math.max(12, (tonumber(save["Rows"] or 1) or 1) * (tonumber(save["Cols"] or 1) or 1), #(save["Buttons"] or {}));
    save["Buttons"] = BF_EnsureButtonArray(save["Buttons"], count);
    save["ImportCopiedSourceGeometry"] = true;
    save["ImportSourceFrameCount"] = geo.SourceFrameCount;
    return true;
end

local function BF_ActionSlotCandidatesToButtonSave(candidates)
    if candidates then
        for i = 1, #candidates do
            local slot = candidates[i];
            local bs = BF_ActionSlotToButtonSave(slot);
            if bs and (bs["Mode"] or bs["ImportMissingActionTexture"]) then
                return bs, slot;
            end
        end
    end
    return {}, nil;
end

local function BF_FirstBindingKey(...)
    if not GetBindingKey then return nil; end
    for i = 1, select('#', ...) do
        local command = select(i, ...);
        if command and command ~= "" then
            local ok, key1, key2 = pcall(GetBindingKey, command);
            if ok then
                if key1 and key1 ~= "" then return key1; end
                if key2 and key2 ~= "" then return key2; end
            end
        end
    end
    return nil;
end

local function BF_RawActionBindingCommand(barNo, buttonNo, slot)
    -- These are Blizzard's normal binding command names in WotLK.
    -- Bars 7-10 are bonus/stance pages; they normally reuse ACTIONBUTTON keys
    -- through paging, so there is no unique per-page Blizzard binding to copy.
    if slot >= 1 and slot <= 12 then return "ACTIONBUTTON"..tostring(buttonNo); end
    if slot >= 25 and slot <= 36 then return "MULTIACTIONBAR3BUTTON"..tostring(buttonNo); end
    if slot >= 37 and slot <= 48 then return "MULTIACTIONBAR4BUTTON"..tostring(buttonNo); end
    if slot >= 49 and slot <= 60 then return "MULTIACTIONBAR2BUTTON"..tostring(buttonNo); end
    if slot >= 61 and slot <= 72 then return "MULTIACTIONBAR1BUTTON"..tostring(buttonNo); end

    -- Bartender-style bar numbering fallback for clients/addons that expose
    -- bar 2 as slots 13-24. This does not hurt default Blizzard bars.
    if barNo == 2 then return "ACTIONBUTTON"..tostring(buttonNo); end
    return nil;
end

local function BF_GetBlizzardFrameBinding(frame, buttonNo)
    if not frame or not frame.GetName then return nil; end
    local name = frame:GetName();
    if not name then return nil; end
    if string.find(name, "^ActionButton%d+$") then return BF_FirstBindingKey("ACTIONBUTTON"..tostring(buttonNo)); end
    if string.find(name, "^MultiBarBottomLeftButton%d+$") then return BF_FirstBindingKey("MULTIACTIONBAR1BUTTON"..tostring(buttonNo)); end
    if string.find(name, "^MultiBarBottomRightButton%d+$") then return BF_FirstBindingKey("MULTIACTIONBAR2BUTTON"..tostring(buttonNo)); end
    if string.find(name, "^MultiBarRightButton%d+$") then return BF_FirstBindingKey("MULTIACTIONBAR3BUTTON"..tostring(buttonNo)); end
    if string.find(name, "^MultiBarLeftButton%d+$") then return BF_FirstBindingKey("MULTIACTIONBAR4BUTTON"..tostring(buttonNo)); end
    return nil;
end

local function BF_GetActionImportKey(slot, barNo, buttonNo, visibleMode, preferBartender)
    if visibleMode then
        local frame = BF_GetVisibleActionFrame(barNo, buttonNo, preferBartender);
        if frame and frame.GetName then
            local name = frame:GetName();
            if name then
                -- Bartender4 commonly binds buttons through CLICK bindings.
                local key = BF_FirstBindingKey("CLICK "..name..":LeftButton", "CLICK "..name..":AnyUp", name);
                if key then return key; end
            end
            local key = BF_GetBlizzardFrameBinding(frame, buttonNo);
            if key then return key; end
        end
    end

    local command = BF_RawActionBindingCommand(barNo, buttonNo, slot);
    return BF_FirstBindingKey(command);
end

function Util.ImportActionBarToButtonForge(actionBarNumber, destName, templateOnly, sourceMode, importKeybinds, copySourceGeometry, centerNewCopy)
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot import action bars during combat.", 1, 0.2, 0.2);
        return false;
    end
    local barNo = tonumber(actionBarNumber or 1) or 1;
    if barNo < 1 or barNo > 10 then
        BF_Print("Action bar must be 1-10.", 1, 0.2, 0.2);
        return false;
    end
    sourceMode = string.lower(tostring(sourceMode or "raw"));
    local visibleMode = (sourceMode == "visible" or sourceMode == "bartender" or sourceMode == "bt4" or sourceMode == "current");
    local preferBartender = (sourceMode == "bartender" or sourceMode == "bt4" or sourceMode == "visible");
    local copiedGeometry = false;
    local geometry = copySourceGeometry and BF_DetectVisibleActionBarGeometry(barNo, preferBartender) or nil;

    destName = (destName and destName ~= true and destName ~= "") and tostring(destName) or (visibleMode and ("VisibleBar"..tostring(barNo)) or ("ActionBar"..tostring(barNo)));

    -- v1.55.000: importing into an existing destination bar should update the
    -- button contents/keybinds without resetting the user's layout work.
    -- Preserve geometry and bar-level settings such as Left/Top, Scale, Rows,
    -- Cols, ButtonGap, visibility flags, alpha, lock state, etc.  New bars still
    -- get the old simple 1x12 preset placement unless Copy source geometry or
    -- Center new copy is explicitly requested.
    local finalBars = BF_DeepCopy(ButtonForgeSave.Bars or {});
    local existingSave = BF_FindBarSaveInList(finalBars, destName);
    local replacingExisting = existingSave and true or false;
    local save;
    local targetButtonCount = 12;
    if replacingExisting then
        save = BF_DeepCopy(existingSave);
        save["Label"] = destName;
        local rows = tonumber(save["Rows"] or 1) or 1;
        local cols = tonumber(save["Cols"] or 12) or 12;
        if rows < 1 then rows = 1; end
        if cols < 1 then cols = 1; end
        targetButtonCount = math.max(12, rows * cols, #(save["Buttons"] or {}));
        save["Buttons"] = BF_EnsureButtonArray(save["Buttons"], targetButtonCount);
    else
        save = BF_NewPresetSave(destName, 1, 12, 1, Const.BG or 0);
        save["Left"] = (UIParent:GetWidth() or 1024) * 0.42;
        save["Top"] = (UIParent:GetHeight() or 768) * 0.54;
        save["Buttons"] = BF_EnsureButtonArray(save["Buttons"], 12);
    end

    if geometry then
        copiedGeometry = BF_ApplyImportedActionBarGeometry(save, geometry) and true or false;
    elseif copySourceGeometry then
        BF_Print("Could not detect visible source bar geometry; imported actions without changing position/size.", 1, 0.82, 0.2);
    elseif centerNewCopy and not replacingExisting then
        BF_CenterBarSaveOnScreen(save);
        save["ImportCenteredNewCopy"] = true;
    end

    local imported, missing, importedKeys = 0, 0, 0;
    if not templateOnly then
        for i = 1, 12 do
            local slot;
            local keySlot;
            local importedButton;
            if visibleMode then
                local candidates = BF_GetVisibleActionSlotCandidates(barNo, i, preferBartender);
                importedButton, slot = BF_ActionSlotCandidatesToButtonSave(candidates);
                -- If the visible button is empty, still keep a slot candidate so keybind-only imports work.
                keySlot = slot or (candidates and candidates[1]) or BF_GetBartenderStandardActionSlot(barNo, i) or BF_GetRawActionSlot(barNo, i);
            else
                slot = BF_GetRawActionSlot(barNo, i);
                keySlot = slot;
                importedButton = BF_ActionSlotToButtonSave(slot);
            end
            if not importedButton then importedButton = {}; end
            if importKeybinds then
                local key = BF_GetActionImportKey(keySlot, barNo, i, visibleMode, preferBartender);
                if key and key ~= "" then
                    importedButton["KeyBinding"] = key;
                    importedKeys = importedKeys + 1;
                end
            end
            save["Buttons"][i] = importedButton;
            if importedButton and importedButton["Mode"] then imported = imported + 1; end
            if importedButton and importedButton["ImportMissingActionTexture"] then missing = missing + 1; end
        end
    else
        -- Template mode intentionally does not overwrite existing button contents.
        -- For a new destination it creates the empty 1x12 import template as before.
        save["Buttons"] = BF_EnsureButtonArray(save["Buttons"], targetButtonCount);
    end
    save["ImportSource"] = visibleMode and "visible" or "raw";
    save["ImportBar"] = barNo;
    save["ImportKeybinds"] = importKeybinds and true or false;
    save["ImportedKeybindCount"] = importedKeys;
    save["ImportPreservedExistingLayout"] = replacingExisting and (not copiedGeometry) and true or false;
    save["ImportCopiedSourceGeometry"] = copiedGeometry and true or false;

    ButtonForgeSave.UndoProfileBars = BF_DeepCopy(ButtonForgeSave.Bars or {});
    BF_SetBarSaveInList(finalBars, save, destName);
    if not BF_RebuildBarsFromSave(finalBars) then return false; end
    local modeLabel = visibleMode and "visible Bartender/Blizzard bar" or "raw Blizzard action slots";
    BF_Print((templateOnly and "Imported action-bar template" or "Imported "..modeLabel).." "..tostring(barNo).." as ButtonForge bar '"..tostring(destName).."'."..((not templateOnly) and (" Actions: "..tostring(imported).."/12") or "")..(copiedGeometry and " Copied source position/size." or (replacingExisting and " Kept existing bar layout/position." or (centerNewCopy and " Centered new copy." or ""))));
    if importKeybinds and not templateOnly then
        BF_Print("Imported keybinds where resolvable, including empty slots. Run /bufo -keybindreport if you want to check conflicts.", 0.7, 1, 0.2);
    end
    return true;
end


--[[--------------------------------------------------------------------
    v1.63.000: External addon compatibility helpers.
    These are intentionally import-only/safe.  ABS/KBP/DrDamage stay as
    separate addons; ButtonForge only reads their SavedVariables/API state.
----------------------------------------------------------------------]]
local BF_ABS_BAR_CHOICES = {
    "Action Bar 1 (1-12)",
    "Action Bar 2/Page 2 (13-24)",
    "Right Bar (25-36)",
    "Left Bar (37-48)",
    "Bottom Right (49-60)",
    "Bottom Left (61-72)",
    "All standard bars",
};

local BF_ABS_BAR_INFO = {
    ["Action Bar 1 (1-12)"] = { first = 1, label = "ABS1" },
    ["Action Bar 2/Page 2 (13-24)"] = { first = 13, label = "ABS2" },
    ["Right Bar (25-36)"] = { first = 25, label = "ABSRight" },
    ["Left Bar (37-48)"] = { first = 37, label = "ABSLeft" },
    ["Bottom Right (49-60)"] = { first = 49, label = "ABSBottomRight" },
    ["Bottom Left (61-72)"] = { first = 61, label = "ABSBottomLeft" },
};

local function BF_GetPlayerClassToken()
    local _, token = UnitClass("player");
    return token or "UNKNOWN";
end

local function BF_SortCaseInsensitive(a, b)
    return string.lower(tostring(a or "")) < string.lower(tostring(b or ""));
end

local function BF_ParseClassProfile(selection, defaultClass)
    selection = BF_Trim(selection or "");
    if selection == "" then return defaultClass or BF_GetPlayerClassToken(), nil; end
    local class, profile = string.match(selection, "^([^:]+):%s*(.+)$");
    if class and profile then return string.upper(BF_Trim(class)), BF_Trim(profile); end
    return defaultClass or BF_GetPlayerClassToken(), selection;
end

local function BF_ABS_DB()
    if type(ActionBarSaverDB) == "table" and type(ActionBarSaverDB.sets) == "table" then return ActionBarSaverDB; end
    return nil;
end

function Util.IsActionBarSaverAvailable()
    return BF_ABS_DB() and true or false;
end

function Util.GetActionBarSaverProfileNames()
    local list = {};
    local db = BF_ABS_DB();
    if not db then return list; end
    local currentClass = BF_GetPlayerClassToken();
    local classes = {};
    for class in pairs(db.sets) do table.insert(classes, class); end
    table.sort(classes, BF_SortCaseInsensitive);
    local function addClass(class)
        local sets = db.sets[class];
        if type(sets) ~= "table" then return; end
        local names = {};
        for name in pairs(sets) do table.insert(names, tostring(name)); end
        table.sort(names, BF_SortCaseInsensitive);
        for i = 1, #names do table.insert(list, tostring(class)..": "..names[i]); end
    end
    if db.sets[currentClass] then addClass(currentClass); end
    for i = 1, #classes do if classes[i] ~= currentClass then addClass(classes[i]); end end
    return list;
end

function Util.GetActionBarSaverBarChoices()
    local out = {};
    for i = 1, #BF_ABS_BAR_CHOICES do out[i] = BF_ABS_BAR_CHOICES[i]; end
    return out;
end

local function BF_KBP_DB()
    if type(saved_keybindings) == "table" then return saved_keybindings; end
    return nil;
end

function Util.IsKeyBindingsProfilerAvailable()
    return BF_KBP_DB() and true or false;
end

function Util.GetKeyBindingsProfilerProfileNames()
    local list = {};
    local db = BF_KBP_DB();
    if not db then return list; end
    for name in pairs(db) do table.insert(list, tostring(name)); end
    table.sort(list, BF_SortCaseInsensitive);
    return list;
end

local function BF_CommandToRawActionSlot(command)
    command = string.upper(tostring(command or ""));
    local n = tonumber(string.match(command, "^ACTIONBUTTON(%d+)$"));
    if n and n >= 1 and n <= 12 then return n; end
    n = tonumber(string.match(command, "^MULTIACTIONBAR1BUTTON(%d+)$"));
    if n and n >= 1 and n <= 12 then return 60 + n; end
    n = tonumber(string.match(command, "^MULTIACTIONBAR2BUTTON(%d+)$"));
    if n and n >= 1 and n <= 12 then return 48 + n; end
    n = tonumber(string.match(command, "^MULTIACTIONBAR3BUTTON(%d+)$"));
    if n and n >= 1 and n <= 12 then return 24 + n; end
    n = tonumber(string.match(command, "^MULTIACTIONBAR4BUTTON(%d+)$"));
    if n and n >= 1 and n <= 12 then return 36 + n; end
    n = tonumber(string.match(command, "^CLICK%s+BT4BUTTON(%d+):"));
    if n and n >= 1 and n <= 120 then return n; end
    return nil;
end

local function BF_RawActionSlotToCommand(slot)
    slot = tonumber(slot);
    if not slot then return nil; end
    local n = ((slot - 1) % 12) + 1;
    if slot >= 1 and slot <= 12 then return "ACTIONBUTTON"..tostring(n); end
    if slot >= 25 and slot <= 36 then return "MULTIACTIONBAR3BUTTON"..tostring(n); end
    if slot >= 37 and slot <= 48 then return "MULTIACTIONBAR4BUTTON"..tostring(n); end
    if slot >= 49 and slot <= 60 then return "MULTIACTIONBAR2BUTTON"..tostring(n); end
    if slot >= 61 and slot <= 72 then return "MULTIACTIONBAR1BUTTON"..tostring(n); end
    return nil;
end

local function BF_KBP_KeyMap(profileName)
    local map = {};
    local db = BF_KBP_DB();
    local profile = profileName and db and db[profileName];
    if type(profile) ~= "table" then return map; end
    for i = 1, #profile do
        local b = profile[i];
        if type(b) == "table" then
            local slot = BF_CommandToRawActionSlot(b.command);
            if slot then
                local key = b.key1;
                if (not key or key == "_NULL" or key == "") then key = b.key2; end
                if key and key ~= "_NULL" and key ~= "" then map[slot] = key; end
            end
        end
    end
    return map;
end

local function BF_ABS_Split(data)
    local fields = {};
    data = tostring(data or "");
    for field in string.gmatch(data.."|", "(.-)|") do table.insert(fields, field); end
    return fields;
end

local function BF_ABS_Uncompress(text)
    text = tostring(text or "");
    text = string.gsub(text, "/n", "\n");
    text = string.gsub(text, "/124", "|");
    return BF_Trim(text);
end

local function BF_FindMacroIndexByNameOrBody(name, body)
    local idx = nil;
    if name and name ~= "" and GetMacroIndexByName then
        local ok, found = pcall(GetMacroIndexByName, name);
        if ok and tonumber(found) and tonumber(found) > 0 then return tonumber(found); end
    end
    if body and body ~= "" and GetNumMacros and GetMacroInfo then
        local ok, globalNum, charNum = pcall(GetNumMacros);
        if ok then
            local total = (tonumber(globalNum) or 0) + (tonumber(charNum) or 0);
            for i = 1, total do
                local n, icon, macroBody = GetMacroInfo(i);
                if macroBody == body then idx = i; break; end
            end
        end
    end
    return idx;
end

local function BF_ABS_ToButtonSave(data, rawSlot)
    local f = BF_ABS_Split(data);
    local actionType = string.lower(tostring(f[1] or ""));
    local actionId = tonumber(f[2]) or f[2];
    local bs = {};
    if actionType == "spell" then
        local name = BF_ABS_Uncompress(f[4]);
        local rank = BF_ABS_Uncompress(f[5]);
        local book = BOOKTYPE_SPELL or "spell";
        if name == "" then return bs; end
        local spellIndex, spellBook = BF_FindSpellBookEntry(name, rank, book);
        local link;
        if spellIndex then
            local n, r = BF_SafeGetSpellInfo(spellIndex, spellBook);
            if n then
                name = n;
                rank = r or rank or "";
                book = spellBook or book;
                link = BF_SafeGetSpellLink(spellIndex, book);
            end
        else
            link = BF_SafeGetSpellLink(actionId, book);
        end
        bs["Mode"] = "spell";
        bs["SpellId"] = BF_SpellIdFromLink(link) or actionId;
        bs["SpellName"] = name;
        bs["SpellNameRank"] = BF_SafeFullSpellName(name, rank or "");
        bs["SpellBook"] = book;
    elseif actionType == "item" then
        local itemId = tonumber(actionId);
        local itemName = BF_ABS_Uncompress(f[4]);
        local itemLink;
        if itemId and GetItemInfo then
            local ok, n, link = pcall(GetItemInfo, itemId);
            if ok then
                if (not itemName or itemName == "") and n then itemName = n; end
                itemLink = link;
            end
        end
        bs["Mode"] = "item";
        bs["ItemId"] = itemId or actionId;
        bs["ItemName"] = itemName;
        bs["ItemLink"] = itemLink;
    elseif actionType == "macro" then
        local macroName = BF_ABS_Uncompress(f[4]);
        local macroBody = BF_ABS_Uncompress(f[6]);
        bs["Mode"] = "macro";
        bs["MacroIndex"] = BF_FindMacroIndexByNameOrBody(macroName, macroBody);
        bs["MacroName"] = macroName;
        bs["MacroBody"] = macroBody;
    elseif actionType == "companion" then
        local compIndex = tonumber(actionId);
        local compName = BF_ABS_Uncompress(f[4]);
        local compType = f[5] and f[5] ~= "" and f[5] or "MOUNT";
        local compId = tonumber(f[6]);
        local spellName, texture;
        if GetCompanionInfo and compIndex then
            local ok, id, name, spellId, tex = pcall(GetCompanionInfo, compType, compIndex);
            if ok then
                compId = id or compId;
                compName = name or compName;
                texture = tex;
                if spellId and GetSpellInfo then spellName = GetSpellInfo(spellId); end
            end
        end
        bs["Mode"] = "companion";
        bs["CompanionIndex"] = compIndex;
        bs["CompanionType"] = compType;
        bs["CompanionId"] = compId;
        bs["CompanionName"] = compName;
        bs["CompanionSpellName"] = spellName or compName;
        bs["CompanionTexture"] = texture;
        if not texture then bs["CompanionUnresolved"] = true; end
    elseif actionType == "equipmentset" then
        local setName = BF_ABS_Uncompress(f[2]);
        if setName ~= "" then
            bs["Mode"] = "equipmentset";
            bs["EquipmentSetName"] = setName;
        end
    end
    return bs;
end

local function BF_ImportABSRange(classToken, profileName, set, firstSlot, destName, includeKBPKeys, kbpProfileName, centerCopy, labelSuffix)
    local finalBars = BF_DeepCopy(ButtonForgeSave.Bars or {});
    local existingSave = BF_FindBarSaveInList(finalBars, destName);
    local save;
    if existingSave then
        save = BF_DeepCopy(existingSave);
        save["Label"] = destName;
        save["Buttons"] = BF_EnsureButtonArray(save["Buttons"], math.max(12, #(save["Buttons"] or {})));
    else
        save = BF_NewPresetSave(destName, 1, 12, 1, Const.BG or 0);
        save["Buttons"] = BF_EnsureButtonArray(save["Buttons"], 12);
        if centerCopy and BF_CenterBarSaveOnScreen then BF_CenterBarSaveOnScreen(save); end
    end
    local keyMap = includeKBPKeys and BF_KBP_KeyMap(kbpProfileName) or {};
    local imported, importedKeys = 0, 0;
    for i = 1, 12 do
        local rawSlot = firstSlot + i - 1;
        local data = set[rawSlot];
        local buttonSave = data and BF_ABS_ToButtonSave(data, rawSlot) or {};
        if includeKBPKeys and keyMap[rawSlot] then
            buttonSave["KeyBinding"] = keyMap[rawSlot];
            importedKeys = importedKeys + 1;
        end
        save["Buttons"][i] = buttonSave;
        if buttonSave and buttonSave["Mode"] then imported = imported + 1; end
    end
    save["ImportSource"] = "ActionBarSaver";
    save["ImportABSProfile"] = tostring(classToken)..": "..tostring(profileName);
    save["ImportABSFirstSlot"] = firstSlot;
    save["ImportKBPProfile"] = includeKBPKeys and kbpProfileName or nil;
    save["ImportedKeybindCount"] = importedKeys;
    ButtonForgeSave.UndoProfileBars = BF_DeepCopy(ButtonForgeSave.Bars or {});
    BF_SetBarSaveInList(finalBars, save, destName);
    if not BF_RebuildBarsFromSave(finalBars) then return false, imported, importedKeys; end
    BF_Print("Imported ABS "..tostring(profileName).." "..tostring(labelSuffix or firstSlot).." as ButtonForge bar '"..tostring(destName).."'. Actions: "..tostring(imported).."/12"..(includeKBPKeys and (" Keys: "..tostring(importedKeys).."/12") or "")..(existingSave and " Kept existing bar layout/position." or ""), 0.7, 1, 0.2);
    return true, imported, importedKeys;
end

function Util.ImportActionBarSaverProfileToButtonForge(profileSelection, sourceBarChoice, destName, includeKBPKeys, kbpProfileName, centerCopy)
    if InCombatLockdown and InCombatLockdown() then BF_Print("Cannot import ABS profiles during combat.", 1, 0.2, 0.2); return false; end
    local db = BF_ABS_DB();
    if not db then BF_Print("ActionBarSaverDB was not found. Load ActionBarSaver first.", 1, 0.5, 0.2); return false; end
    local classToken, profileName = BF_ParseClassProfile(profileSelection, BF_GetPlayerClassToken());
    if not profileName or profileName == "" then BF_Print("Select an ActionBarSaver profile first.", 1, 0.5, 0.2); return false; end
    local set = db.sets and db.sets[classToken] and db.sets[classToken][profileName];
    if type(set) ~= "table" then BF_Print("ABS profile not found: "..tostring(classToken)..": "..tostring(profileName), 1, 0.2, 0.2); return false; end
    if includeKBPKeys and (not kbpProfileName or kbpProfileName == "" or not BF_KBP_DB() or not BF_KBP_DB()[kbpProfileName]) then
        BF_Print("KBP key import requested, but the selected KBP profile was not found.", 1, 0.5, 0.2);
        includeKBPKeys = false;
    end
    sourceBarChoice = sourceBarChoice or BF_ABS_BAR_CHOICES[1];
    if sourceBarChoice == "All standard bars" then
        local baseName = BF_Trim(destName or "");
        if baseName == "" then baseName = "ABS_"..tostring(profileName); end
        local okCount = 0;
        for i = 1, #BF_ABS_BAR_CHOICES - 1 do
            local choice = BF_ABS_BAR_CHOICES[i];
            local info = BF_ABS_BAR_INFO[choice];
            if info then
                local ok = BF_ImportABSRange(classToken, profileName, set, info.first, baseName.."_"..info.label, includeKBPKeys, kbpProfileName, centerCopy, info.label);
                if ok then okCount = okCount + 1; end
            end
        end
        BF_Print("Imported "..tostring(okCount).." ABS standard bar(s).", 0.7, 1, 0.2);
        return okCount > 0;
    end
    local info = BF_ABS_BAR_INFO[sourceBarChoice] or BF_ABS_BAR_INFO[BF_ABS_BAR_CHOICES[1]];
    destName = BF_Trim(destName or "");
    if destName == "" then destName = tostring(profileName).."_"..tostring(info.label); end
    return BF_ImportABSRange(classToken, profileName, set, info.first, destName, includeKBPKeys, kbpProfileName, centerCopy, info.label);
end

function Util.ApplyKeyBindingsProfilerProfileToButtonForgeBar(kbpProfileName, sourceBarChoice, destBarName)
    if InCombatLockdown and InCombatLockdown() then BF_Print("Cannot apply KBP keys during combat.", 1, 0.2, 0.2); return false; end
    local db = BF_KBP_DB();
    if not db or not kbpProfileName or not db[kbpProfileName] then BF_Print("KBP profile not found.", 1, 0.5, 0.2); return false; end
    destBarName = BF_Trim(destBarName or "");
    if destBarName == "" then BF_Print("Select a ButtonForge destination bar first.", 1, 0.5, 0.2); return false; end
    local info = BF_ABS_BAR_INFO[sourceBarChoice or BF_ABS_BAR_CHOICES[1]] or BF_ABS_BAR_INFO[BF_ABS_BAR_CHOICES[1]];
    local keyMap = BF_KBP_KeyMap(kbpProfileName);
    local finalBars = BF_DeepCopy(ButtonForgeSave.Bars or {});
    local save = BF_FindBarSaveInList(finalBars, destBarName);
    if not save then BF_Print("ButtonForge bar not found: "..tostring(destBarName), 1, 0.2, 0.2); return false; end
    save["Buttons"] = BF_EnsureButtonArray(save["Buttons"], math.max(12, #(save["Buttons"] or {})));
    local count = 0;
    for i = 1, 12 do
        local rawSlot = info.first + i - 1;
        if keyMap[rawSlot] then
            save["Buttons"][i] = save["Buttons"][i] or {};
            save["Buttons"][i]["KeyBinding"] = keyMap[rawSlot];
            count = count + 1;
        end
    end
    ButtonForgeSave.UndoProfileBars = BF_DeepCopy(ButtonForgeSave.Bars or {});
    if not BF_RebuildBarsFromSave(finalBars) then return false; end
    BF_Print("Applied "..tostring(count).." KBP key(s) from '"..tostring(kbpProfileName).."' to ButtonForge bar '"..tostring(destBarName).."'.", 0.7, 1, 0.2);
    return true;
end

function Util.PrintCompatibilityStatus()
    BF_Print("Compatibility status:", 0.7, 1, 0.2);
    BF_Print("DrDamage: "..((DrDamage and type(DrDamage.CheckAction) == "function") and "loaded" or "not loaded"));
    BF_Print("OmniCC: "..((Util.IsOmniCCAvailable and Util.IsOmniCCAvailable()) and "loaded" or "not loaded"));
    BF_Print("ActionBarSaver: "..(Util.IsActionBarSaverAvailable() and "loaded/SavedVariables available" or "not loaded"));
    BF_Print("KeyBindingsProfiler: "..(Util.IsKeyBindingsProfilerAvailable() and "loaded/SavedVariables available" or "not loaded"));
end

function Util.ScanKeybindConflicts()
    local map = {};
    local count = 0;
    if not Util.ActiveBars then return 0; end
    for bi = 1, #Util.ActiveBars do
        local bar = Util.ActiveBars[bi];
        local bs = bar and bar.BarSave;
        local label = BF_BarName(bar, bi);
        local buttons = bar and bar.Buttons;
        if type(buttons) == "table" then
            for i = 1, #buttons do
                local btn = buttons[i];
                local save = btn and btn.ButtonSave;
                local key = save and save["KeyBinding"];
                if key and key ~= "" then
                    local k = string.upper(tostring(key));
                    map[k] = map[k] or {};
                    table.insert(map[k], {
                        bar = label,
                        slot = i,
                        group = bs and bs["StanceGroup"],
                        page = bs and bs["StancePage"],
                        driver = bs and (bs["StanceLiveVDriver"] or bs["VDriver"]),
                    });
                end
            end
        end
    end
    BF_Print("Keybind conflict scan:", 0.7, 1, 0.2);
    local any = false;
    for key, entries in pairs(map) do
        if #entries > 1 then
            any = true;
            local sameStanceGroup = true;
            local group = entries[1].group;
            if not group then sameStanceGroup = false; end
            for i = 2, #entries do if entries[i].group ~= group then sameStanceGroup = false; break; end end
            local severity = sameStanceGroup and "OK stance-page reuse" or "CONFLICT";
            BF_Print(key.." -> "..severity, sameStanceGroup and 0.7 or 1, sameStanceGroup and 1 or 0.25, sameStanceGroup and 0.2 or 0.25);
            for i = 1, #entries do
                local e = entries[i];
                BF_Print("  - "..tostring(e.bar).." button "..tostring(e.slot)..(e.page and (" ("..tostring(e.page)..")") or ""), 0.82, 0.82, 0.82);
            end
            count = count + 1;
        end
    end
    if not any then BF_Print("No duplicate ButtonForge keybinds found.", 0.5, 1, 0); end
    return count;
end

function Util.DeleteProfile(profileName)
    if not profileName or profileName == "" or profileName == true then
        BF_Print("Usage: /bufo -deleteprofile <name>");
        return;
    end
    ButtonForgeGlobalProfiles[string.upper(profileName)] = nil;
    BF_Print("Deleted profile '"..profileName.."'.");
end

local function BF_ListProfiles()
    local found = false;
    for k, v in pairs(ButtonForgeGlobalProfiles) do
        found = true;
        BF_Print((v.Name or k)..(v.Date and ("  "..v.Date) or ""));
    end
    if not found then BF_Print("No profiles saved."); end
end

function Util.GetButtonActionInfo(buttonName)
    local b = _G[buttonName];
    local button = b and b.ParentButton;
    if not button then return nil; end
    local mode = button.Mode or (button.ButtonSave and button.ButtonSave["Mode"]);
    if mode == "spell" then
        return "spell", button.SpellId, button.SpellBook;
    elseif mode == "item" then
        return "item", button.ItemId;
    elseif mode == "macro" then
        return "macro", button.MacroIndex;
    elseif mode == "companion" then
        return "companion", button.CompanionId, button.CompanionType;
    elseif mode == "equipmentset" then
        return "equipmentset", button.EquipmentSetName;
    elseif mode == "bonusaction" then
        return "bonusaction", button.BonusActionId;
    elseif mode == "customaction" then
        return "customaction", button.CustomActionName;
    end
    return nil;
end

function Util.GetButtonActionInfo2(buttonName)
    local b = _G[buttonName];
    local button = b and b.ParentButton;
    if not button then return nil; end
    local mode = button.Mode or (button.ButtonSave and button.ButtonSave["Mode"]);
    if mode == "spell" then
        local name, rank, index = button.SpellName, button.SpellNameRank, nil;
        if button.SpellId and button.SpellBook and Util.LookupSpellIndex then
            index = Util.LookupSpellIndex(button.SpellNameRank or button.SpellName);
        end
        return "spell", name, rank, index, button.SpellBook;
    elseif mode == "item" then
        return "item", button.ItemId, button.ItemName;
    elseif mode == "macro" then
        return "macro", button.MacroIndex;
    elseif mode == "companion" then
        return "companion", button.CompanionType, button.CompanionIndex;
    elseif mode == "equipmentset" then
        return "equipmentset", button.EquipmentSetName;
    elseif mode == "bonusaction" then
        return "bonusaction", button.BonusActionId;
    elseif mode == "customaction" then
        return "customaction", button.CustomActionName;
    end
    return nil;
end

local function BF_ShowHelp()
    BF_Print("/bufo or /buttonforge commands:");
    BF_Print("gui | -gui = open/close the standalone ButtonForge GUI");
    BF_Print("-keydown on/off = ButtonForge-only cast on key press down");
    BF_Print("-lockeddragedit on/off = allow CTRL+SHIFT editing on locked buttons");
    BF_Print("-list | -createbar <name> | -destroybar <name> | -createcontrolbar <name>");
    BF_Print("-bar <name/#> -rows <n> -cols <n> -scale <n> -coords <left> <top>");
    BF_Print("-bar <name/#> -rename <name> -tooltips on/off -lockbuttons on/off -emptybuttons on/off");
    BF_Print("-bar <name/#> -vismacro <macro condition> -alpha <0-1>");
    BF_Print("-bar <name/#> -macrotext on/off -keybindtext on/off -gap <0-64> -info");
    BF_Print("-bar <name/#> -stancepages auto|warrior|druid|rogue|priest|deathknight|paladin|hunter|mage|warlock|shaman|basic");
    BF_Print("-liststancepages <group> | -stanceedit <group> -page <name> | -stancelive <group> | -stancealign <group>");
    BF_Print("Stance-page dragging: normal drag moves one page; Alt-drag moves the whole stance group.");
    BF_Print("-saveprofile <name> | -loadprofile <name> | -listprofiles | -deleteprofile <name>");
    BF_Print("-savesubprofile <parent> -subprofile <name> | -loadsubprofile <parent> -subprofile <name> | -deletesubprofile <parent> -subprofile <name>");
    BF_Print("-savekeybindprofile <name> | -loadkeybindprofile <name> | -listkeybindprofiles | -clearbfkeybinds");
    BF_Print("-dualspeckeybinds on/off | -spec1keybindprofile <name> | -spec2keybindprofile <name> | -applydualspeckeybinds");
    BF_Print("-importbarfromprofile <profile> -sourcebar <bar> [-destbar <bar>] [-mode full|template] [-center on]");
    BF_Print("-exportbartoprofile <profile> -sourcebar <bar> [-destbar <bar>] [-mode full|template]");
    BF_Print("-duplicatebar <bar> -destbar <name> [-mode full|template] [-center on]");
    BF_Print("-duplicatestancegroup <group> -destgroup <name> [-mode full|template] [-center on]");
    BF_Print("-createpreset <preset> -destbar <name> | -importactionbar <1-10> -destbar <name> [-source raw|visible|bartender] [-keybinds on|off]");
    BF_Print("-compatstatus | -drdamage on|off | -bfcooldowns on|off | -omnicc on|off | -hidedrdcooldown on|off");
    BF_Print("-importabs <profile> [-absclass PALADIN] [-absbar <choice>] [-destbar <name>] [-keybinds on -kbpprofile <name>] [-center on]");
    BF_Print("-applykbp <profile> -sourcebar <ABS bar choice> -destbar <BF bar>");
    BF_Print("-scankeybinds = report duplicate ButtonForge keybinds");
    BF_Print("-repairall | -scanlayout | -restorelast | -repairbonusbars | -repaircontrolbars | -controlbarstatus | -disablecontrolbarkeys | -repairstancegroups | -fixbuttonlayers");
    BF_Print("-lockstancegroup <group> [-mode druid] | -unlockstancegroup <group> | -setupreport | -keybindreport | -keybindstatus | -clearunsafeconflicts");
end


local function BF_FindStanceGroupRepresentative(groupOrBar)
    if not groupOrBar or groupOrBar == true or groupOrBar == "" then return nil; end
    local direct = BF_FindBar(groupOrBar);
    if direct then return direct; end
    local g = string.upper(tostring(groupOrBar));
    for i = 1, #(Util.ActiveBars or {}) do
        local bar = Util.ActiveBars[i];
        local save = bar and bar.BarSave;
        if save and save["StanceGroup"] and string.upper(tostring(save["StanceGroup"])) == g then
            return bar;
        end
    end
    return nil;
end

local function BF_DestroyStanceGroupFromBar(sourceBar)
    if InCombatLockdown and InCombatLockdown() then
        BF_Print("Cannot destroy stance groups during combat.", 1, 0.2, 0.2);
        return 0;
    end
    if not sourceBar or not sourceBar.BarSave then
        BF_Print("No bar selected for stance-group destroy.", 1, 0.2, 0.2);
        return 0;
    end

    local save = sourceBar.BarSave;
    local group = save["StanceGroup"] or save["Label"];
    if not group or group == "" then
        BF_Print("This bar is not part of a stance group. Use the normal Destroy Bar button for a single bar.", 1, 0.5, 0.2);
        return 0;
    end

    local g = string.upper(tostring(group));
    local targets = {};
    for i = 1, #(Util.ActiveBars or {}) do
        local bar = Util.ActiveBars[i];
        local bs = bar and bar.BarSave;
        if bs and bs["StanceGroup"] and string.upper(tostring(bs["StanceGroup"])) == g then
            table.insert(targets, bar);
        end
    end

    if #targets <= 0 then
        BF_Print("No stance pages found for group: "..tostring(group), 1, 0.5, 0.2);
        return 0;
    end

    for i = 1, #targets do
        if targets[i] and targets[i].BarSave then
            Util.DeallocateBar(targets[i]);
        end
    end
    BF_Print("Destroyed stance group "..tostring(group).." ("..tostring(#targets).." bars).");
    return #targets;
end

Util.DestroyStanceGroupFromBar = BF_DestroyStanceGroupFromBar;

local function BF_DestroyStanceGroupByName(groupOrBar)
    local bar = BF_FindStanceGroupRepresentative(groupOrBar);
    if not bar then
        BF_Print("Stance group/bar not found: "..tostring(groupOrBar), 1, 0.2, 0.2);
        return;
    end
    BF_DestroyStanceGroupFromBar(bar);
end

local function BF_ApplyBarCommands(bar, flags)
    if not bar then
        BF_Print("Bar not found. Use /bufo -list to see bars.", 1, 0.2, 0.2);
        return;
    end
    if flags["-rows"] or flags["-cols"] then
        local rows = tonumber(flags["-rows"] or (bar.BarSave and bar.BarSave["Rows"]) or bar.Rows or 1);
        local cols = tonumber(flags["-cols"] or (bar.BarSave and bar.BarSave["Cols"]) or bar.Cols or 1);
        if rows and cols then bar:SetNumButtons(cols, rows); end
    end
    if flags["-scale"] then
        local scale = tonumber(flags["-scale"]);
        if scale and scale >= Const.MinScale then bar:SetScale(scale); end
    end
    if flags["-coords"] then
        local x, y = string.match(tostring(flags["-coords"]), "^%s*([%d%.%-]+)%s*,?%s*([%d%.%-]+)%s*$");
        if x and y then bar:SetPosition(tonumber(x), tonumber(y)); end
    end
    if flags["-rename"] then
        bar:SetLabel(tostring(flags["-rename"]));
    end
    if flags["-tooltips"] then
        local v = BF_Toboolean(flags["-tooltips"], bar.BarSave and bar.BarSave["TooltipsOn"]);
        if v ~= nil then bar:SetTooltips(v); end
    end
    if flags["-lockbuttons"] then
        local v = BF_Toboolean(flags["-lockbuttons"], bar.BarSave and bar.BarSave["ButtonsLocked"]);
        if v ~= nil then bar:SetButtonsLocked(v); end
    end
    if flags["-emptybuttons"] then
        local v = BF_Toboolean(flags["-emptybuttons"], bar.BarSave and bar.BarSave["GridAlwaysOn"]);
        if v ~= nil then bar:SetGridAlwaysOn(v); end
    end
    if flags["-hidevehicle"] then
        local v = BF_Toboolean(flags["-hidevehicle"], bar.BarSave and bar.BarSave["HVehicle"]);
        if v ~= nil then bar:SetHVehicle(v); end
    end
    if flags["-hidespec1"] then
        local v = BF_Toboolean(flags["-hidespec1"], bar.BarSave and bar.BarSave["HSpec1"]);
        if v ~= nil then bar:SetHSpec1(v); end
    end
    if flags["-hidespec2"] then
        local v = BF_Toboolean(flags["-hidespec2"], bar.BarSave and bar.BarSave["HSpec2"]);
        if v ~= nil then bar:SetHSpec2(v); end
    end
    if flags["-vismacro"] then
        bar:SetVD(tostring(flags["-vismacro"]));
    end
    if flags["-alpha"] then
        local a = tonumber(flags["-alpha"]);
        if a and a >= 0 and a <= 1 then
            bar.BarSave["Alpha"] = a;
            bar.ControlFrame:SetAlpha(a);
            bar.ButtonFrame:SetAlpha(a);
        end
    end
    if flags["-macrotext"] then
        local v = BF_Toboolean(flags["-macrotext"], bar.BarSave and bar.BarSave["MacroTextOn"] ~= false);
        if v ~= nil then
            bar.BarSave["MacroTextOn"] = v and true or false;
            BF_RefreshBarTextOptions(bar);
        end
    end
    if flags["-keybindtext"] then
        local v = BF_Toboolean(flags["-keybindtext"], bar.BarSave and bar.BarSave["KeyBindTextOn"] ~= false);
        if v ~= nil then
            bar.BarSave["KeyBindTextOn"] = v and true or false;
            BF_RefreshBarTextOptions(bar);
        end
    end
    if flags["-gap"] then
        local gap = tonumber(flags["-gap"]);
        if gap then BF_ApplyBarGap(bar, gap); end
    end
    if flags["-info"] then
        BF_ShowBarInfo(bar);
    end
    if flags["-stancepages"] then
        BF_CreateStancePages(bar, flags["-stancepages"]);
    end
end

-- Alpha34 helper: repair special ButtonForge bonus bars in the current layout.
-- Minimal version: does not change bar/backdrop layering or empty-button contrast.
function BF_RepairBonusBars()
    if (InCombatLockdown()) then
        BF_Print("Cannot repair bonus bars while in combat.");
        return;
    end
    local Count = 0;
    if (BFUtil and BFUtil.ActiveBars) then
        for i = 1, #BFUtil.ActiveBars do
            local Bar = BFUtil.ActiveBars[i];
            if (Bar and Bar.BarSave and Bar.BarSave["BonusBar"] and Bar.RepairBonusBar) then
                Bar:RepairBonusBar();
                Count = Count + 1;
            end
        end
    end
    BF_Print("Repaired "..Count.." bonus bar(s).");
end

local function BF_SlashHandler(msg)
    if not msg or string.match(msg, "^%s*$") then
        BF_ShowHelp();
        return;
    end

    -- Alpha19: opening the standalone GUI must work as /bufo gui, even
    -- before the ProfileUI slash wrapper has attached. This is UI-only, so
    -- it is safe to allow while in combat; protected controls still refuse
    -- actual bar/profile changes during combat.
    local raw = string.lower(BF_Trim(msg or ""));
    if raw == "gui" or raw == "-gui" or raw == "ui" or raw == "-ui" then
        if ButtonForge_GUI_Toggle then
            ButtonForge_GUI_Toggle();
        else
            BF_Print("ButtonForge GUI is not loaded yet.", 1, 0.2, 0.2);
        end
        return;
    end

    if InCombatLockdown() then
        BF_Print("Most ButtonForge commands cannot be used during combat.", 1, 0.2, 0.2);
        return;
    end

    local flags = BF_ParseSlash(msg);
    if flags["-help"] or flags["-?"] then BF_ShowHelp(); return; end
    if flags["-keydown"] or flags["-castonkeydown"] then
        local raw = flags["-keydown"] or flags["-castonkeydown"];
        local v = BF_Toboolean(raw, ButtonForgeSave and ButtonForgeSave["CastOnKeyDown"]);
        if v ~= nil and Util.SetCastOnKeyDown then
            Util.SetCastOnKeyDown(v);
        else
            BF_Print("Usage: /bufo -keydown on|off", 1, 0.5, 0.2);
        end
        return;
    end
    if flags["-lockeddragedit"] or flags["-ctrlshiftdrag"] or flags["-ctrlshiftlockeddrag"] then
        local raw = flags["-lockeddragedit"] or flags["-ctrlshiftdrag"] or flags["-ctrlshiftlockeddrag"];
        local v = BF_Toboolean(raw, not (ButtonForgeSave and ButtonForgeSave["CtrlShiftLockedDragEdit"] == false));
        if v ~= nil and Util.SetCtrlShiftLockedDragEdit then
            Util.SetCtrlShiftLockedDragEdit(v);
        else
            BF_Print("Usage: /bufo -lockeddragedit on|off", 1, 0.5, 0.2);
        end
        return;
    end
    if flags["-drdamage"] or flags["-drd"] or flags["-drdamagetext"] then
        local raw = flags["-drdamage"] or flags["-drd"] or flags["-drdamagetext"];
        local current = Util.GetDrDamageIntegrationEnabled and Util.GetDrDamageIntegrationEnabled();
        local v = BF_Toboolean(raw, current);
        if v ~= nil and Util.SetDrDamageIntegrationEnabled then
            Util.SetDrDamageIntegrationEnabled(v);
        else
            BF_Print("Usage: /bufo -drdamage on|off", 1, 0.5, 0.2);
        end
        return;
    end
    if flags["-bfcooldowns"] or flags["-bfcooldownnumbers"] or flags["-cooldowntext"] then
        local raw = flags["-bfcooldowns"] or flags["-bfcooldownnumbers"] or flags["-cooldowntext"];
        local current = Util.GetNativeCooldownTextEnabled and Util.GetNativeCooldownTextEnabled();
        local v = BF_Toboolean(raw, current);
        if v ~= nil and Util.SetNativeCooldownTextEnabled then
            Util.SetNativeCooldownTextEnabled(v);
        else
            BF_Print("Usage: /bufo -bfcooldowns on|off", 1, 0.5, 0.2);
        end
        return;
    end
    if flags["-omnicc"] or flags["-omnicccooldowns"] or flags["-omnicccooldowntext"] then
        local raw = flags["-omnicc"] or flags["-omnicccooldowns"] or flags["-omnicccooldowntext"];
        local current = Util.GetOmniCCCooldownTextEnabled and Util.GetOmniCCCooldownTextEnabled();
        local v = BF_Toboolean(raw, current);
        if v ~= nil and Util.SetOmniCCCooldownTextEnabled then
            Util.SetOmniCCCooldownTextEnabled(v);
        else
            BF_Print("Usage: /bufo -omnicc on|off", 1, 0.5, 0.2);
        end
        return;
    end
    if flags["-hidedrdcooldown"] or flags["-hidedrdamagecooldown"] or flags["-hidedrdamagecooldowns"] then
        local raw = flags["-hidedrdcooldown"] or flags["-hidedrdamagecooldown"] or flags["-hidedrdamagecooldowns"];
        local current = Util.GetHideDrDamageDuringCooldownTextEnabled and Util.GetHideDrDamageDuringCooldownTextEnabled();
        local v = BF_Toboolean(raw, current);
        if v ~= nil and Util.SetHideDrDamageDuringCooldownTextEnabled then
            Util.SetHideDrDamageDuringCooldownTextEnabled(v);
        else
            BF_Print("Usage: /bufo -hidedrdcooldown on|off", 1, 0.5, 0.2);
        end
        return;
    end
    if flags["-compatstatus"] or flags["-compatibilitystatus"] then
        if Util.PrintCompatibilityStatus then Util.PrintCompatibilityStatus(); end
        return;
    end
    if flags["-importabs"] or flags["-importactionsaver"] or flags["-importactionbarsaver"] then
        local source = flags["-importabs"] or flags["-importactionsaver"] or flags["-importactionbarsaver"];
        local class = flags["-absclass"];
        if class and source and not string.find(tostring(source), ":", 1, true) then source = tostring(class)..": "..tostring(source); end
        local includeKeys = BF_Toboolean(flags["-keybinds"] or flags["-kbpkeys"] or flags["-keys"], false) and true or false;
        if Util.ImportActionBarSaverProfileToButtonForge then
            Util.ImportActionBarSaverProfileToButtonForge(source, flags["-absbar"] or flags["-sourcebar"] or "Action Bar 1 (1-12)", flags["-destbar"], includeKeys, flags["-kbpprofile"] or flags["-kbp"], BF_Toboolean(flags["-center"] or flags["-centercopy"], false));
        end
        return;
    end
    if flags["-applykbp"] or flags["-importkbpkeys"] then
        local profile = flags["-applykbp"] or flags["-importkbpkeys"];
        if Util.ApplyKeyBindingsProfilerProfileToButtonForgeBar then
            Util.ApplyKeyBindingsProfilerProfileToButtonForgeBar(profile, flags["-sourcebar"] or flags["-absbar"] or "Action Bar 1 (1-12)", flags["-destbar"] or flags["-bar"]);
        end
        return;
    end
    if flags["-createcontrolbar"] or flags["-createvehiclecontrolbar"] or flags["-createvpcbar"] then
        local name = flags["-createcontrolbar"] or flags["-createvehiclecontrolbar"] or flags["-createvpcbar"] or flags["-destbar"] or "Vehicle / Control";
        if Util.CreateVehicleControlBar then Util.CreateVehicleControlBar(name); else BF_Print("Vehicle / Control bar helper is not loaded.", 1, 0.2, 0.2); end
        return;
    end
    if flags["-repaircontrolbar"] or flags["-repaircontrolbars"] or flags["-repairvpcbar"] or flags["-repairvpcbars"] then
        if Util.RepairVehicleControlBars then Util.RepairVehicleControlBars(); else BF_Print("Vehicle / Control bar helper is not loaded.", 1, 0.2, 0.2); end
        return;
    end
    if flags["-listcontrolbars"] or flags["-listvpcbars"] then
        if Util.ListVehicleControlBars then Util.ListVehicleControlBars(); else BF_Print("Vehicle / Control bar helper is not loaded.", 1, 0.2, 0.2); end
        return;
    end
    if flags["-controlbarstatus"] or flags["-vpcstatus"] or flags["-vehiclecontrolstatus"] then
        if Util.VehicleControlBarStatus then Util.VehicleControlBarStatus(); else BF_Print("Vehicle / Control bar helper is not loaded.", 1, 0.2, 0.2); end
        return;
    end
    if flags["-repairbonus"] or flags["-repairbonusbar"] or flags["-repairbonusbars"] then BF_RepairBonusBars(); return; end
    if flags["-createrestorepoint"] or flags["-backup"] then Util.CreateRestorePoint(flags["-createrestorepoint"] or flags["-backup"] or "Manual"); return; end
    if flags["-restorelast"] or flags["-restorepoint"] then Util.RestoreLastRestorePoint(); return; end
    if flags["-scanlayout"] or flags["-layoutscan"] then Util.ScanLayoutIssues(); return; end
    if flags["-repairall"] or flags["-repairlayout"] then Util.RepairAllLayout(); return; end
    if flags["-repairstancegroups"] then Util.RepairStanceGroups(); return; end
    if flags["-cleanorphanstancepages"] or flags["-cleanstancepages"] then Util.CleanOrphanStancePages(); return; end
    if flags["-fixbuttonlayers"] or flags["-repairbuttonlayers"] then Util.RepairButtonLayers(); return; end
    if flags["-refreshframes"] or flags["-refreshbuttons"] or flags["-refreshvisuals"] or flags["-rebuildframes"] then Util.RefreshLiveButtonVisuals(); return; end
    if flags["-clamplayout"] or flags["-clampbars"] then Util.ClampLayoutValues(); return; end
    if flags["-resetbaddrivers"] or flags["-resetvisibilitydrivers"] then Util.ResetBrokenVisibilityDrivers(); return; end
    if flags["-list"] then BF_ListBars(); return; end
    if flags["-listprofiles"] then BF_ListProfiles(); return; end
    if flags["-listkeybindprofiles"] or flags["-bfkeybindprofiles"] then Util.ListKeybindProfiles(); return; end
    if flags["-savekeybindprofile"] or flags["-savebfkeybinds"] then Util.SaveKeybindProfile(flags["-savekeybindprofile"] or flags["-savebfkeybinds"]); return; end
    if flags["-loadkeybindprofile"] or flags["-loadbfkeybinds"] then Util.LoadKeybindProfile(flags["-loadkeybindprofile"] or flags["-loadbfkeybinds"]); return; end
    if flags["-deletekeybindprofile"] or flags["-deletebfkeybinds"] then Util.DeleteKeybindProfile(flags["-deletekeybindprofile"] or flags["-deletebfkeybinds"]); return; end
    if flags["-clearbfkeybinds"] or flags["-clearcurrentkeybinds"] then Util.ClearCurrentKeybinds(); return; end
    if flags["-dualspeckeybinds"] or flags["-dualspecbfkeybinds"] or flags["-autospeckeybinds"] then
        local raw = flags["-dualspeckeybinds"] or flags["-dualspecbfkeybinds"] or flags["-autospeckeybinds"];
        local cfg = Util.GetDualSpecKeybindSettings and Util.GetDualSpecKeybindSettings() or {};
        local v = BF_Toboolean(raw, cfg.Enabled and true or false);
        if v ~= nil and Util.SetDualSpecKeybindEnabled then Util.SetDualSpecKeybindEnabled(v); else BF_Print("Usage: /bufo -dualspeckeybinds on|off", 1, 0.5, 0.2); end
        return;
    end
    if flags["-spec1keybindprofile"] or flags["-spec1bfkeys"] then Util.SetDualSpecKeybindProfile(1, flags["-spec1keybindprofile"] or flags["-spec1bfkeys"]); return; end
    if flags["-spec2keybindprofile"] or flags["-spec2bfkeys"] then Util.SetDualSpecKeybindProfile(2, flags["-spec2keybindprofile"] or flags["-spec2bfkeys"]); return; end
    if flags["-applydualspeckeybinds"] or flags["-applyspecbfkeys"] then Util.ApplyDualSpecKeybindProfile(true, "manual"); return; end
    if flags["-applydualspecbuttons"] or flags["-applyspecbuttons"] then Util.ApplyDualSpecButtons(true, "manual"); return; end
    if flags["-dualspecbuttonsreport"] or flags["-specbuttonsreport"] then Util.DualSpecButtonsReport(); return; end
    if flags["-applydualspeclayout"] or flags["-applyspeclayout"] then Util.ApplyDualSpecLayouts(true, "manual"); return; end
    if flags["-dualspeclayoutreport"] or flags["-speclayoutreport"] then Util.DualSpecLayoutReport(); return; end
    if flags["-saveprofile"] then Util.SaveProfile(flags["-saveprofile"]); return; end
    if flags["-loadprofile"] then Util.LoadProfile(flags["-loadprofile"]); return; end
    if flags["-loadprofiletemplate"] then Util.LoadProfileTemplate(flags["-loadprofiletemplate"]); return; end
    if flags["-deleteprofile"] then Util.DeleteProfile(flags["-deleteprofile"]); return; end
    if flags["-savesubprofile"] then Util.SaveSubProfile(flags["-savesubprofile"], flags["-subprofile"] or flags["-sub"]); return; end
    if flags["-loadsubprofile"] then Util.LoadSubProfile(flags["-loadsubprofile"], flags["-subprofile"] or flags["-sub"], false); return; end
    if flags["-loadsubprofiletemplate"] then Util.LoadSubProfileTemplate(flags["-loadsubprofiletemplate"], flags["-subprofile"] or flags["-sub"]); return; end
    if flags["-deletesubprofile"] then Util.DeleteSubProfile(flags["-deletesubprofile"], flags["-subprofile"] or flags["-sub"]); return; end
    if flags["-renamesubprofile"] then Util.RenameSubProfile(flags["-renamesubprofile"], flags["-subprofile"] or flags["-sub"], flags["-newsubprofile"] or flags["-newsub"] or flags["-destsubprofile"]); return; end
    if flags["-copysubprofile"] then Util.CopySubProfile(flags["-copysubprofile"], flags["-subprofile"] or flags["-sub"], flags["-destprofile"] or flags["-profile"] or flags["-copysubprofile"], flags["-destsubprofile"] or flags["-destsub"], flags["-mode"] or flags["-copymode"]); return; end
    if flags["-importbarfromprofile"] then
        local mode = string.lower(tostring(flags["-mode"] or flags["-copy"] or "full"));
        local templateOnly = BF_IsTemplateFlag(mode);
        local includeKeybinds = BF_CopyModeIncludesKeybinds(mode, flags["-keybinds"] or flags["-keys"]);
        Util.ImportBarFromProfile(flags["-importbarfromprofile"], flags["-sourcebar"], flags["-destbar"], templateOnly, includeKeybinds, BF_Toboolean(flags["-center"] or flags["-centercopy"] or flags["-centerimport"], false));
        return;
    end
    if flags["-exportbartoprofile"] then
        local mode = string.lower(tostring(flags["-mode"] or flags["-copy"] or "full"));
        local templateOnly = BF_IsTemplateFlag(mode);
        local includeKeybinds = BF_CopyModeIncludesKeybinds(mode, flags["-keybinds"] or flags["-keys"]);
        Util.ExportBarToProfile(flags["-exportbartoprofile"], flags["-sourcebar"], flags["-destbar"], templateOnly, includeKeybinds);
        return;
    end
    if flags["-duplicatebar"] then
        Util.DuplicateBar(flags["-duplicatebar"], flags["-destbar"], BF_IsTemplateFlag(flags["-mode"] or flags["-copy"]), BF_Toboolean(flags["-center"] or flags["-centercopy"], false));
        return;
    end
    if flags["-duplicatestancegroup"] then
        Util.DuplicateStanceGroup(flags["-duplicatestancegroup"], flags["-destgroup"] or flags["-destbar"], BF_IsTemplateFlag(flags["-mode"] or flags["-copy"]), BF_Toboolean(flags["-center"] or flags["-centercopy"], false));
        return;
    end
    if flags["-createpreset"] then
        Util.CreateBarPreset(flags["-createpreset"], flags["-destbar"] or flags["-name"]);
        return;
    end
    if flags["-importactionbar"] then
        local keyFlag = flags["-keybinds"] or flags["-importkeybinds"] or flags["-keys"];
        local importKeys = BF_Toboolean(keyFlag, false) and true or false;
        Util.ImportActionBarToButtonForge(flags["-importactionbar"], flags["-destbar"], BF_IsTemplateFlag(flags["-mode"] or flags["-copy"]), flags["-source"] or flags["-importsource"], importKeys);
        return;
    end
    if flags["-scankeybinds"] or flags["-keybindconflicts"] then
        Util.ScanKeybindConflicts();
        return;
    end
    if flags["-destroystancegroup"] then BF_DestroyStanceGroupByName(flags["-destroystancegroup"]); return; end
    if flags["-purgestancegroup"] then BF_DestroyStanceGroupByName(flags["-purgestancegroup"]); return; end
    if flags["-liststancepages"] then BF_ListStancePages(flags["-liststancepages"]); return; end
    if flags["-stanceedit"] then BF_SetStanceEdit(flags["-stanceedit"], flags["-page"]); return; end
    if flags["-stancelive"] then BF_SetStanceLive(flags["-stancelive"]); return; end
    if flags["-stancealign"] then BF_AlignStancePages(flags["-stancealign"], flags["-page"]); return; end

    local selectedBar;
    if flags["-createbar"] then
        local w = UIParent:GetWidth() or 1024;
        local h = UIParent:GetHeight() or 768;
        selectedBar = Util.NewBar(w * 0.45, h * 0.55);
        if selectedBar and flags["-createbar"] ~= true then selectedBar:SetLabel(tostring(flags["-createbar"])); end
    elseif flags["-bar"] then
        selectedBar = BF_FindBar(flags["-bar"]);
    end

    if flags["-destroybar"] then
        local bar = BF_FindBar(flags["-destroybar"]);
        if bar then
            Util.DeallocateBar(bar);
            BF_Print("Destroyed bar.");
        else
            BF_Print("Bar not found: "..tostring(flags["-destroybar"]), 1, 0.2, 0.2);
        end
        return;
    end

    if flags["-gui"] then
        if ButtonForge_GUI_Toggle then
            ButtonForge_GUI_Toggle();
        elseif BFConfigureLayer then
            local v = BF_Toboolean(flags["-gui"], BFConfigureLayer:IsShown());
            if v ~= nil then if v then BFConfigureLayer:Show(); else BFConfigureLayer:Hide(); end end
        end
        return;
    end

    if selectedBar then
        BF_ApplyBarCommands(selectedBar, flags);
        BF_Print("Updated bar "..BF_BarName(selectedBar)..".");
    else
        BF_ShowHelp();
    end
end



-- Alpha27: Alt stance-page group dragging.
-- Normal dragging now moves only the selected stance page again.
-- Hold ALT while starting a drag on a stance-managed page to move every page in that stance group by the same delta.
-- Shift is already used by the alignment-assistant path in Bar.lua; Ctrl is left unused.
do
    local BF_OriginalDragOnMouseDown_GroupMove = Bar.DragOnMouseDown;
    local BF_OriginalDragOnMouseUp_GroupMove = Bar.DragOnMouseUp;

    local function BF_IsStanceManagedBar(bar)
        return bar and bar.BarSave and bar.BarSave["StanceGroup"] and bar.BarSave["StancePage"];
    end

    local function BF_MoveStanceGroupLike(sourceBar, deltaLeft, deltaTop)
        if not BF_IsStanceManagedBar(sourceBar) then return 0; end
        if not deltaLeft or not deltaTop then return 0; end
        if math.abs(deltaLeft) < 0.01 and math.abs(deltaTop) < 0.01 then return 0; end
        if InCombatLockdown and InCombatLockdown() then return 0; end

        local group = string.upper(tostring(sourceBar.BarSave["StanceGroup"]));
        local moved = 0;
        for i = 1, #(Util.ActiveBars or {}) do
            local bar = Util.ActiveBars[i];
            local save = bar and bar.BarSave;
            if bar and bar ~= sourceBar and save and save["StanceGroup"] and string.upper(tostring(save["StanceGroup"])) == group then
                local left = tonumber(save["Left"]) or (bar.ControlFrame and bar.ControlFrame:GetLeft()) or 0;
                local top = tonumber(save["Top"]) or (bar.ControlFrame and bar.ControlFrame:GetTop()) or 0;
                if bar.SetPosition then
                    bar:SetPosition(left + deltaLeft, top + deltaTop);
                else
                    save["Left"] = left + deltaLeft;
                    save["Top"] = top + deltaTop;
                end
                moved = moved + 1;
            end
        end
        return moved;
    end

    local function BF_ShouldGroupDragNow()
        return IsAltKeyDown and IsAltKeyDown();
    end

    function Bar.DragOnMouseDown(ControlFrame, ButtonName)
        local bar = ControlFrame and ControlFrame.ParentBar;
        if BF_IsStanceManagedBar(bar) and BF_ShouldGroupDragNow() then
            bar.BFGroupMoveStartLeft = (bar.BarSave and tonumber(bar.BarSave["Left"])) or ControlFrame:GetLeft();
            bar.BFGroupMoveStartTop = (bar.BarSave and tonumber(bar.BarSave["Top"])) or ControlFrame:GetTop();
            bar.BFGroupMoveAltStarted = true;
        elseif bar then
            bar.BFGroupMoveStartLeft = nil;
            bar.BFGroupMoveStartTop = nil;
            bar.BFGroupMoveAltStarted = nil;
        end
        return BF_OriginalDragOnMouseDown_GroupMove(ControlFrame, ButtonName);
    end

    function Bar.DragOnMouseUp(ControlFrame, ButtonName)
        local bar = ControlFrame and ControlFrame.ParentBar;
        local startLeft, startTop, altStarted;
        if BF_IsStanceManagedBar(bar) then
            startLeft = bar.BFGroupMoveStartLeft;
            startTop = bar.BFGroupMoveStartTop;
            altStarted = bar.BFGroupMoveAltStarted;
        end

        local ret = BF_OriginalDragOnMouseUp_GroupMove(ControlFrame, ButtonName);

        if BF_IsStanceManagedBar(bar) and altStarted and startLeft and startTop and bar.BarSave then
            local newLeft = tonumber(bar.BarSave["Left"]) or ControlFrame:GetLeft();
            local newTop = tonumber(bar.BarSave["Top"]) or ControlFrame:GetTop();
            BF_MoveStanceGroupLike(bar, newLeft - startLeft, newTop - startTop);
        end
        if bar then
            bar.BFGroupMoveStartLeft = nil;
            bar.BFGroupMoveStartTop = nil;
            bar.BFGroupMoveAltStarted = nil;
        end
        return ret;
    end

    -- Expose a small helper for the GUI/commands if needed later.
    Util.MoveStanceGroupLike = BF_MoveStanceGroupLike;
end

-- Expose the full handler for the separate WotLK slash registrar.
ButtonForge_BufoSlashHandler = BF_SlashHandler;

-- Also register here for clients where the final registrar is not loaded for any reason.
SLASH_BUFO1 = "/bufo";
SLASH_BUFO2 = "/buttonforge";
SLASH_BUFO3 = "/bf";
SlashCmdList["BUFO"] = function(msg, editbox)
    if ButtonForge_BufoSlashHandler then
        return ButtonForge_BufoSlashHandler(msg, editbox);
    end
end;


-- Alpha44: future-proofing suite.  These wrappers intentionally avoid visual/layer
-- experiments; they add safety, reporting, keybind management, and stance-mode locks.
do
    local function A44_Settings()
        ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
        if ButtonForgeGlobalSettings.AutoBackupRiskyActions == nil then ButtonForgeGlobalSettings.AutoBackupRiskyActions = true; end
        ButtonForgeGlobalSettings.StanceGroupModes = ButtonForgeGlobalSettings.StanceGroupModes or {};
        ButtonForgeGlobalSettings.StanceGroupModeLocks = ButtonForgeGlobalSettings.StanceGroupModeLocks or {};
        return ButtonForgeGlobalSettings;
    end

    function Util.SetAutoBackupRiskyActions(enabled)
        A44_Settings().AutoBackupRiskyActions = enabled and true or false;
        BF_Print("Auto-backup before risky actions: "..(enabled and "ON" or "OFF")..".");
    end

    function Util.GetAutoBackupRiskyActions()
        return A44_Settings().AutoBackupRiskyActions ~= false;
    end

    local function A44_MakeBackup(reason)
        if not Util.GetAutoBackupRiskyActions or not Util.GetAutoBackupRiskyActions() then return; end
        if InCombatLockdown and InCombatLockdown() then return; end
        if Util.CreateRestorePoint then Util.CreateRestorePoint("Before "..tostring(reason or "risky action"), true); end
    end

    if not Util.BFAlpha44SafetyWrapped then
        Util.BFAlpha44SafetyWrapped = true;
        local function wrap(name, reason)
            local old = Util[name];
            if type(old) == "function" then
                Util[name] = function(...)
                    A44_MakeBackup(reason or name);
                    return old(...);
                end
            end
        end
        wrap("LoadProfile", "profile load");
        wrap("LoadProfileTemplate", "profile template load");
        wrap("LoadSubProfile", "subprofile load");
        wrap("LoadSubProfileTemplate", "subprofile template load");
        wrap("CopySubProfile", "subprofile copy");
        wrap("DeleteSubProfile", "subprofile delete");
        wrap("ImportBarFromProfile", "bar import from profile");
        wrap("ExportBarToProfile", "bar export to profile");
        wrap("DuplicateBar", "bar duplicate");
        wrap("DuplicateStanceGroup", "stance group duplicate");
        wrap("CreateBarPreset", "bar preset create");
        wrap("ImportActionBarToButtonForge", "action bar import");
        if Util.DestroyStanceGroupFromBar then
            local oldDestroyGroup = Util.DestroyStanceGroupFromBar;
            Util.DestroyStanceGroupFromBar = function(...)
                A44_MakeBackup("stance group destroy");
                return oldDestroyGroup(...);
            end
        end
    end

    local function A44_BarName(bar, idx)
        if not bar then return "#"..tostring(idx or "?"); end
        local label = bar.BarSave and bar.BarSave["Label"];
        if label and label ~= "" then return label; end
        return "#"..tostring(idx or "?");
    end

    -- Normal/stance pages and BonusBars are separate priority tiers. Only
    -- duplicates inside one tier need the existing unsafe-conflict cleanup.
    local function A44_UnsafeKeybindEntries(entries)
        local tiers = { {}, {} };
        for i = 1, #entries do
            local tier = entries[i].bonus and 2 or 1;
            table.insert(tiers[tier], entries[i]);
        end
        local unsafe = {};
        for _, tier in ipairs(tiers) do
            local sameGroup = tier[1] and tier[1].group and true or false;
            for i = 2, #tier do if tier[i].group ~= tier[1].group then sameGroup = false; break; end end
            if not sameGroup then
                for i = 2, #tier do table.insert(unsafe, tier[i]); end
            end
        end
        return unsafe;
    end

    function Util.BuildKeybindReport()
        local map = {};
        local lines = {};
        if not Util.ActiveBars then return "No active ButtonForge bars."; end
        for bi = 1, #Util.ActiveBars do
            local bar = Util.ActiveBars[bi];
            local bs = bar and bar.BarSave;
            local buttons = bar and bar.Buttons;
            if type(buttons) == "table" then
                for i = 1, #buttons do
                    local btn = buttons[i];
                    local save = btn and btn.ButtonSave;
                    local key = save and save["KeyBinding"];
                    if key and key ~= "" then
                        key = string.upper(tostring(key));
                        map[key] = map[key] or {};
                        table.insert(map[key], {bar=A44_BarName(bar, bi), slot=i, group=bs and bs["StanceGroup"], page=bs and bs["StancePage"], bonus=bs and bs.BonusBar == true});
                    end
                end
            end
        end
        table.insert(lines, "ButtonForge Keybind Report");
        local conflictCount, okReuseCount, totalKeys = 0, 0, 0;
        for key, entries in pairs(map) do
            totalKeys = totalKeys + 1;
            if #entries > 1 then
                local safeReuse = #A44_UnsafeKeybindEntries(entries) == 0;
                if safeReuse then okReuseCount = okReuseCount + 1; else conflictCount = conflictCount + 1; end
                table.insert(lines, key.." -> "..(safeReuse and "OK state/page reuse" or "CONFLICT"));
                for i = 1, #entries do
                    local e = entries[i];
                    table.insert(lines, "  - "..tostring(e.bar).." button "..tostring(e.slot)..(e.page and (" ("..tostring(e.page)..")") or ""));
                end
            end
        end
        table.insert(lines, "Summary: "..tostring(totalKeys).." bound key(s), "..tostring(okReuseCount).." safe reuse group(s), "..tostring(conflictCount).." unsafe conflict(s).");
        return table.concat(lines, "\n"), conflictCount;
    end

    function Util.KeybindReport()
        local report, conflicts = Util.BuildKeybindReport();
        A44_Settings().LastKeybindReport = report;
        BF_Print("Keybind report saved to ButtonForgeGlobalSettings.LastKeybindReport. Unsafe conflicts: "..tostring(conflicts or 0)..".", conflicts and conflicts > 0 and 1 or 0.7, conflicts and conflicts > 0 and 0.4 or 1, 0.2);
        for line in string.gmatch(report, "[^\n]+") do
            BF_Print(line, 0.82, 0.82, 0.82);
        end
        return report, conflicts;
    end

    function Util.ClearUnsafeKeybindConflicts()
        if InCombatLockdown and InCombatLockdown() then
            BF_Print("Cannot clear keybind conflicts during combat.", 1, 0.2, 0.2);
            return 0;
        end
        A44_MakeBackup("clear unsafe keybind conflicts");
        local map = {};
        for bi = 1, #(Util.ActiveBars or {}) do
            local bar = Util.ActiveBars[bi];
            local bs = bar and bar.BarSave;
            local buttons = bar and bar.Buttons;
            if type(buttons) == "table" then
                for i = 1, #buttons do
                    local btn = buttons[i];
                    local save = btn and btn.ButtonSave;
                    local key = save and save["KeyBinding"];
                    if key and key ~= "" then
                        key = string.upper(tostring(key));
                        map[key] = map[key] or {};
                        table.insert(map[key], {button=btn, save=save, bar=A44_BarName(bar, bi), slot=i, group=bs and bs["StanceGroup"], bonus=bs and bs.BonusBar == true});
                    end
                end
            end
        end
        local cleared = 0;
        for key, entries in pairs(map) do
            if #entries > 1 then
                local unsafe = A44_UnsafeKeybindEntries(entries);
                for i = 1, #unsafe do
                    local e = unsafe[i];
                    if e.save then e.save["KeyBinding"] = nil; cleared = cleared + 1; end
                    if e.button and e.button.SetKeyBind then e.button:SetKeyBind(nil); end
                end
            end
        end
        BF_Print("Cleared "..tostring(cleared).." unsafe duplicate keybind(s). First binding per priority tier and safe state/page reuse were kept.", 0.7, 1, 0.2);
        return cleared;
    end

    -- v1.58.001/v1.58.002: hard visual re-sync for live button frames.
    -- Some operations only change saved/button-side data, and old recycled action
    -- button frames can keep stale icon/backdrop state until a full profile reload.
    -- Ordinary world/spec refreshes update displays only. Explicit hard repair
    -- still reconstructs configured actions from saved slots. Both remain
    -- out-of-combat because grid/state synchronization touches protected frames.
    local A58001_RefreshEventFrame = nil;
    local A58001_RefreshPending = false;
    local A58001_RefreshPendingSoftOnly = nil;
    local function A58001_EnsureRefreshEventFrame()
        if not A58001_RefreshEventFrame then
            A58001_RefreshEventFrame = CreateFrame("Frame");
            A58001_RefreshEventFrame:RegisterEvent("PLAYER_REGEN_ENABLED");
            A58001_RefreshEventFrame:SetScript("OnEvent", function(self, event)
                if event == "PLAYER_REGEN_ENABLED" and A58001_RefreshPending and Util and Util.RefreshLiveButtonVisuals then
                    Util.RefreshLiveButtonVisuals(true, A58001_RefreshPendingSoftOnly);
                end
            end);
        end
    end

    local function A58002_CountSavedButtons()
        local count = 0;
        if ButtonForgeSave and type(ButtonForgeSave.Bars) == "table" then
            for bi = 1, #ButtonForgeSave.Bars do
                local barSave = ButtonForgeSave.Bars[bi];
                if barSave then
                    local cols = tonumber(barSave["Cols"] or 0) or 0;
                    local rows = tonumber(barSave["Rows"] or 0) or 0;
                    local buttons = type(barSave["Buttons"]) == "table" and #barSave["Buttons"] or 0;
                    count = count + math.max(buttons, cols * rows);
                end
            end
        end
        return count;
    end

    local function A58002_SoftRefreshLiveButtonVisuals(silent)
        local count = 0;
        for bi = 1, #(Util.ActiveBars or {}) do
            local bar = Util.ActiveBars[bi];
            local save = bar and bar.BarSave;
            local buttons = bar and bar.Buttons;
            if save and type(buttons) == "table" then
                save["Buttons"] = save["Buttons"] or {};
                local locked = save["ButtonsLocked"] and true or false;
                local tooltips = save["TooltipsOn"] and true or false;
                for slot = 1, #buttons do
                    local btn = buttons[slot];
                    local bsave = save["Buttons"][slot] or (btn and btn.ButtonSave) or {};
                    save["Buttons"][slot] = bsave;
                    -- Actions and keys are already configured. A visual refresh
                    -- must not reset them or regenerate the macro update function.
                    if btn and btn.FullRefresh then btn:FullRefresh(); end
                    if btn and Util.ApplyTextStyleToButton then Util.ApplyTextStyleToButton(btn); end
                    count = count + 1;
                end
                if bar.SetGridAlwaysOn then bar:SetGridAlwaysOn(save["GridAlwaysOn"] and true or false); end
                if bar.SetTooltips then bar:SetTooltips(tooltips); end
                if BF_RefreshBarTextOptions then BF_RefreshBarTextOptions(bar); end
            end
        end
        if Util.RefreshGridStatus then Util.RefreshGridStatus(); end
        if not silent then BF_Print("Refreshed live visuals for "..tostring(count).." ButtonForge button(s).", 0.7, 1, 0.2); end
        return true;
    end

    function Util.RefreshLiveButtonVisuals(silent, softOnly)
        if InCombatLockdown and InCombatLockdown() then
            if not A58001_RefreshPending then
                A58001_RefreshPendingSoftOnly = softOnly and true or false;
            elseif not softOnly then
                A58001_RefreshPendingSoftOnly = false;
            end
            A58001_RefreshPending = true;
            A58001_EnsureRefreshEventFrame();
            if not silent then BF_Print("Button visual refresh delayed until combat ends.", 1, 0.82, 0.2); end
            return false;
        end

        -- v1.58.002: the stubborn black/half-empty login state survives a normal
        -- texture re-sync because the stale state lives on recycled ActionButton
        -- frames. Loading the same profile fixes it because it tears down and
        -- rebuilds the live bars. Make Refresh Buttons do that exact current-save
        -- rebuild first, then run the lighter texture/text pass on the new frames.
        if (not softOnly) and ButtonForgeSave and type(ButtonForgeSave.Bars) == "table" and Util.ActiveBars and #(Util.ActiveBars) > 0 then
            local barCount = #ButtonForgeSave.Bars;
            local buttonCount = A58002_CountSavedButtons();
            local ok = BF_RebuildBarsFromSave(ButtonForgeSave.Bars, true);
            if ok then
                A58002_SoftRefreshLiveButtonVisuals(true);
                A58001_RefreshPending = false;
                if not silent then
                    BF_Print("Rebuilt live ButtonForge frames for "..tostring(barCount).." bar(s), "..tostring(buttonCount).." button slot(s).", 0.7, 1, 0.2);
                end
                return true;
            end
        end

        local ok = A58002_SoftRefreshLiveButtonVisuals(silent);
        A58001_RefreshPending = false;
        return ok;
    end



    -- v1.57.000: ButtonForge-only keybind profiles.
    -- This intentionally snapshots only ButtonForge button bindings, not the
    -- global Blizzard/Bartender keybinding table. Profiles match bars by their
    -- visible BF label and slot number, so they survive layout/profile changes
    -- as long as the destination bar names still exist.
    local function A57_KeybindProfiles()
        local settings = A44_Settings();
        settings.KeybindProfiles = settings.KeybindProfiles or {};
        return settings.KeybindProfiles;
    end

    local function A57_Key(name)
        name = BF_Trim(name or "");
        if name == "" then return nil; end
        return string.upper(name);
    end

    local function A57_CountProfileBindings(profile)
        local count = 0;
        if profile and type(profile.Bindings) == "table" then
            for i = 1, #profile.Bindings do
                if profile.Bindings[i] and profile.Bindings[i].Key then count = count + 1; end
            end
        end
        return count;
    end

    function Util.GetKeybindProfileNames()
        local profiles = A57_KeybindProfiles();
        local names = {};
        for _, profile in pairs(profiles) do
            if profile and profile.Name then table.insert(names, profile.Name); end
        end
        table.sort(names, function(a, b) return string.lower(tostring(a)) < string.lower(tostring(b)); end);
        return names;
    end

    function Util.SaveKeybindProfile(profileName)
        if InCombatLockdown and InCombatLockdown() then
            BF_Print("Cannot save keybind profiles during combat.", 1, 0.2, 0.2);
            return false;
        end
        profileName = BF_Trim(profileName or "");
        if profileName == "" then
            BF_Print("Keybind profile name is empty.", 1, 0.2, 0.2);
            return false;
        end
        local bindings = {};
        local seen = {};
        for bi = 1, #(Util.ActiveBars or {}) do
            local bar = Util.ActiveBars[bi];
            local buttons = bar and bar.Buttons;
            local barName = A44_BarName(bar, bi);
            if type(buttons) == "table" then
                for slot = 1, #buttons do
                    local btn = buttons[slot];
                    local save = btn and btn.ButtonSave;
                    local key = save and save["KeyBinding"];
                    if key and key ~= "" then
                        table.insert(bindings, {Bar = barName, BarIndex = bi, Slot = slot, Key = tostring(key)});
                        seen[string.upper(tostring(key))] = true;
                    end
                end
            end
        end
        local uniqueKeys = 0;
        for _ in pairs(seen) do uniqueKeys = uniqueKeys + 1; end
        local profile = {
            Name = profileName,
            Date = date("%m/%d/%y %H:%M:%S"),
            Char = UnitName("player"),
            Realm = GetRealmName(),
            Bindings = bindings,
            Count = #bindings,
            UniqueKeys = uniqueKeys,
        };
        A57_KeybindProfiles()[A57_Key(profileName)] = profile;
        BF_Print("Saved BF keybind profile '"..profileName.."' ("..tostring(#bindings).." binding(s)).", 0.7, 1, 0.2);
        return true;
    end

    function Util.ClearCurrentKeybinds()
        if InCombatLockdown and InCombatLockdown() then
            BF_Print("Cannot clear ButtonForge keybinds during combat.", 1, 0.2, 0.2);
            return 0;
        end
        A44_MakeBackup("clear current BF keybinds");
        local cleared = 0;
        for bi = 1, #(Util.ActiveBars or {}) do
            local bar = Util.ActiveBars[bi];
            local buttons = bar and bar.Buttons;
            if type(buttons) == "table" then
                for slot = 1, #buttons do
                    local btn = buttons[slot];
                    local save = btn and btn.ButtonSave;
                    if save and save["KeyBinding"] then
                        if btn and btn.SetKeyBind then btn:SetKeyBind(nil); else save["KeyBinding"] = nil; end
                        cleared = cleared + 1;
                    end
                end
            end
        end
        if Util.RefreshLiveButtonVisuals then Util.RefreshLiveButtonVisuals(true, true); end
        BF_Print("Cleared "..tostring(cleared).." ButtonForge keybind(s).", 0.7, 1, 0.2);
        return cleared;
    end

    function Util.LoadKeybindProfile(profileName, suppressBackup, deferRefresh)
        if InCombatLockdown and InCombatLockdown() then
            BF_Print("Cannot load keybind profiles during combat.", 1, 0.2, 0.2);
            return false;
        end
        profileName = BF_Trim(profileName or "");
        local profile = A57_KeybindProfiles()[A57_Key(profileName) or ""];
        if not profile then
            BF_Print("Keybind profile not found: "..tostring(profileName), 1, 0.2, 0.2);
            return false;
        end
        if not suppressBackup then A44_MakeBackup("load BF keybind profile"); end

        -- Exact restore semantics: first clear every BF keybind, then apply the
        -- saved profile to matching bar-name/slot locations.
        for bi = 1, #(Util.ActiveBars or {}) do
            local bar = Util.ActiveBars[bi];
            local buttons = bar and bar.Buttons;
            if type(buttons) == "table" then
                for slot = 1, #buttons do
                    local btn = buttons[slot];
                    local save = btn and btn.ButtonSave;
                    if save and save["KeyBinding"] then
                        if btn and btn.SetKeyBind then btn:SetKeyBind(nil); else save["KeyBinding"] = nil; end
                    end
                end
            end
        end

        local byName = {};
        for bi = 1, #(Util.ActiveBars or {}) do
            local bar = Util.ActiveBars[bi];
            local name = A44_BarName(bar, bi);
            if name and name ~= "" then byName[name] = byName[name] or bar; end
        end

        local applied, missing = 0, 0;
        for i = 1, #(profile.Bindings or {}) do
            local rec = profile.Bindings[i];
            local bar = rec and rec.Bar and byName[rec.Bar] or nil;
            local slot = tonumber(rec and rec.Slot);
            local key = rec and rec.Key;
            local btn = bar and slot and bar.Buttons and bar.Buttons[slot];
            if btn and key and key ~= "" then
                if btn.SetKeyBind then btn:SetKeyBind(key); elseif btn.ButtonSave then btn.ButtonSave["KeyBinding"] = key; end
                applied = applied + 1;
            else
                missing = missing + 1;
            end
        end
        if not deferRefresh and Util.RefreshLiveButtonVisuals then Util.RefreshLiveButtonVisuals(true, true); end
        BF_Print("Loaded BF keybind profile '"..tostring(profile.Name or profileName).."': "..tostring(applied).." applied, "..tostring(missing).." missing target(s).", missing > 0 and 1 or 0.7, missing > 0 and 0.82 or 1, 0.2);
        return true;
    end

    function Util.DeleteKeybindProfile(profileName)
        profileName = BF_Trim(profileName or "");
        local key = A57_Key(profileName);
        if not key or not A57_KeybindProfiles()[key] then
            BF_Print("Keybind profile not found: "..tostring(profileName), 1, 0.2, 0.2);
            return false;
        end
        A57_KeybindProfiles()[key] = nil;
        BF_Print("Deleted BF keybind profile '"..profileName.."'.", 0.7, 1, 0.2);
        return true;
    end

    function Util.ListKeybindProfiles()
        local names = Util.GetKeybindProfileNames();
        if #names == 0 then
            BF_Print("No BF keybind profiles saved yet.", 1, 0.82, 0.2);
            return names;
        end
        BF_Print("BF keybind profiles:");
        local profiles = A57_KeybindProfiles();
        for i = 1, #names do
            local p = profiles[A57_Key(names[i])];
            BF_Print("  - "..tostring(names[i]).." ("..tostring(A57_CountProfileBindings(p)).." binding(s)"..(p and p.Date and (", "..tostring(p.Date)) or "")..")", 0.82, 0.82, 0.82);
        end
        return names;
    end

    -- v1.58.000: dual-spec ButtonForge keybind profile switching.
    -- This only swaps ButtonForge button keybinds. It does not touch Blizzard,
    -- Bartender, BindPad, or the global WoW keybinding table.
    local A58_LastAppliedKey = nil;
    local A58_PendingOutOfCombat = false;
    local A58_EventFrame = CreateFrame("Frame");

    local function A58_DualSpecSettings()
        local settings = A44_Settings();
        settings.DualSpecKeybindProfiles = settings.DualSpecKeybindProfiles or {};
        if settings.DualSpecKeybindProfiles.Enabled == nil then settings.DualSpecKeybindProfiles.Enabled = false; end
        return settings.DualSpecKeybindProfiles;
    end

    local function A58_GetCurrentSpec()
        local spec = nil;
        if GetActiveTalentGroup then spec = tonumber(GetActiveTalentGroup()); end
        if spec ~= 1 and spec ~= 2 then return nil; end
        return spec;
    end

    local function A58_ProfileExists(name)
        local key = A57_Key(name or "");
        if not key then return nil; end
        return A57_KeybindProfiles()[key];
    end

    local function A58_ScheduleApply(reason)
        if Util.ScheduleSpecVisualRefresh then Util.ScheduleSpecVisualRefresh(reason); return; end
        if not A58_EventFrame then return; end
        A58_EventFrame.PendingReason = reason or "event";
        A58_EventFrame.Delay = 0.35;
        A58_EventFrame:SetScript("OnUpdate", function(self, elapsed)
            self.Delay = (self.Delay or 0) - (elapsed or 0);
            if self.Delay > 0 then return; end
            self:SetScript("OnUpdate", nil);
            if Util and Util.ApplyDualSpecKeybindProfile then
                Util.ApplyDualSpecKeybindProfile(false, self.PendingReason or "event");
            end
        end);
    end

    function Util.GetDualSpecKeybindSettings()
        return A58_DualSpecSettings();
    end

    function Util.GetDualSpecKeybindProfile(spec)
        spec = tonumber(spec);
        if spec ~= 1 and spec ~= 2 then return nil; end
        local cfg = A58_DualSpecSettings();
        local name = cfg["Spec"..tostring(spec)];
        if name == "" then return nil; end
        return name;
    end

    function Util.SetDualSpecKeybindProfile(spec, profileName)
        spec = tonumber(spec);
        if spec ~= 1 and spec ~= 2 then
            BF_Print("Dual-spec keybind profile spec must be 1 or 2.", 1, 0.2, 0.2);
            return false;
        end
        profileName = BF_Trim(profileName or "");
        if profileName == "<none>" or profileName == "-" or string.lower(profileName) == "none" then profileName = ""; end
        if profileName ~= "" and not A58_ProfileExists(profileName) then
            BF_Print("BF keybind profile not found: "..tostring(profileName), 1, 0.5, 0.2);
            return false;
        end
        local cfg = A58_DualSpecSettings();
        cfg["Spec"..tostring(spec)] = profileName;
        A58_LastAppliedKey = nil;
        BF_Print("Spec "..tostring(spec).." BF keybind profile: "..(profileName ~= "" and profileName or "<none>"));
        return true;
    end

    function Util.SetDualSpecKeybindEnabled(enabled)
        local cfg = A58_DualSpecSettings();
        cfg.Enabled = enabled and true or false;
        A58_LastAppliedKey = nil;
        BF_Print("Dual spec BF keybind profile switching: "..(cfg.Enabled and "ON" or "OFF")..".");
        if cfg.Enabled then A58_ScheduleApply("enabled"); end
        return cfg.Enabled;
    end

    function Util.ApplyDualSpecKeybindProfile(force, reason, deferRefresh)
        local cfg = A58_DualSpecSettings();
        if not force and not cfg.Enabled then return false; end
        if not Util.Loaded then
            A58_ScheduleApply(reason or "waiting for load");
            return false;
        end
        local spec = A58_GetCurrentSpec();
        if not spec then
            if force then BF_Print("Could not detect active talent spec.", 1, 0.5, 0.2); end
            return false;
        end
        local profileName = cfg["Spec"..tostring(spec)];
        profileName = BF_Trim(profileName or "");
        if profileName == "" then
            if force then BF_Print("No BF keybind profile assigned to Spec "..tostring(spec)..".", 1, 0.5, 0.2); end
            return false;
        end
        if not A58_ProfileExists(profileName) then
            BF_Print("Dual spec BF keybind profile missing for Spec "..tostring(spec)..": "..tostring(profileName), 1, 0.5, 0.2);
            return false;
        end
        local applyKey = tostring(spec)..":"..string.upper(profileName);
        if not force and A58_LastAppliedKey == applyKey then return true; end
        if InCombatLockdown and InCombatLockdown() then
            A58_PendingOutOfCombat = true;
            BF_Print("Dual spec BF keybind load delayed until combat ends.", 1, 0.82, 0.2);
            return false;
        end
        local ok = Util.LoadKeybindProfile(profileName, true, deferRefresh);
        if ok then
            A58_LastAppliedKey = applyKey;
            A58_PendingOutOfCombat = false;
            BF_Print("Dual spec loaded BF keybind profile '"..tostring(profileName).."' for Spec "..tostring(spec)..".", 0.7, 1, 0.2);
        end
        return ok;
    end

    A58_EventFrame:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED");
    A58_EventFrame:RegisterEvent("PLAYER_ENTERING_WORLD");
    A58_EventFrame:RegisterEvent("PLAYER_REGEN_ENABLED");
    A58_EventFrame:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_REGEN_ENABLED" then
            if A58_PendingOutOfCombat then A58_ScheduleApply("combat ended"); end
        elseif event == "ACTIVE_TALENT_GROUP_CHANGED" then
            A58_LastAppliedKey = nil;
            A58_ScheduleApply("spec change");
        elseif event == "PLAYER_ENTERING_WORLD" then
            A58_ScheduleApply("login");
        end
    end);
    if Util.RegisterCallback then
        Util.RegisterCallback(function(_, event)
            if event == "INITIALISED" then A58_ScheduleApply("initialised"); end
        end, nil);
    end


    -- v1.69.002 / v1.69.003: dual-spec per-bar button contents and layout.
    local A690_PendingOutOfCombatButtons = false;
    local A690_PendingOutOfCombatLayouts = false;
    local A690_EventFrame = CreateFrame("Frame");

    local A690_ActionFields = {
        "Mode", "SpellId", "SpellNameRank", "SpellName", "SpellBook",
        "ItemId", "ItemName", "ItemLink", "MacroIndex", "MacroName", "MacroBody",
        "BFMacroLibraryName", "BFMacroName", "BFMacroBody", "BFMacroIcon",
        "CompanionId", "CompanionType", "CompanionIndex", "CompanionName", "CompanionSpellName", "CompanionTexture", "CompanionUnresolved",
        "EquipmentSetId", "EquipmentSetName", "BonusActionId", "CustomActionName"
    };
    local A690_LayoutFields = {
        "Left", "Top", "Scale", "Rows", "Cols", "ButtonGap", "Alpha", "ButtonsLocked", "GridAlwaysOn", "TooltipsOn", "MacroTextOn", "KeyBindTextOn"
    };

    local function A690_CurrentSpec()
        local spec = nil;
        if GetActiveTalentGroup then spec = tonumber(GetActiveTalentGroup()); end
        if spec ~= 1 and spec ~= 2 then return nil; end
        return spec;
    end
    local function A690_BarFromAny(barOrName)
        if type(barOrName) == "table" and barOrName.BarSave then return barOrName; end
        if BF_FindBar then return BF_FindBar(barOrName); end
        return nil;
    end
    local function A690_BarLabel(bar)
        return (bar and bar.BarSave and (bar.BarSave.Label or bar.BarSave["Label"])) or "<none>";
    end
    local function A690_ButtonCount(save)
        if type(save) ~= "table" then return 0; end
        local rows = tonumber(save.Rows or save["Rows"] or 0) or 0;
        local cols = tonumber(save.Cols or save["Cols"] or 0) or 0;
        local count = rows * cols;
        if count <= 0 and type(save.Buttons) == "table" then count = #save.Buttons; end
        return count;
    end
    local function A690_ActionOnly(buttonSave)
        local out = {};
        if type(buttonSave) ~= "table" then return out; end
        for i = 1, #A690_ActionFields do
            local key = A690_ActionFields[i];
            if buttonSave[key] ~= nil then out[key] = BF_DeepCopy(buttonSave[key]); end
        end
        return out;
    end
    local function A690_EnsureActionStorage(save)
        if type(save) ~= "table" then return nil; end
        save.DualSpecButtons = type(save.DualSpecButtons) == "table" and save.DualSpecButtons or {};
        return save.DualSpecButtons;
    end
    local function A690_CaptureBarActions(bar, spec)
        spec = tonumber(spec);
        if spec ~= 1 and spec ~= 2 or not bar or not bar.BarSave then return false; end
        local save = bar.BarSave;
        local store = A690_EnsureActionStorage(save);
        if not store then return false; end
        local count = A690_ButtonCount(save);
        local snapshot = {};
        local liveButtons = bar.Buttons or {};
        local saveButtons = save.Buttons or {};
        for i = 1, count do
            local src = (liveButtons[i] and liveButtons[i].ButtonSave) or saveButtons[i] or {};
            snapshot[i] = A690_ActionOnly(src);
        end
        store[spec] = snapshot;
        return true, count;
    end
    local function A690_NormalizeActionSnapshot(bar, spec)
        spec = tonumber(spec);
        if spec ~= 1 and spec ~= 2 or not bar or not bar.BarSave then return nil; end
        local save = bar.BarSave;
        local store = A690_EnsureActionStorage(save);
        if type(store[spec]) ~= "table" then A690_CaptureBarActions(bar, spec); end
        local snap = store[spec];
        local count = A690_ButtonCount(save);
        for i = 1, count do if type(snap[i]) ~= "table" then snap[i] = {}; end end
        for i = count + 1, #(snap or {}) do snap[i] = nil; end
        return snap;
    end
    local function A690_ApplyActionToButton(button, action)
        if not button then return false; end
        action = type(action) == "table" and action or {};
        local key = button.ButtonSave and button.ButtonSave.KeyBinding;
        local mode = action.Mode;
        if mode == "spell" then button:SetCommandExplicitSpell(action.SpellId, action.SpellNameRank, action.SpellName, action.SpellBook);
        elseif mode == "item" then button:SetCommandExplicitItem(action.ItemId, action.ItemName, action.ItemLink);
        elseif mode == "macro" then button:SetCommandExplicitMacro(action.MacroIndex, action.MacroName, action.MacroBody);
        elseif mode == "bfmacro" then button:SetCommandExplicitBFMacro(action.BFMacroLibraryName or action.BFMacroName, action.BFMacroBody, action.BFMacroIcon);
        elseif mode == "companion" then button:SetCommandExplicitCompanion(action.CompanionId, action.CompanionType, action.CompanionIndex, action.CompanionName, action.CompanionSpellName, action.CompanionTexture); if button.ButtonSave then button.ButtonSave.CompanionUnresolved = action.CompanionUnresolved and true or nil; end
        elseif mode == "equipmentset" then button:SetCommandExplicitEquipmentSet(action.EquipmentSetId, action.EquipmentSetName);
        elseif mode == "bonusaction" then button:SetCommandExplicitBonusAction(action.BonusActionId);
        elseif mode == "customaction" then button:SetCommandExplicitCustomAction(action.CustomActionName);
        else button:ClearCommand(); end
        if key and button.ButtonSave then button.ButtonSave.KeyBinding = key; end
        if button.FullRefresh then button:FullRefresh(); end
        if Util.ApplyTextStyleToButton then Util.ApplyTextStyleToButton(button); end
        return true;
    end
    local function A690_ApplyActionSnapshotToBar(bar, spec)
        spec = tonumber(spec);
        if spec ~= 1 and spec ~= 2 or not bar or not bar.BarSave then return false; end
        local snap = A690_NormalizeActionSnapshot(bar, spec);
        if type(snap) ~= "table" then return false; end
        local count = A690_ButtonCount(bar.BarSave);
        for i = 1, count do A690_ApplyActionToButton(bar.Buttons and bar.Buttons[i], snap[i]); end
        bar.BarSave.DualSpecLastAppliedSpec = spec;
        bar.BFDualSpecCapturedSpec, bar.BFDualSpecCapturedSave = nil, nil;
        bar.BFDualSpecButtonsSave, bar.BFDualSpecButtonsSpec = bar.BarSave, spec;
        return true;
    end

    local function A690_CopyCurrentButtons(save)
        local count = A690_ButtonCount(save);
        save.Buttons = type(save.Buttons) == "table" and save.Buttons or {};
        local out = {};
        for i = 1, count do out[i] = BF_DeepCopy(save.Buttons[i] or {}); end
        return out;
    end
    local function A690_RestoreSharedButtonsIfNeeded(save, count)
        if type(save) ~= "table" then return; end
        if type(save.DualSpecSharedButtons) == "table" then
            save.Buttons = type(save.Buttons) == "table" and save.Buttons or {};
            for i = 1, #(save.DualSpecSharedButtons) do
                if i > count or type(save.Buttons[i]) ~= "table" then save.Buttons[i] = BF_DeepCopy(save.DualSpecSharedButtons[i]); end
            end
        end
    end
    local function A690_CaptureSharedButtonsIfNeeded(save)
        if type(save) ~= "table" then return; end
        if save.DualSpecButtonMode ~= "buttons" then
            local current = A690_CopyCurrentButtons(save);
            local old = type(save.DualSpecSharedButtons) == "table" and save.DualSpecSharedButtons or {};
            for i = 1, #old do if current[i] == nil then current[i] = BF_DeepCopy(old[i]); end end
            save.DualSpecSharedButtons = current;
        end
    end
    local function A690_LayoutOnly(save)
        local out = {};
        if type(save) ~= "table" then return out; end
        for i = 1, #A690_LayoutFields do
            local key = A690_LayoutFields[i];
            if save[key] ~= nil then out[key] = BF_DeepCopy(save[key]); end
        end
        return out;
    end
    local function A690_EnsureLayoutStorage(save)
        if type(save) ~= "table" then return nil; end
        save.DualSpecLayouts = type(save.DualSpecLayouts) == "table" and save.DualSpecLayouts or {};
        return save.DualSpecLayouts;
    end
    local function A690_CaptureBarLayout(bar, spec)
        spec = tonumber(spec);
        if spec ~= 1 and spec ~= 2 or not bar or not bar.BarSave then return false; end
        local save = bar.BarSave;
        if bar.ControlFrame and bar.ControlFrame.GetLeft and bar.ControlFrame.GetTop then
            save.Left = bar.ControlFrame:GetLeft() or save.Left;
            save.Top = bar.ControlFrame:GetTop() or save.Top;
        end
        local store = A690_EnsureLayoutStorage(save);
        store[spec] = A690_LayoutOnly(save);
        return true;
    end
    local function A690_NormalizeLayoutSnapshot(bar, spec)
        spec = tonumber(spec);
        if spec ~= 1 and spec ~= 2 or not bar or not bar.BarSave then return nil; end
        local save = bar.BarSave;
        local store = A690_EnsureLayoutStorage(save);
        if type(store[spec]) ~= "table" then A690_CaptureBarLayout(bar, spec); end
        return store[spec];
    end
    local function A690_ApplyLayoutToBar(bar, layout, spec)
        if not bar or not bar.BarSave or type(layout) ~= "table" then return false; end
        if InCombatLockdown and InCombatLockdown() then return false; end
        local save = bar.BarSave;
        A690_CaptureSharedButtonsIfNeeded(save);
        local cols = tonumber(layout.Cols or save.Cols or 1) or 1;
        local rows = tonumber(layout.Rows or save.Rows or 1) or 1;
        if cols < 1 then cols = 1; end; if rows < 1 then rows = 1; end
        local count = cols * rows;
        A690_RestoreSharedButtonsIfNeeded(save, count);
        -- Capture the outgoing actions before a smaller incoming layout removes
        -- slots. The subsequent action batch must not recapture the resized bar.
        if save.DualSpecButtonMode == "buttons" and
            (bar.Cols ~= cols or bar.Rows ~= rows or tonumber(save.DualSpecLastAppliedSpec) ~= spec) then
            local prev = tonumber(save.DualSpecLastAppliedSpec);
            if prev == 1 or prev == 2 then A690_CaptureBarActions(bar, prev); end
            bar.BFDualSpecCapturedSpec, bar.BFDualSpecCapturedSave = spec, save;
            bar.BFDualSpecButtonsSpec = nil;
        end
        save.Cols, save.Rows = cols, rows;
        if bar.SetNumButtons and (bar.Cols ~= cols or bar.Rows ~= rows) then bar:SetNumButtons(cols, rows); end
        if layout.Left ~= nil and layout.Top ~= nil and bar.SetPosition then bar:SetPosition(layout.Left, layout.Top); else save.Left, save.Top = layout.Left or save.Left, layout.Top or save.Top; end
        if layout.Scale ~= nil and bar.SetScale then bar:SetScale(tonumber(layout.Scale) or save.Scale or 1); else save.Scale = layout.Scale or save.Scale; end
        if layout.ButtonGap ~= nil and BF_ApplyBarGap then BF_ApplyBarGap(bar, layout.ButtonGap, true); else save.ButtonGap = layout.ButtonGap or save.ButtonGap; end
        if layout.Alpha ~= nil then
            local a = tonumber(layout.Alpha);
            if a then save.Alpha = a; if bar.ControlFrame then bar.ControlFrame:SetAlpha(a); end; if bar.ButtonFrame then bar.ButtonFrame:SetAlpha(a); end end
        end
        if layout.ButtonsLocked ~= nil and bar.SetButtonsLocked then bar:SetButtonsLocked(layout.ButtonsLocked and true or false); else save.ButtonsLocked = layout.ButtonsLocked; end
        if layout.GridAlwaysOn ~= nil and bar.SetGridAlwaysOn then bar:SetGridAlwaysOn(layout.GridAlwaysOn and true or false); else save.GridAlwaysOn = layout.GridAlwaysOn; end
        if layout.TooltipsOn ~= nil and bar.SetTooltips then bar:SetTooltips(layout.TooltipsOn and true or false); else save.TooltipsOn = layout.TooltipsOn; end
        if layout.MacroTextOn ~= nil then save.MacroTextOn = layout.MacroTextOn and true or false; end
        if layout.KeyBindTextOn ~= nil then save.KeyBindTextOn = layout.KeyBindTextOn and true or false; end
        if BF_RefreshBarTextOptions then BF_RefreshBarTextOptions(bar); end
        save.DualSpecLastAppliedLayoutSpec = spec;
        bar.BFDualSpecLayoutSave, bar.BFDualSpecLayoutSpec = save, spec;
        return true;
    end
    local function A690_ScheduleApply(reason)
        if not A690_EventFrame then return; end
        A690_EventFrame.PendingReason = reason or "event";
        A690_EventFrame.Delay = 0.35;
        A690_EventFrame:SetScript("OnUpdate", function(self, elapsed)
            self.Delay = (self.Delay or 0) - (elapsed or 0);
            if self.Delay > 0 then return; end
            if not Util.Loaded then self.Delay = 0.10; return; end
            self:SetScript("OnUpdate", nil);
            if InCombatLockdown and InCombatLockdown() then
                A690_PendingOutOfCombatLayouts, A690_PendingOutOfCombatButtons = true, true;
                return;
            end
            local reason = self.PendingReason or "event";
            Util.ApplyDualSpecLayouts(false, reason, true);
            Util.ApplyDualSpecButtons(false, reason, true);
            if Util.ApplyDualSpecKeybindProfile then Util.ApplyDualSpecKeybindProfile(false, reason, true); end
            -- One display-only pass after the complete batch, including unchanged
            -- zone entries (usability/cooldowns can change without a spec change).
            if Util.RefreshLiveButtonVisuals then Util.RefreshLiveButtonVisuals(true, true); end
        end);
    end
    Util.ScheduleSpecVisualRefresh = A690_ScheduleApply;

    function Util.GetDualSpecButtonMode(barOrName) local b=A690_BarFromAny(barOrName); return (b and b.BarSave and b.BarSave.DualSpecButtonMode=="buttons") and "buttons" or "shared"; end
    function Util.SetDualSpecButtonMode(barOrName, mode)
        local bar=A690_BarFromAny(barOrName); if not bar or not bar.BarSave then BF_Print("Select a ButtonForge bar first.",1,0.2,0.2); return false; end
        if InCombatLockdown and InCombatLockdown() then BF_Print("Cannot change dual-spec button mode during combat.",1,0.2,0.2); return false; end
        if mode=="buttons" or mode=="Different buttons per spec" then
            bar.BFDualSpecButtonsSpec=nil; bar.BarSave.DualSpecButtonMode="buttons"; A690_EnsureActionStorage(bar.BarSave);
            if type(bar.BarSave.DualSpecButtons[1]) ~= "table" then A690_CaptureBarActions(bar,1); end
            if type(bar.BarSave.DualSpecButtons[2]) ~= "table" then A690_CaptureBarActions(bar,2); end
            local spec=A690_CurrentSpec(); if spec then bar.BarSave.DualSpecLastAppliedSpec=spec; end
            BF_Print("Dual Spec buttons enabled for '"..A690_BarLabel(bar).."'.",0.7,1,0.2);
        else
            local spec=A690_CurrentSpec(); if spec then A690_CaptureBarActions(bar,spec); end
            bar.BarSave.DualSpecButtonMode=nil;
            BF_Print("Dual Spec buttons disabled for '"..A690_BarLabel(bar).."'. Snapshots kept; Reset deletes them.",0.82,0.82,0.82);
        end
        return true;
    end
    function Util.CopyCurrentButtonsToDualSpec(barOrName, spec) local bar=A690_BarFromAny(barOrName); spec=tonumber(spec); if not bar or not bar.BarSave then BF_Print("Select a ButtonForge bar first.",1,0.2,0.2); return false; end; if spec~=1 and spec~=2 then return false; end; if InCombatLockdown and InCombatLockdown() then BF_Print("Cannot copy dual-spec buttons during combat.",1,0.2,0.2); return false; end; bar.BarSave.DualSpecButtonMode="buttons"; local ok,count=A690_CaptureBarActions(bar,spec); if ok then BF_Print("Copied current actions from '"..A690_BarLabel(bar).."' to Spec "..spec.." ("..tostring(count or 0).." slots).",0.7,1,0.2); end; return ok; end
    function Util.CopyDualSpecButtons(barOrName, fromSpec, toSpec) local bar=A690_BarFromAny(barOrName); fromSpec=tonumber(fromSpec); toSpec=tonumber(toSpec); if not bar or not bar.BarSave then BF_Print("Select a ButtonForge bar first.",1,0.2,0.2); return false; end; if (fromSpec~=1 and fromSpec~=2) or (toSpec~=1 and toSpec~=2) then return false; end; if InCombatLockdown and InCombatLockdown() then BF_Print("Cannot copy dual-spec buttons during combat.",1,0.2,0.2); return false; end; bar.BarSave.DualSpecButtonMode="buttons"; local src=A690_NormalizeActionSnapshot(bar,fromSpec); A690_EnsureActionStorage(bar.BarSave)[toSpec]=BF_DeepCopy(src); bar.BFDualSpecButtonsSpec=nil; BF_Print("Copied '"..A690_BarLabel(bar).."' Spec "..fromSpec.." buttons to Spec "..toSpec..".",0.7,1,0.2); return true; end
    function Util.ResetDualSpecButtons(barOrName) local bar=A690_BarFromAny(barOrName); if not bar or not bar.BarSave then return false; end; if InCombatLockdown and InCombatLockdown() then BF_Print("Cannot reset dual-spec buttons during combat.",1,0.2,0.2); return false; end; bar.BarSave.DualSpecButtonMode=nil; bar.BarSave.DualSpecButtons=nil; bar.BarSave.DualSpecLastAppliedSpec=nil; BF_Print("Reset dual-spec button snapshots for '"..A690_BarLabel(bar).."'.",0.7,1,0.2); return true; end
    function Util.SyncDualSpecButtonSnapshots(reason) local spec=A690_CurrentSpec(); if not spec then return 0; end; local n=0; for i=1,#(Util.ActiveBars or {}) do local bar=Util.ActiveBars[i]; if bar and bar.BarSave and bar.BarSave.DualSpecButtonMode=="buttons" then A690_CaptureBarActions(bar,spec); bar.BarSave.DualSpecLastAppliedSpec=spec; n=n+1; end end; return n; end
    function Util.ApplyDualSpecButtons(force, reason, deferRefresh)
        if InCombatLockdown and InCombatLockdown() then A690_PendingOutOfCombatButtons = true; return false; end
        local spec = A690_CurrentSpec();
        if not spec then return false; end
        local changed = 0;
        for i = 1, #(Util.ActiveBars or {}) do
            local bar = Util.ActiveBars[i];
            local save = bar and bar.BarSave;
            if save and save.DualSpecButtonMode == "buttons" and
                (force or bar.BFDualSpecButtonsSave ~= save or bar.BFDualSpecButtonsSpec ~= spec) then
                local prev = tonumber(save.DualSpecLastAppliedSpec);
                if not (bar.BFDualSpecCapturedSpec == spec and bar.BFDualSpecCapturedSave == save) and (prev == 1 or prev == 2) then A690_CaptureBarActions(bar, prev); end
                if type(save.DualSpecButtons) ~= "table" then save.DualSpecButtons = {}; end
                if type(save.DualSpecButtons[spec]) ~= "table" then A690_CaptureBarActions(bar, spec); end
                if A690_ApplyActionSnapshotToBar(bar, spec) then changed = changed + 1; end
            end
        end
        A690_PendingOutOfCombatButtons = false;
        if changed > 0 and not deferRefresh and Util.RefreshLiveButtonVisuals then Util.RefreshLiveButtonVisuals(true, true); end
        if force then BF_Print("Applied dual-spec buttons for Spec "..spec.." to "..changed.." bar(s).", 0.7, 1, 0.2); end
        return changed > 0;
    end
    function Util.DualSpecButtonsReport() local total=0; for i=1,#(Util.ActiveBars or {}) do local bar=Util.ActiveBars[i]; local save=bar and bar.BarSave; if save and save.DualSpecButtonMode=="buttons" then total=total+1; local s1=type(save.DualSpecButtons)=="table" and type(save.DualSpecButtons[1])=="table" and #save.DualSpecButtons[1] or 0; local s2=type(save.DualSpecButtons)=="table" and type(save.DualSpecButtons[2])=="table" and #save.DualSpecButtons[2] or 0; BF_Print("Dual Spec buttons: "..A690_BarLabel(bar).." | Spec 1 slots="..s1.." | Spec 2 slots="..s2,0.82,0.82,0.82); end end; BF_Print("Dual Spec button-content bars: "..total..".",0.7,1,0.2); return total; end

    function Util.GetDualSpecLayoutMode(barOrName) local b=A690_BarFromAny(barOrName); return (b and b.BarSave and b.BarSave.DualSpecLayoutMode=="layout") and "layout" or "shared"; end
    function Util.SetDualSpecLayoutMode(barOrName, mode)
        local bar=A690_BarFromAny(barOrName); if not bar or not bar.BarSave then BF_Print("Select a ButtonForge bar first.",1,0.2,0.2); return false; end
        if InCombatLockdown and InCombatLockdown() then BF_Print("Cannot change dual-spec layout mode during combat.",1,0.2,0.2); return false; end
        if mode=="layout" or mode=="Different layout per spec" then
            bar.BFDualSpecLayoutSpec=nil; bar.BarSave.DualSpecLayoutMode="layout"; A690_EnsureLayoutStorage(bar.BarSave);
            if type(bar.BarSave.DualSpecLayouts[1]) ~= "table" then A690_CaptureBarLayout(bar,1); end
            if type(bar.BarSave.DualSpecLayouts[2]) ~= "table" then A690_CaptureBarLayout(bar,2); end
            local spec=A690_CurrentSpec(); if spec then bar.BarSave.DualSpecLastAppliedLayoutSpec=spec; end
            A690_CaptureSharedButtonsIfNeeded(bar.BarSave);
            BF_Print("Dual Spec layout enabled for '"..A690_BarLabel(bar).."'.",0.7,1,0.2);
        else
            local spec=A690_CurrentSpec(); if spec then A690_CaptureBarLayout(bar,spec); end
            bar.BarSave.DualSpecLayoutMode=nil;
            BF_Print("Dual Spec layout disabled for '"..A690_BarLabel(bar).."'. Snapshots kept; Reset deletes them.",0.82,0.82,0.82);
        end
        return true;
    end
    function Util.CopyCurrentLayoutToDualSpec(barOrName, spec) local bar=A690_BarFromAny(barOrName); spec=tonumber(spec); if not bar or not bar.BarSave then BF_Print("Select a ButtonForge bar first.",1,0.2,0.2); return false; end; if spec~=1 and spec~=2 then return false; end; if InCombatLockdown and InCombatLockdown() then BF_Print("Cannot copy dual-spec layout during combat.",1,0.2,0.2); return false; end; bar.BarSave.DualSpecLayoutMode="layout"; local ok=A690_CaptureBarLayout(bar,spec); if ok then BF_Print("Copied current layout from '"..A690_BarLabel(bar).."' to Spec "..spec..".",0.7,1,0.2); end; return ok; end
    function Util.CopyDualSpecLayout(barOrName, fromSpec, toSpec) local bar=A690_BarFromAny(barOrName); fromSpec=tonumber(fromSpec); toSpec=tonumber(toSpec); if not bar or not bar.BarSave then return false; end; if (fromSpec~=1 and fromSpec~=2) or (toSpec~=1 and toSpec~=2) then return false; end; if InCombatLockdown and InCombatLockdown() then BF_Print("Cannot copy dual-spec layout during combat.",1,0.2,0.2); return false; end; bar.BarSave.DualSpecLayoutMode="layout"; local src=A690_NormalizeLayoutSnapshot(bar,fromSpec); A690_EnsureLayoutStorage(bar.BarSave)[toSpec]=BF_DeepCopy(src); bar.BFDualSpecLayoutSpec=nil; BF_Print("Copied '"..A690_BarLabel(bar).."' Spec "..fromSpec.." layout to Spec "..toSpec..".",0.7,1,0.2); return true; end
    function Util.ResetDualSpecLayout(barOrName) local bar=A690_BarFromAny(barOrName); if not bar or not bar.BarSave then return false; end; if InCombatLockdown and InCombatLockdown() then BF_Print("Cannot reset dual-spec layout during combat.",1,0.2,0.2); return false; end; bar.BarSave.DualSpecLayoutMode=nil; bar.BarSave.DualSpecLayouts=nil; bar.BarSave.DualSpecLastAppliedLayoutSpec=nil; bar.BarSave.DualSpecSharedButtons=nil; BF_Print("Reset dual-spec layout snapshots for '"..A690_BarLabel(bar).."'.",0.7,1,0.2); return true; end
    function Util.SyncDualSpecLayoutSnapshots(reason) local spec=A690_CurrentSpec(); if not spec then return 0; end; local n=0; for i=1,#(Util.ActiveBars or {}) do local bar=Util.ActiveBars[i]; if bar and bar.BarSave and bar.BarSave.DualSpecLayoutMode=="layout" then A690_CaptureBarLayout(bar,spec); bar.BarSave.DualSpecLastAppliedLayoutSpec=spec; n=n+1; end end; return n; end
    function Util.ApplyDualSpecLayouts(force, reason, deferRefresh)
        if InCombatLockdown and InCombatLockdown() then A690_PendingOutOfCombatLayouts = true; return false; end
        local spec = A690_CurrentSpec();
        if not spec then return false; end
        local changed = 0;
        for i = 1, #(Util.ActiveBars or {}) do
            local bar = Util.ActiveBars[i];
            local save = bar and bar.BarSave;
            if save and save.DualSpecLayoutMode == "layout" and
                (force or bar.BFDualSpecLayoutSave ~= save or bar.BFDualSpecLayoutSpec ~= spec) then
                local prev = tonumber(save.DualSpecLastAppliedLayoutSpec);
                if prev == 1 or prev == 2 then A690_CaptureBarLayout(bar, prev); end
                if type(save.DualSpecLayouts) ~= "table" then save.DualSpecLayouts = {}; end
                if type(save.DualSpecLayouts[spec]) ~= "table" then A690_CaptureBarLayout(bar, spec); end
                if A690_ApplyLayoutToBar(bar, save.DualSpecLayouts[spec], spec) then changed = changed + 1; end
            end
        end
        A690_PendingOutOfCombatLayouts = false;
        if changed > 0 and not deferRefresh and Util.RefreshLiveButtonVisuals then Util.RefreshLiveButtonVisuals(true, true); end
        if force then BF_Print("Applied dual-spec layouts for Spec "..spec.." to "..changed.." bar(s).", 0.7, 1, 0.2); end
        return changed > 0;
    end
    function Util.DualSpecLayoutReport() local total=0; for i=1,#(Util.ActiveBars or {}) do local bar=Util.ActiveBars[i]; local save=bar and bar.BarSave; if save and save.DualSpecLayoutMode=="layout" then total=total+1; local s1=type(save.DualSpecLayouts)=="table" and type(save.DualSpecLayouts[1])=="table" and "yes" or "no"; local s2=type(save.DualSpecLayouts)=="table" and type(save.DualSpecLayouts[2])=="table" and "yes" or "no"; BF_Print("Dual Spec layout: "..A690_BarLabel(bar).." | Spec 1="..s1.." | Spec 2="..s2,0.82,0.82,0.82); end end; BF_Print("Dual Spec layout bars: "..total..".",0.7,1,0.2); return total; end

    A690_EventFrame:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED");
    A690_EventFrame:RegisterEvent("PLAYER_ENTERING_WORLD");
    A690_EventFrame:RegisterEvent("PLAYER_REGEN_ENABLED");
    A690_EventFrame:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_REGEN_ENABLED" then
            if A690_PendingOutOfCombatLayouts or A690_PendingOutOfCombatButtons then A690_ScheduleApply("combat ended"); end
        elseif event == "ACTIVE_TALENT_GROUP_CHANGED" then
            A690_ScheduleApply("spec change");
        elseif event == "PLAYER_ENTERING_WORLD" then
            A690_ScheduleApply("login");
        end
    end);
    if Util.RegisterCallback then Util.RegisterCallback(function(_, event) if event == "INITIALISED" then A690_ScheduleApply("initialised"); end end, nil); end

    function Util.ExportSetupReport()
        local settings = A44_Settings();
        local lines = {};
        table.insert(lines, "ButtonForge Setup Report");
        table.insert(lines, "Character: "..tostring(UnitName("player") or "?").." - "..tostring(GetRealmName() or "?"));
        table.insert(lines, "Generated: "..tostring(date("%c")));
        local profileCount = 0;
        for _ in pairs(ButtonForgeGlobalProfiles or {}) do profileCount = profileCount + 1; end
        table.insert(lines, "Profiles: "..tostring(profileCount));
        if ButtonForgeGlobalProfiles then
            for key, profile in pairs(ButtonForgeGlobalProfiles) do
                table.insert(lines, "  - "..tostring(profile.Name or key).." | bars="..tostring(type(profile.Bars)=="table" and #profile.Bars or 0)..(profile.Date and (" | "..tostring(profile.Date)) or ""));
            end
        end
        table.insert(lines, "Current bars: "..tostring(#(Util.ActiveBars or {})));
        local groupSeen = {};
        for i = 1, #(Util.ActiveBars or {}) do
            local bar = Util.ActiveBars[i];
            local save = bar and bar.BarSave or {};
            local buttons = save.Buttons or {};
            local filled = 0;
            for b = 1, #buttons do if buttons[b] and buttons[b].Mode then filled = filled + 1; end end
            local line = "  - "..A44_BarName(bar, i).." | "..tostring(save.Rows or "?").."x"..tostring(save.Cols or "?").." | buttons="..tostring(filled).."/"..tostring(#buttons);
            if save.StanceGroup then
                line = line.." | group="..tostring(save.StanceGroup).." page="..tostring(save.StancePage).." mode="..tostring(save.StanceMode or BF_GetStoredStanceMode(save.StanceGroup) or "?");
                groupSeen[string.upper(tostring(save.StanceGroup))] = save.StanceGroup;
            end
            if save.BonusBar then line = line.." | bonusbar"; end
            table.insert(lines, line);
        end
        table.insert(lines, "Stance groups:");
        local anyGroup = false;
        for key, group in pairs(groupSeen) do
            anyGroup = true;
            table.insert(lines, "  - "..tostring(group).." | mode="..tostring(BF_GetStoredStanceMode(group) or "unknown").." | locked="..tostring(BF_IsStanceGroupModeLocked(group)));
        end
        if not anyGroup then table.insert(lines, "  none"); end
        local keyReport, conflicts = Util.BuildKeybindReport();
        table.insert(lines, "Keybind unsafe conflicts: "..tostring(conflicts or 0));
        settings.LastSetupReport = table.concat(lines, "\n");
        BF_Print("Setup report saved to ButtonForgeGlobalSettings.LastSetupReport.", 0.7, 1, 0.2);
        for _, line in ipairs(lines) do BF_Print(line, 0.82, 0.82, 0.82); end
        return settings.LastSetupReport;
    end


    -- Alpha47: portable Import/Export strings.
    local A47_B64_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    local A47_B64_LOOKUP = nil;

    local function A47_Base64Encode(data)
        data = tostring(data or "");
        local out = {};
        local i = 1;
        while i <= string.len(data) do
            local a = string.byte(data, i) or 0;
            local b = string.byte(data, i + 1) or 0;
            local c = string.byte(data, i + 2) or 0;
            local n = a * 65536 + b * 256 + c;
            local c1 = math.floor(n / 262144) % 64;
            local c2 = math.floor(n / 4096) % 64;
            local c3 = math.floor(n / 64) % 64;
            local c4 = n % 64;
            table.insert(out, string.sub(A47_B64_CHARS, c1 + 1, c1 + 1));
            table.insert(out, string.sub(A47_B64_CHARS, c2 + 1, c2 + 1));
            if i + 1 <= string.len(data) then table.insert(out, string.sub(A47_B64_CHARS, c3 + 1, c3 + 1)); else table.insert(out, "="); end
            if i + 2 <= string.len(data) then table.insert(out, string.sub(A47_B64_CHARS, c4 + 1, c4 + 1)); else table.insert(out, "="); end
            i = i + 3;
        end
        return table.concat(out);
    end

    local function A47_Base64Decode(data)
        data = tostring(data or "");
        data = string.gsub(data, "%s+", "");
        if not A47_B64_LOOKUP then
            A47_B64_LOOKUP = {};
            for i = 1, string.len(A47_B64_CHARS) do
                A47_B64_LOOKUP[string.sub(A47_B64_CHARS, i, i)] = i - 1;
            end
        end
        local out = {};
        local i = 1;
        while i <= string.len(data) do
            local s1 = string.sub(data, i, i);
            local s2 = string.sub(data, i + 1, i + 1);
            local s3 = string.sub(data, i + 2, i + 2);
            local s4 = string.sub(data, i + 3, i + 3);
            local c1 = A47_B64_LOOKUP[s1];
            local c2 = A47_B64_LOOKUP[s2];
            if c1 == nil or c2 == nil then return nil, "bad base64"; end
            local c3 = (s3 ~= "=") and A47_B64_LOOKUP[s3] or 0;
            local c4 = (s4 ~= "=") and A47_B64_LOOKUP[s4] or 0;
            local n = c1 * 262144 + c2 * 4096 + c3 * 64 + c4;
            local a = math.floor(n / 65536) % 256;
            local b = math.floor(n / 256) % 256;
            local c = n % 256;
            table.insert(out, string.char(a));
            if s3 ~= "=" then table.insert(out, string.char(b)); end
            if s4 ~= "=" then table.insert(out, string.char(c)); end
            i = i + 4;
        end
        return table.concat(out);
    end

    local function A47_SortKeys(t)
        local keys = {};
        for k in pairs(t) do table.insert(keys, k); end
        table.sort(keys, function(a, b)
            local ta, tb = type(a), type(b);
            if ta == tb then return tostring(a) < tostring(b); end
            return ta < tb;
        end);
        return keys;
    end

    local function A47_Serialize(v, depth)
        depth = (depth or 0) + 1;
        if depth > 80 then return "nil"; end
        local tv = type(v);
        if tv == "nil" then return "nil"; end
        if tv == "number" then return tostring(v); end
        if tv == "boolean" then return v and "true" or "false"; end
        if tv == "string" then return string.format("%q", v); end
        if tv ~= "table" then return "nil"; end
        local out = {"{"};
        local keys = A47_SortKeys(v);
        for i = 1, #keys do
            local k = keys[i];
            local val = v[k];
            if type(val) ~= "function" and type(val) ~= "userdata" and type(val) ~= "thread" then
                table.insert(out, "[");
                table.insert(out, A47_Serialize(k, depth));
                table.insert(out, "]=");
                table.insert(out, A47_Serialize(val, depth));
                table.insert(out, ",");
            end
        end
        table.insert(out, "}");
        return table.concat(out);
    end

    local function A47_LoadSerializedTable(serialized)
        if not Util.ParseSerializedTable then return nil, "Data parser is not loaded."; end
        return Util.ParseSerializedTable(serialized);
    end

    local function A47_DecodeExportString(exportString)
        exportString = tostring(exportString or "");
        exportString = string.gsub(exportString, "^%s+", "");
        exportString = string.gsub(exportString, "%s+$", "");
        local prefix = "BFWOTLK:1:";
        if string.sub(exportString, 1, string.len(prefix)) ~= prefix then
            return nil, "Not a ButtonForge WotLK export string.";
        end
        if #exportString > (Util.MaxSerializedBytes or 8388608) * 4 / 3 + 1024 then return nil, "Export string is too large."; end
        local encoded = string.sub(exportString, string.len(prefix) + 1);
        local decoded, err = A47_Base64Decode(encoded);
        if not decoded then return nil, err; end
        local package, loadErr = A47_LoadSerializedTable(decoded);
        if not package then return nil, loadErr; end
        if package.Magic ~= "ButtonForgeWotLK" then return nil, "Wrong export magic."; end
        if type(package.Data) ~= "table" then return nil, "Invalid export data."; end
        local function validBars(bars)
            if bars == nil then return true; end
            if type(bars) ~= "table" then return false; end
            for _, bar in pairs(bars) do
                if type(bar) ~= "table" or (bar.Buttons ~= nil and type(bar.Buttons) ~= "table") then return false; end
            end
            return true;
        end
        if not validBars(package.Data.Bars) then return nil, "Invalid exported bar list."; end
        if package.Data.Profiles ~= nil then
            if type(package.Data.Profiles) ~= "table" then return nil, "Invalid exported profiles."; end
            for _, profile in pairs(package.Data.Profiles) do
                if type(profile) ~= "table" or not validBars(profile.Bars) then return nil, "Invalid exported profile."; end
                if profile.SubProfiles ~= nil then
                    if type(profile.SubProfiles) ~= "table" then return nil, "Invalid exported subprofiles."; end
                    for _, sub in pairs(profile.SubProfiles) do
                        if type(sub) ~= "table" or not validBars(sub.Bars) then return nil, "Invalid exported subprofile."; end
                    end
                end
            end
        end
        return package;
    end

    local function A47_TemplateBars(bars)
        local out = {};
        if type(bars) ~= "table" then return out; end
        for i = 1, #bars do
            local save = bars[i];
            if type(save) == "table" then
                local copy;
                if BF_MakeBarCopy then copy = BF_MakeBarCopy(save, save["Label"], true, nil); else copy = BF_DeepCopy(save); copy["Buttons"] = {}; end
                table.insert(out, copy);
            end
        end
        return out;
    end

    local function A47_CountFilledButtons(bars)
        local count = 0;
        if type(bars) ~= "table" then return 0; end
        for i = 1, #bars do
            local buttons = bars[i] and bars[i].Buttons;
            if type(buttons) == "table" then
                for b = 1, #buttons do if type(buttons[b]) == "table" and buttons[b].Mode then count = count + 1; end end
            end
        end
        return count;
    end

    local function A47_FindCurrentBarSave(name)
        if BF_FindActiveBarByName then
            local bar = BF_FindActiveBarByName(name);
            if bar and bar.BarSave then return bar.BarSave; end
        end
        if Util.ActiveBars then
            local upper = string.upper(tostring(name or ""));
            for i = 1, #Util.ActiveBars do
                local bar = Util.ActiveBars[i];
                local label = bar and bar.BarSave and bar.BarSave.Label;
                if label and string.upper(tostring(label)) == upper then return bar.BarSave; end
                if upper == string.upper("#"..tostring(i)) then return bar and bar.BarSave; end
            end
        end
        return nil;
    end

    local function A47_FindStanceGroupBars(group)
        local bars = {};
        if not group or group == "" or not ButtonForgeSave or type(ButtonForgeSave.Bars) ~= "table" then return bars; end
        for i = 1, #ButtonForgeSave.Bars do
            local save = ButtonForgeSave.Bars[i];
            if type(save) == "table" and save.StanceGroup == group then table.insert(bars, BF_DeepCopy(save)); end
        end
        table.sort(bars, function(a, b)
            local ai = tonumber(a.StancePageIndex or 9999) or 9999;
            local bi = tonumber(b.StancePageIndex or 9999) or 9999;
            if ai == bi then return tostring(a.Label or "") < tostring(b.Label or ""); end
            return ai < bi;
        end);
        return bars;
    end

    local function A47_ProfileBars(profileName)
        local key = profileName and string.upper(tostring(profileName));
        local profile = key and ButtonForgeGlobalProfiles and ButtonForgeGlobalProfiles[key];
        if profile and type(profile.Bars) == "table" then return profile.Bars, profile; end
        return nil, nil;
    end


    function A47_SubProfileRecord(parentName, subName)
        local key = parentName and string.upper(tostring(parentName));
        local parent = key and ButtonForgeGlobalProfiles and ButtonForgeGlobalProfiles[key];
        local subKey = subName and string.upper(tostring(subName));
        local sub = parent and parent.SubProfiles and subKey and parent.SubProfiles[subKey];
        if type(sub) == "table" and type(sub.Bars) == "table" then return sub.Bars, sub, parent; end
        return nil, nil, parent;
    end

    local function A47_CopyExportableSettings()
        local src = ButtonForgeGlobalSettings or {};
        local copy = BF_DeepCopy(src);
        -- These fields can contain huge strings/reports or old snapshots. Do not
        -- recursively pack old exports into new exports.
        copy.LastExportString = nil;
        copy.LastExportSummary = nil;
        copy.LastImportPreview = nil;
        copy.LastSetupReport = nil;
        copy.LastKeybindReport = nil;
        copy.RestorePoints = nil;
        return copy;
    end

    local function A47_BuildProfileFromBars(name, bars, sourceLabel)
        return {
            Name = name,
            Date = date("%c"),
            Realm = GetRealmName(),
            Char = UnitName("player"),
            Source = sourceLabel or "ButtonForge import string",
            Bars = BF_DeepCopy(bars or {}),
        };
    end

    local function A47_UniqueProfileName(base)
        ButtonForgeGlobalProfiles = ButtonForgeGlobalProfiles or {};
        base = tostring(base or "Imported");
        if base == "" then base = "Imported"; end
        local name = base;
        local i = 2;
        while ButtonForgeGlobalProfiles[string.upper(name)] do
            name = base.." "..tostring(i);
            i = i + 1;
        end
        return name;
    end

    local function A47_BarsFromPackage(package)
        if type(package) ~= "table" then return {}; end
        local data = package.Data or {};
        if package.Type == "Current layout" or package.Type == "Selected profile" or package.Type == "Selected subprofile" then
            return BF_DeepCopy(data.Bars or {});
        elseif package.Type == "Selected bar" then
            return data.Bar and { BF_DeepCopy(data.Bar) } or {};
        elseif package.Type == "Stance group" then
            return BF_DeepCopy(data.Bars or {});
        elseif package.Type == "Everything" then
            return BF_DeepCopy(data.CurrentBars or {});
        end
        return {};
    end

    local function A47_MakeExportPackage(exportType, mode, opts)
        opts = opts or {};
        exportType = tostring(exportType or "Current layout");
        mode = tostring(mode or "Full");
        local templateOnly = BF_IsTemplateFlag(mode) or string.lower(mode) == "template only";
        local data = {};
        local label = exportType;
        if exportType == "Current layout" then
            local bars = BF_DeepCopy(ButtonForgeSave and ButtonForgeSave.Bars or {});
            data.Bars = templateOnly and A47_TemplateBars(bars) or bars;
            label = "Current layout";
        elseif exportType == "Selected profile" then
            local bars, profile = A47_ProfileBars(opts.profile);
            if not bars then return nil, "Profile not found."; end
            data.ProfileName = profile.Name or opts.profile;
            data.Bars = templateOnly and A47_TemplateBars(bars) or BF_DeepCopy(bars);
            label = "Profile: "..tostring(data.ProfileName);
        elseif exportType == "Selected subprofile" then
            local bars, sub, parent = A47_SubProfileRecord(opts.profile, opts.subprofile);
            if not bars then return nil, "Subprofile not found."; end
            data.ProfileName = parent and (parent.Name or opts.profile) or opts.profile;
            data.SubProfileName = sub.Name or opts.subprofile;
            data.Bars = templateOnly and A47_TemplateBars(bars) or BF_DeepCopy(bars);
            if not templateOnly then
                data.SubProfile = BF_DeepCopy(sub);
                if data.SubProfile then data.SubProfile.SubProfiles = nil; end
            end
            label = "Subprofile: "..tostring(data.ProfileName).." > "..tostring(data.SubProfileName);
        elseif exportType == "Selected bar" then
            local save = A47_FindCurrentBarSave(opts.bar);
            if not save then return nil, "Bar not found."; end
            data.BarName = save.Label or opts.bar;
            data.Bar = templateOnly and (BF_MakeBarCopy and BF_MakeBarCopy(save, save.Label, true, nil) or BF_DeepCopy(save)) or BF_DeepCopy(save);
            if templateOnly and data.Bar then data.Bar.Buttons = data.Bar.Buttons or {}; end
            label = "Bar: "..tostring(data.BarName);
        elseif exportType == "Stance group" then
            local bars = A47_FindStanceGroupBars(opts.group);
            if #bars == 0 then return nil, "Stance group not found."; end
            data.Group = opts.group;
            data.Bars = templateOnly and A47_TemplateBars(bars) or bars;
            label = "Stance group: "..tostring(opts.group);
        elseif exportType == "All profiles" then
            local profiles = BF_DeepCopy(ButtonForgeGlobalProfiles or {});
            if templateOnly then
                for key, profile in pairs(profiles) do
                    if type(profile) == "table" then
                        if type(profile.Bars) == "table" then profile.Bars = A47_TemplateBars(profile.Bars); end
                        profile.SubProfiles = nil;
                    end
                end
            end
            data.Profiles = profiles;
            label = "All profiles";
        elseif exportType == "Everything" then
            local bars = BF_DeepCopy(ButtonForgeSave and ButtonForgeSave.Bars or {});
            local profiles = BF_DeepCopy(ButtonForgeGlobalProfiles or {});
            if templateOnly then
                bars = A47_TemplateBars(bars);
                for key, profile in pairs(profiles) do
                    if type(profile) == "table" then
                        if type(profile.Bars) == "table" then profile.Bars = A47_TemplateBars(profile.Bars); end
                        profile.SubProfiles = nil;
                    end
                end
            end
            data.CurrentBars = bars;
            data.Profiles = profiles;
            data.Settings = A47_CopyExportableSettings();
            label = "Everything";
        else
            return nil, "Unsupported export type.";
        end
        return {
            Magic = "ButtonForgeWotLK",
            Version = 1,
            Build = "alpha47",
            Type = exportType,
            Mode = templateOnly and "Template only" or "Full",
            Label = label,
            Date = date("%c"),
            Char = UnitName("player"),
            Realm = GetRealmName(),
            Data = data,
        };
    end

    local function A47_PackageSummary(package)
        if type(package) ~= "table" then return "No import package."; end
        local bars = A47_BarsFromPackage(package);
        local profileCount = 0;
        local subProfileLabel = "";
        if package.Data and type(package.Data.Profiles) == "table" then for _ in pairs(package.Data.Profiles) do profileCount = profileCount + 1; end end
        if package.Type == "Selected subprofile" and package.Data then subProfileLabel = "  |  Subprofile: "..tostring(package.Data.ProfileName or "?").." > "..tostring(package.Data.SubProfileName or "?"); end
        local lines = {};
        table.insert(lines, "Type: "..tostring(package.Type or "?"));
        table.insert(lines, "Mode: "..tostring(package.Mode or "?"));
        table.insert(lines, "Label: "..tostring(package.Label or "?"));
        table.insert(lines, "From: "..tostring(package.Char or "?").." - "..tostring(package.Realm or "?"));
        table.insert(lines, "Date: "..tostring(package.Date or "?"));
        table.insert(lines, "Bars: "..tostring(#bars).."  |  Filled buttons: "..tostring(A47_CountFilledButtons(bars)).."  |  Profiles: "..tostring(profileCount)..subProfileLabel);
        return table.concat(lines, "\n");
    end

    function Util.GenerateExportString(exportType, mode, opts)
        if Util.SyncDualSpecLayoutSnapshots then Util.SyncDualSpecLayoutSnapshots("export"); end
        if Util.SyncDualSpecButtonSnapshots then Util.SyncDualSpecButtonSnapshots("export"); end
        local package, err = A47_MakeExportPackage(exportType, mode, opts or {});
        if not package then BF_Print("Export failed: "..tostring(err), 1, 0.2, 0.2); return nil, err; end
        local serialized = A47_Serialize(package);
        local encoded = "BFWOTLK:1:"..A47_Base64Encode(serialized);
        ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
        ButtonForgeGlobalSettings.LastExportString = encoded;
        ButtonForgeGlobalSettings.LastExportSummary = A47_PackageSummary(package);
        BF_Print("Generated ButtonForge export string: "..tostring(package.Label or exportType).." ("..tostring(string.len(encoded)).." chars).", 0.7, 1, 0.2);
        return encoded, ButtonForgeGlobalSettings.LastExportSummary;
    end

    function Util.PreviewExportString(exportString)
        local package, err = A47_DecodeExportString(exportString);
        if not package then BF_Print("Import preview failed: "..tostring(err), 1, 0.2, 0.2); return nil, err; end
        local summary = A47_PackageSummary(package);
        ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
        ButtonForgeGlobalSettings.LastImportPreview = summary;
        for line in string.gmatch(summary, "[^\n]+") do BF_Print(line, 0.82, 0.82, 0.82); end
        return summary, package;
    end

    local function A47_ImportProfilesFromPackage(package, replace)
        if not package or not package.Data or type(package.Data.Profiles) ~= "table" then return 0; end
        ButtonForgeGlobalProfiles = ButtonForgeGlobalProfiles or {};
        if replace then ButtonForgeGlobalProfiles = {}; end
        local imported = 0;
        for key, profile in pairs(package.Data.Profiles) do
            if type(profile) == "table" then
                local name = profile.Name or key or "Imported";
                if ButtonForgeGlobalProfiles[string.upper(name)] then name = A47_UniqueProfileName(name); end
                profile.Name = name;
                ButtonForgeGlobalProfiles[string.upper(name)] = BF_DeepCopy(profile);
                imported = imported + 1;
            end
        end
        return imported;
    end

    function Util.ImportExportString(exportString, action, importName, opts)
        if InCombatLockdown and InCombatLockdown() then
            BF_Print("Cannot import ButtonForge export strings during combat.", 1, 0.2, 0.2);
            return false;
        end
        local package, err = A47_DecodeExportString(exportString);
        if not package then BF_Print("Import failed: "..tostring(err), 1, 0.2, 0.2); return false; end
        action = string.lower(tostring(action or "profile"));
        local bars = A47_BarsFromPackage(package);
        if action ~= "profiles" and #bars == 0 and package.Type ~= "All profiles" then
            BF_Print("Import failed: export contains no bars for this action.", 1, 0.2, 0.2);
            return false;
        end
        A44_MakeBackup("export string import");
        ButtonForgeGlobalProfiles = ButtonForgeGlobalProfiles or {};
        if action == "profile" or action == "newprofile" then
            local name = A47_UniqueProfileName(importName or package.Label or "Imported");
            local profile = A47_BuildProfileFromBars(name, bars, package.Label);
            ButtonForgeGlobalProfiles[string.upper(name)] = profile;
            BF_Print("Imported export string as profile '"..name.."'.", 0.7, 1, 0.2);
            if package.Type == "All profiles" or package.Type == "Everything" then
                local count = A47_ImportProfilesFromPackage(package, false);
                if count > 0 then BF_Print("Also imported "..tostring(count).." saved profile(s) from the string.", 0.7, 1, 0.2); end
            end
            return true;
        elseif action == "subprofile" or action == "importassubprofile" then
            local requestedName = importName;
            local parentName = (opts and opts.parentProfile) or (package.Data and package.Data.ProfileName) or "Imported";
            local parentKey = string.upper(tostring(parentName));
            local parent = ButtonForgeGlobalProfiles[parentKey];
            if type(parent) ~= "table" then
                parentName = A47_UniqueProfileName(parentName);
                parent = A47_BuildProfileFromBars(parentName, {}, "Imported subprofile parent");
                ButtonForgeGlobalProfiles[string.upper(parentName)] = parent;
            end
            local subName = requestedName and tostring(requestedName) ~= "" and tostring(requestedName) or (package.Data and package.Data.SubProfileName) or package.Label or "Imported subprofile";
            local subKey = string.upper(subName);
            parent.SubProfiles = type(parent.SubProfiles) == "table" and parent.SubProfiles or {};
            if parent.SubProfiles[subKey] then
                local base = subName; local i = 2;
                while parent.SubProfiles[string.upper(subName)] do subName = base.." "..tostring(i); i = i + 1; end
                subKey = string.upper(subName);
            end
            local sub = package.Data and type(package.Data.SubProfile) == "table" and BF_DeepCopy(package.Data.SubProfile) or A47_BuildProfileFromBars(subName, bars, package.Label);
            sub.Name = subName; sub.ParentProfile = parent.Name or parentName; sub.Date = date("%c"); sub.Char = UnitName("player"); sub.Realm = GetRealmName(); sub.SubProfiles = nil;
            parent.SubProfiles[subKey] = sub;
            BF_Print("Imported export string as subprofile '"..tostring(parent.Name or parentName).." > "..tostring(subName).."'.", 0.7, 1, 0.2);
            return true;
        elseif action == "merge" then
            local newBars = BF_DeepCopy(ButtonForgeSave and ButtonForgeSave.Bars or {});
            for i = 1, #bars do
                local save = BF_DeepCopy(bars[i]);
                BF_SetBarSaveInList(newBars, save, save.Label);
            end
            if package.Type == "All profiles" or package.Type == "Everything" then A47_ImportProfilesFromPackage(package, false); end
            if BF_RebuildBarsFromSave(newBars) then BF_Print("Merged "..tostring(#bars).." imported bar(s) into the current layout.", 0.7, 1, 0.2); return true; end
            return false;
        elseif action == "replace" then
            if package.Type == "All profiles" then
                local count = A47_ImportProfilesFromPackage(package, false);
                BF_Print("Imported "..tostring(count).." profile(s). This string did not include a current layout to replace.", 0.7, 1, 0.2);
                return true;
            end
            if package.Type == "Everything" then
                A47_ImportProfilesFromPackage(package, true);
                if package.Data and type(package.Data.Settings) == "table" then ButtonForgeGlobalSettings = BF_DeepCopy(package.Data.Settings); end
            end
            if BF_RebuildBarsFromSave(bars) then BF_Print("Replaced current layout with "..tostring(#bars).." imported bar(s).", 0.7, 1, 0.2); return true; end
            return false;
        elseif action == "profiles" then
            local count = A47_ImportProfilesFromPackage(package, false);
            BF_Print("Imported "..tostring(count).." profile(s) from export string.", 0.7, 1, 0.2);
            return true;
        end
        BF_Print("Unknown import action: "..tostring(action), 1, 0.2, 0.2);
        return false;
    end

    local oldSlash = ButtonForge_BufoSlashHandler;
    ButtonForge_BufoSlashHandler = function(msg, editbox)
        local raw = string.lower(BF_Trim(msg or ""));
        if raw == "keybindreport" or raw == "-keybindreport" then return Util.KeybindReport(); end
        if raw == "setupreport" or raw == "-setupreport" or raw == "exportsetup" or raw == "-exportsetup" then return Util.ExportSetupReport(); end
        if raw == "clearunsafeconflicts" or raw == "-clearunsafeconflicts" then return Util.ClearUnsafeKeybindConflicts(); end
        if raw == "keybindgui" or raw == "-keybindgui" or raw == "bfkeybindgui" or raw == "-bfkeybindgui" or raw == "bindgui" or raw == "-bindgui" then if ButtonForge_KeybindGUI_Show then return ButtonForge_KeybindGUI_Show(); else BF_Print("ButtonForge Keybind GUI is not loaded yet.", 1, 0.2, 0.2); return; end end
        if raw == "autorecovery" or raw == "-autorecovery" or raw == "emergencyprofile" or raw == "-emergencyprofile" then return Util.CreateEmergencyRecoveryProfile(true, "Manual emergency recovery profile"); end
        if raw == "listkeybindprofiles" or raw == "-listkeybindprofiles" or raw == "bfkeybindprofiles" or raw == "-bfkeybindprofiles" then return Util.ListKeybindProfiles(); end
        if raw == "clearbfkeybinds" or raw == "-clearbfkeybinds" or raw == "clearcurrentkeybinds" or raw == "-clearcurrentkeybinds" then return Util.ClearCurrentKeybinds(); end
        if raw == "refreshframes" or raw == "-refreshframes" or raw == "refreshbuttons" or raw == "-refreshbuttons" or raw == "refreshvisuals" or raw == "-refreshvisuals" or raw == "rebuildframes" or raw == "-rebuildframes" then return Util.RefreshLiveButtonVisuals(); end
        if raw == "applydualspeckeybinds" or raw == "-applydualspeckeybinds" or raw == "applyspecbfkeys" or raw == "-applyspecbfkeys" then return Util.ApplyDualSpecKeybindProfile(true, "manual"); end
        if raw == "applydualspecbuttons" or raw == "-applydualspecbuttons" or raw == "applyspecbuttons" or raw == "-applyspecbuttons" then return Util.ApplyDualSpecButtons(true, "manual"); end
        if raw == "dualspecbuttonsreport" or raw == "-dualspecbuttonsreport" or raw == "specbuttonsreport" or raw == "-specbuttonsreport" then return Util.DualSpecButtonsReport(); end
        if raw == "applydualspeclayout" or raw == "-applydualspeclayout" or raw == "applyspeclayout" or raw == "-applyspeclayout" then return Util.ApplyDualSpecLayouts(true, "manual"); end
        if raw == "dualspeclayoutreport" or raw == "-dualspeclayoutreport" or raw == "speclayoutreport" or raw == "-speclayoutreport" then return Util.DualSpecLayoutReport(); end
        local flags = BF_ParseSlash(msg or "");
        if flags["-autobackup"] then
            local value = tostring(flags["-autobackup"] or "on");
            local enabled = not (value == "off" or value == "false" or value == "0" or value == "no");
            return Util.SetAutoBackupRiskyActions(enabled);
        end
        if flags["-dualspeckeybinds"] or flags["-dualspecbfkeybinds"] or flags["-autospeckeybinds"] then
            local rawValue = flags["-dualspeckeybinds"] or flags["-dualspecbfkeybinds"] or flags["-autospeckeybinds"];
            local cfg = Util.GetDualSpecKeybindSettings and Util.GetDualSpecKeybindSettings() or {};
            local v = BF_Toboolean(rawValue, cfg.Enabled and true or false);
            if v ~= nil then return Util.SetDualSpecKeybindEnabled(v); end
            BF_Print("Usage: /bufo -dualspeckeybinds on|off", 1, 0.5, 0.2); return;
        end
        if flags["-spec1keybindprofile"] or flags["-spec1bfkeys"] then return Util.SetDualSpecKeybindProfile(1, flags["-spec1keybindprofile"] or flags["-spec1bfkeys"]); end
        if flags["-spec2keybindprofile"] or flags["-spec2bfkeys"] then return Util.SetDualSpecKeybindProfile(2, flags["-spec2keybindprofile"] or flags["-spec2bfkeys"]); end
        if flags["-lockstancegroup"] then
            return Util.SetStanceGroupModeLock(flags["-lockstancegroup"], true, flags["-mode"] or flags["-stancepages"]);
        end
        if flags["-unlockstancegroup"] then
            return Util.SetStanceGroupModeLock(flags["-unlockstancegroup"], false, flags["-mode"]);
        end
        if oldSlash then return oldSlash(msg, editbox); end
    end
    SlashCmdList["BUFO"] = function(msg, editbox)
        if ButtonForge_BufoSlashHandler then return ButtonForge_BufoSlashHandler(msg, editbox); end
    end;
end
