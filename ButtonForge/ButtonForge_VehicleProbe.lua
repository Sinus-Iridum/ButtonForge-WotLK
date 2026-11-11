--[[
    ButtonForge Vehicle / Possess Probe for WotLK 3.3.5a
    v1.71.033: probe retained; saved-data nil guard added separately.
    Prioritizes explicit spell-control hints such as Mind Control over generic
    pet fallback classification, while keeping Eyes of the Beast / Eye of Kilrogg
    as pet-control and real vehicles as vehicle-control. This file does not
    hide, move, or replace Blizzard vehicle art.
]]

local Util = BFUtil or {};
local VP = {};
ButtonForgeVehiclePossessProbe = VP;

local VERSION = "1.71.036";
local MAX_ROOT_DEPTH = 4;
local MAX_TEXT_PER_ROOT = 30;
local MAX_BARS_PER_ROOT = 30;
local MAX_ACTION_LINES = 80;

local ROOT_FRAMES = {
    "VehicleMenuBar",
    "VehicleMenuBarArtFrame",
    "VehicleSeatIndicator",
    "MainMenuBarVehicleLeaveButton",
    "BonusActionBarFrame",
    "PossessBarFrame",
    "PetActionBarFrame",
    "MainMenuBar",
    "MainMenuBarArtFrame",
    "VehicleMenuBarActionButtonFrame",
    "VehicleMenuBarHealthBar",
    "VehicleMenuBarPowerBar",
    "VehicleMenuBarLeaveButton",
    "VehicleMenuBarPitchFrame",
    "VehicleMenuBarPitchFramePitchBar",
};

local DIRECT_RESOURCE_FRAMES = {
    "VehicleMenuBarHealthBar",
    "VehicleMenuBarPowerBar",
    "VehicleMenuBarPitchFramePitchBar",
    "VehicleSeatIndicator",
    "MainMenuBarVehicleLeaveButton",
};

-- v1.71.006: Diagnostic highlight is intentionally limited to high-value
-- frames. The old all-root highlight could paint dozens of blue boxes and
-- made the feature look like a broken UI instead of a visual probe helper.
local HIGHLIGHT_FRAMES = {
    "VehicleMenuBar",
    "VehicleMenuBarHealthBar",
    "VehicleMenuBarPowerBar",
    "VehicleMenuBarLeaveButton",
    "MainMenuBarVehicleLeaveButton",
    "VehicleSeatIndicator",
    "VehicleMenuBarActionButtonFrame",
    "BonusActionBarFrame",
    "PossessBarFrame",
};

for i = 1, 12 do table.insert(ROOT_FRAMES, "BonusActionButton"..i); end
for i = 1, 12 do table.insert(ROOT_FRAMES, "VehicleMenuBarActionButton"..i); end
for i = 1, 12 do table.insert(ROOT_FRAMES, "PossessButton"..i); end
for i = 1, 12 do table.insert(ROOT_FRAMES, "PetActionButton"..i); end

local ACTION_BUTTONS = {};
for i = 1, 12 do table.insert(ACTION_BUTTONS, "ActionButton"..i); end
for i = 1, 12 do table.insert(ACTION_BUTTONS, "BonusActionButton"..i); end
for i = 1, 12 do table.insert(ACTION_BUTTONS, "VehicleMenuBarActionButton"..i); end
for i = 1, 12 do table.insert(ACTION_BUTTONS, "PossessButton"..i); end
for i = 1, 12 do table.insert(ACTION_BUTTONS, "PetActionButton"..i); end

local POWER_NAMES = {
    [0] = "MANA",
    [1] = "RAGE",
    [2] = "FOCUS",
    [3] = "ENERGY",
    [4] = "HAPPINESS",
    [5] = "RUNES",
    [6] = "RUNIC_POWER",
};

local KEYWORDS = {
    "pyrite", "energy", "fuel", "heat", "ammo", "passenger", "seat", "hp", "health", "power", "rage", "mana", "runic", "exit", "vehicle", "cannon", "drake", "abomination", "charge", "stack", "stacks",
};

local CONTROL_SPELL_HINTS = {
    { needle = "mind control", key = "mind-control", label = "Mind Control" },
    { needle = "eyes of the beast", key = "eyes-of-the-beast", label = "Eyes of the Beast" },
    { needle = "eye of kilrogg", key = "eye-of-kilrogg", label = "Eye of Kilrogg" },
    { needle = "the eye of acherus", key = "eye-of-acherus", label = "The Eye of Acherus" },
    { needle = "control undead", key = "control-undead", label = "Control Undead" },
    { needle = "enslave demon", key = "enslave-demon", label = "Enslave Demon" },
};

local function Print(msg, r, g, b)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("ButtonForge Vehicle Probe: "..tostring(msg), r or 0.7, g or 1, b or 0.2);
    end
end

local function Settings()
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    if type(ButtonForgeGlobalSettings.VehiclePossessProbe) ~= "table" then ButtonForgeGlobalSettings.VehiclePossessProbe = {}; end
    return ButtonForgeGlobalSettings.VehiclePossessProbe;
end

local function SafeCall(fn, ...)
    if type(fn) ~= "function" then return nil; end
    local ok, a, b, c, d, e = pcall(fn, ...);
    if ok then return a, b, c, d, e; end
    return nil;
end

local function Method(obj, method, ...)
    if not obj then return nil; end
    local ok, fn = pcall(function() return obj[method]; end);
    if not ok or type(fn) ~= "function" then return nil; end
    return SafeCall(fn, obj, ...);
end

local function BoolText(v)
    if v == nil then return "n/a"; end
    return v and "true" or "false";
end

local function IsTrueish(v)
    if v == true then return true; end
    if v == false or v == nil then return false; end
    if type(v) == "number" then return v ~= 0; end
    if type(v) == "string" then
        local t = string.lower(v);
        return t == "true" or t == "1" or t == "yes";
    end
    return true;
end

local function Num(v)
    if v == nil then return "n/a"; end
    if type(v) == "number" then
        if math.floor(v) == v then return tostring(v); end
        return string.format("%.2f", v);
    end
    return tostring(v);
end

local function FrameName(obj, fallback)
    if not obj then return tostring(fallback or "nil"); end
    local name = Method(obj, "GetName");
    if name and name ~= "" then return tostring(name); end
    local typ = Method(obj, "GetObjectType") or "Object";
    return "<unnamed "..tostring(typ)..">";
end

local function ObjType(obj)
    return Method(obj, "GetObjectType") or "unknown";
end

local function IsShown(obj)
    local v = Method(obj, "IsShown");
    if v == nil then return "unknown"; end
    return v and "shown" or "hidden";
end

local function IsVisible(obj)
    local v = Method(obj, "IsVisible");
    if v == nil then return "unknown"; end
    return v and "visible" or "not visible";
end

local function RawShown(obj)
    return Method(obj, "IsShown");
end

local function RawVisible(obj)
    return Method(obj, "IsVisible");
end

local function FrameActivityText(obj)
    if not obj then return "missing"; end
    local shown = RawShown(obj);
    local visible = RawVisible(obj);
    local w = Method(obj, "GetWidth") or 0;
    local h = Method(obj, "GetHeight") or 0;
    local state = "unknown";
    if visible == true then
        state = "active/visible";
    elseif shown == false or visible == false then
        state = "inactive/hidden";
    elseif tonumber(w or 0) <= 1 or tonumber(h or 0) <= 1 then
        state = "inactive placeholder";
    end
    return "state="..state..", shown="..IsShown(obj)..", visible="..IsVisible(obj);
end

local function SizeText(obj)
    local w = Method(obj, "GetWidth");
    local h = Method(obj, "GetHeight");
    if not w or not h then return "size=n/a"; end
    return "size="..Num(w).."x"..Num(h);
end

local function LayerText(obj)
    local strata = Method(obj, "GetFrameStrata");
    local level = Method(obj, "GetFrameLevel");
    local out = {};
    if strata then table.insert(out, "strata="..tostring(strata)); end
    if level then table.insert(out, "level="..tostring(level)); end
    return table.concat(out, ", ");
end

local function AppendLine(lines, text)
    table.insert(lines, tostring(text or ""));
end

local function Lower(s)
    return string.lower(tostring(s or ""));
end

local function LooksImportantText(text)
    local t = Lower(text);
    if t == "" then return false; end
    for i = 1, #KEYWORDS do
        if string.find(t, KEYWORDS[i], 1, true) then return true; end
    end
    return false;
end

local function CopyArray(t)
    local out = {};
    if type(t) == "table" then for i = 1, #t do out[i] = t[i]; end end
    return out;
end

local function CountTextLines(text)
    text = tostring(text or "");
    if text == "" then return 1; end
    local _, count = string.gsub(text, "\n", "\n");
    return (count or 0) + 1;
end

local function PairsSortedKeys(t)
    local keys = {};
    for k in pairs(t or {}) do table.insert(keys, k); end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b); end);
    return keys;
end

local function FunctionAvailable(name)
    return type(_G[name]) == "function";
end

local function CallGlobal(name, ...)
    if type(_G[name]) ~= "function" then return nil; end
    return SafeCall(_G[name], ...);
end

local function UnitExistsSafe(unit)
    if type(UnitExists) == "function" then return SafeCall(UnitExists, unit); end
    if unit == "player" and type(UnitName) == "function" then return SafeCall(UnitName, unit) ~= nil; end
    return nil;
end

local function UnitResourceLine(unit)
    local exists = UnitExistsSafe(unit);
    local hp = CallGlobal("UnitHealth", unit);
    local hpm = CallGlobal("UnitHealthMax", unit);
    local pow = CallGlobal("UnitPower", unit);
    local powm = CallGlobal("UnitPowerMax", unit);
    if pow == nil and type(UnitMana) == "function" then pow = SafeCall(UnitMana, unit); end
    if powm == nil and type(UnitManaMax) == "function" then powm = SafeCall(UnitManaMax, unit); end
    local pt, token = CallGlobal("UnitPowerType", unit);
    local ptxt = token or POWER_NAMES[tonumber(pt or -1)] or tostring(pt or "n/a");
    local name = CallGlobal("UnitName", unit) or unit;
    local parts = { unit.." ("..tostring(name)..")" };
    if exists == nil then table.insert(parts, "exists=unknown"); else table.insert(parts, "exists="..BoolText(exists)); end
    if exists == false then table.insert(parts, "inactive/missing"); end
    if hp ~= nil or hpm ~= nil then table.insert(parts, "HP="..Num(hp).."/"..Num(hpm)); end
    if pow ~= nil or powm ~= nil then table.insert(parts, "Power="..Num(pow).."/"..Num(powm).." type="..tostring(ptxt)); end
    if tonumber(hp or 0) == 0 and tonumber(hpm or 0) == 0 and unit ~= "player" then table.insert(parts, "resource-state=empty/inactive"); end
    return table.concat(parts, "  ");
end

local function GetStatusBarValues(obj)
    if not obj or type(obj.GetMinMaxValues) ~= "function" or type(obj.GetValue) ~= "function" then return nil; end
    local minv, maxv = Method(obj, "GetMinMaxValues");
    local val = Method(obj, "GetValue");
    if minv == nil and maxv == nil and val == nil then return nil; end
    return "value="..Num(val).." min="..Num(minv).." max="..Num(maxv);
end

local function RegionText(region)
    if region and type(region.GetText) == "function" then
        local text = Method(region, "GetText");
        if text and tostring(text) ~= "" then return tostring(text); end
    end
    return nil;
end

local function ChildList(frame)
    if not frame or type(frame.GetChildren) ~= "function" then return {}; end
    local packed = { pcall(frame.GetChildren, frame) };
    if not packed[1] then return {}; end
    local out = {};
    for i = 2, #packed do if packed[i] then table.insert(out, packed[i]); end end
    return out;
end

local function RegionList(frame)
    if not frame or type(frame.GetRegions) ~= "function" then return {}; end
    local packed = { pcall(frame.GetRegions, frame) };
    if not packed[1] then return {}; end
    local out = {};
    for i = 2, #packed do if packed[i] then table.insert(out, packed[i]); end end
    return out;
end

local function ScanFrameTree(root, rootLabel, foundText, foundBars, importantTexts, depth, path, counters, visited)
    if not root or visited[root] then return; end
    visited[root] = true;
    depth = depth or 0;
    if depth > MAX_ROOT_DEPTH then return; end
    path = path or rootLabel or FrameName(root);

    local barText = GetStatusBarValues(root);
    if barText and counters.bars < MAX_BARS_PER_ROOT then
        counters.bars = counters.bars + 1;
        table.insert(foundBars, path.."  "..barText.."  "..SizeText(root));
    end

    local regions = RegionList(root);
    for i = 1, #regions do
        local region = regions[i];
        local text = RegionText(region);
        if text and counters.text < MAX_TEXT_PER_ROOT then
            counters.text = counters.text + 1;
            local label = path.." > "..FrameName(region, "region"..i);
            table.insert(foundText, label..": \""..text.."\"");
            if LooksImportantText(text) then table.insert(importantTexts, label..": \""..text.."\""); end
        end
    end

    local children = ChildList(root);
    for i = 1, #children do
        local child = children[i];
        if child then
            local childPath = path.." > "..FrameName(child, "child"..i);
            if RawVisible(child) ~= false then
                ScanFrameTree(child, rootLabel, foundText, foundBars, importantTexts, depth + 1, childPath, counters, visited);
            end
        end
    end
end

local function SafeTexture(action)
    if type(GetActionTexture) ~= "function" or not action then return nil; end
    return SafeCall(GetActionTexture, action);
end

local function ActionHasSubstantialData(action)
    if not action then return false; end
    local actionType, id, subType = CallGlobal("GetActionInfo", action);
    local texture = SafeTexture(action);
    if texture ~= nil then return true; end
    if actionType == nil then return false; end
    -- On this WotLK client, empty/placeholder vehicle and pet slots can still
    -- report type=spell id=0 sub=pet usable=true. Treat those as action slots
    -- for diagnostics, but not as real visible abilities.
    if actionType == "spell" and tonumber(id or 0) == 0 and tostring(subType or "") == "pet" then return false; end
    return true;
end

local function ActionInfoLine(label, action, button)
    if not action then
        return label..": action=n/a";
    end
    local actionType, id, subType = CallGlobal("GetActionInfo", action);
    local texture = SafeTexture(action);
    local start, duration, enable = CallGlobal("GetActionCooldown", action);
    local usable, noMana = CallGlobal("IsUsableAction", action);
    local current = CallGlobal("IsCurrentAction", action);
    local auto = CallGlobal("IsAutoRepeatAction", action);
    local visible = button and (IsShown(button)..", "..IsVisible(button)) or "button=n/a";
    local parts = {
        label..": action="..tostring(action),
        "type="..tostring(actionType or "nil"),
        "id="..tostring(id or "nil"),
        "sub="..tostring(subType or "nil"),
        "texture="..tostring(texture or "nil"),
        "usable="..BoolText(usable),
        "nomana="..BoolText(noMana),
        "current="..BoolText(current),
        "auto="..BoolText(auto),
        "cooldown="..Num(start).."/"..Num(duration).." enable="..Num(enable),
        visible,
    };
    return table.concat(parts, "  ");
end

local function NormalizeActionCandidate(action)
    if action == nil or action == "" then return nil; end
    local n = tonumber(action);
    if n then
        if n > 0 then return n; end
        return nil;
    end
    return action;
end

local function ButtonAction(button, allowIDFallback)
    if not button then return nil, nil; end
    local attr = nil;
    if type(button.GetAttribute) == "function" then attr = NormalizeActionCandidate(Method(button, "GetAttribute", "action")); end
    if attr then return attr, "attribute"; end
    local direct = NormalizeActionCandidate(SafeCall(function() return button.action; end));
    if direct then return direct, "button.action"; end
    if allowIDFallback then
        local id = NormalizeActionCandidate(Method(button, "GetID"));
        if id then return id, "button-id diagnostic fallback"; end
    end
    return nil, nil;
end

local function UnitLooksActive(unit)
    if type(UnitExists) == "function" and not SafeCall(UnitExists, unit) then return false; end
    local hpMax = tonumber(CallGlobal("UnitHealthMax", unit) or 0) or 0;
    local hp = tonumber(CallGlobal("UnitHealth", unit) or 0) or 0;
    local powerMax = tonumber(CallGlobal("UnitPowerMax", unit) or 0) or 0;
    return hpMax > 0 or hp > 0 or powerMax > 0;
end

local function StatusBarLooksActive(name)
    local frame = _G[name];
    if not frame then return false; end

    -- v1.71.008: after leaving/destroying a Strand cannon, Blizzard can leave
    -- VehicleMenuBarHealthBar around with old max values and 0% text even when
    -- the vehicle unit is gone, UnitHasVehicleUI() is false, CanExitVehicle() is
    -- unavailable, and GetBonusBarOffset() is 0. Do not let stale invisible bars
    -- alone keep the probe/cockpit in an active vehicle state.
    local shown = RawShown(frame);
    local visible = RawVisible(frame);
    local w = tonumber(Method(frame, "GetWidth") or 0) or 0;
    local h = tonumber(Method(frame, "GetHeight") or 0) or 0;
    if not (shown == true or visible == true) then return false; end
    if w <= 1 or h <= 1 then return false; end

    local minv, maxv = Method(frame, "GetMinMaxValues");
    local val = Method(frame, "GetValue");
    maxv = tonumber(maxv or 0) or 0;
    val = tonumber(val or 0) or 0;

    if name == "VehicleMenuBarHealthBar" then
        -- A health bar at 0/max with no vehicle unit/control signal is usually
        -- a stale post-control frame on this client. A live-but-dead vehicle is
        -- still caught by UnitInVehicle/CanExitVehicle/etc. before this fallback.
        return maxv > 1 and val > 0;
    end

    -- Non-health resource bars can legitimately be 0/max while active, but a
    -- 0/0 bar is empty and should not activate the control state by itself.
    return maxv > 0;
end

local function ButtonLooksLiveSource(button)
    if not button then return false; end
    local shown = RawShown(button);
    local visible = RawVisible(button);
    if shown == false or visible == false then return false; end
    if not (shown == true or visible == true) then return false; end
    local w = tonumber(Method(button, "GetWidth") or 0) or 0;
    local h = tonumber(Method(button, "GetHeight") or 0) or 0;
    return w > 1 and h > 1;
end

local function ButtonPrefixHasRealActions(prefix, maxCount)
    for i = 1, maxCount do
        local button = _G[prefix..i];
        if button and ButtonLooksLiveSource(button) then
            -- Important: do not use GetID() fallback here. Normal action buttons
            -- often have IDs 1-12, which can look like valid action slots outside
            -- vehicles and create false vehicle/special-control positives.
            local action = ButtonAction(button, false);
            if ActionHasSubstantialData(action) then return true; end
        end
    end
    return false;
end

local function AddActionScan(lines)
    AppendLine(lines, "Action / bonus / possess button data");
    if type(GetActionInfo) ~= "function" then
        AppendLine(lines, "GetActionInfo unavailable on this client/session.");
        AppendLine(lines, "");
        return;
    end
    local count = 0;
    local seenActions = {};
    for i = 1, #ACTION_BUTTONS do
        if count >= MAX_ACTION_LINES then break; end
        local name = ACTION_BUTTONS[i];
        local button = _G[name];
        if button then
            local action, actionSource = ButtonAction(button, true);
            if action and not seenActions[tostring(name)..":"..tostring(action)] then
                seenActions[tostring(name)..":"..tostring(action)] = true;
                AppendLine(lines, ActionInfoLine(name, action, button)..(actionSource and ("  source="..tostring(actionSource)) or ""));
                count = count + 1;
            else
                AppendLine(lines, name..": found, "..FrameActivityText(button)..", action=n/a");
                count = count + 1;
            end
        end
    end

    local offset = CallGlobal("GetBonusBarOffset");
    if tonumber(offset or 0) and tonumber(offset or 0) > 0 then
        AppendLine(lines, "Legacy computed bonus-page slots from GetBonusBarOffset="..tostring(offset).." (button action attributes above are preferred for vehicles on this client)");
        for i = 1, 12 do
            if count >= MAX_ACTION_LINES then break; end
            local slot = ((tonumber(offset) or 1) - 1) * 12 + i;
            AppendLine(lines, ActionInfoLine("bonus slot "..i, slot, nil));
            count = count + 1;
        end
    end
    AppendLine(lines, "");
end

local DetectControlSpellHint;

local function VehicleActivitySummary()
    local inVehicle = CallGlobal("UnitInVehicle", "player");
    local hasVehicleUI = CallGlobal("UnitHasVehicleUI", "player");
    local canExit = CallGlobal("CanExitVehicle");
    local offset = tonumber(CallGlobal("GetBonusBarOffset") or 0) or 0;
    local possessID = _G.PossessBarFrame and Method(_G.PossessBarFrame, "GetID");
    if IsTrueish(inVehicle) or IsTrueish(hasVehicleUI) or IsTrueish(canExit) or offset > 0 or tonumber(possessID or 0) > 0 then
        return "active/special-control detected";
    end
    if UnitLooksActive("vehicle") then
        return "active/special-control detected by vehicle resource data";
    end
    if StatusBarLooksActive("VehicleMenuBarHealthBar") or StatusBarLooksActive("VehicleMenuBarPowerBar") then
        return "active/special-control detected by vehicle resource bars";
    end
    if ButtonPrefixHasRealActions("VehicleMenuBarActionButton", 12) or ButtonPrefixHasRealActions("BonusActionButton", 12) then
        return "active/special-control detected by vehicle/bonus action data";
    end
    local hint = DetectControlSpellHint();
    if hint then
        return "active/special-control detected by control-spell hint: "..tostring(hint.label or hint.key or hint.spell or "unknown");
    end
    return "inactive normal world state; Blizzard runtime frames may still exist as placeholders";
end

local function APILine(name, ...)
    if not FunctionAvailable(name) then return name..": missing on this client"; end
    local a = CallGlobal(name, ...);
    return name..": "..BoolText(a);
end

local function FrameBrief(name)
    local frame = _G[name];
    if not frame then return name..": missing"; end
    local pieces = { name..": found", FrameActivityText(frame), SizeText(frame) };
    local barText = GetStatusBarValues(frame);
    if barText then table.insert(pieces, barText); end
    return table.concat(pieces, ", ");
end

local function FirstFrameText(name, limit)
    local frame = _G[name];
    local out = {};
    if not frame then return out; end
    local regions = RegionList(frame);
    for i = 1, #regions do
        local text = RegionText(regions[i]);
        if text and tostring(text) ~= "" then
            table.insert(out, tostring(text));
            if #out >= (limit or 4) then break; end
        end
    end
    return out;
end

local function AddFrameBriefWithTexts(lines, name)
    AppendLine(lines, FrameBrief(name));
    local texts = FirstFrameText(name, 6);
    for i = 1, #texts do AppendLine(lines, "  text "..tostring(i)..": \""..texts[i].."\""); end
end

local function CollectImportantTexts(limit, light)
    local allText = {};
    local allBars = {};
    local importantTexts = {};
    local rootsFound = {};
    local source = light and {
        "VehicleMenuBar",
        "VehicleMenuBarArtFrame",
        "VehicleMenuBarHealthBar",
        "VehicleMenuBarPowerBar",
        "VehicleSeatIndicator",
        "MainMenuBarVehicleLeaveButton",
        "VehicleMenuBarLeaveButton",
        "PossessBarFrame",
    } or ROOT_FRAMES;
    for i = 1, #source do
        local name = source[i];
        local frame = _G[name];
        if frame and RawVisible(frame) ~= false then rootsFound[name] = frame; end
    end
    local rootKeys = PairsSortedKeys(rootsFound);
    for i = 1, #rootKeys do
        local counters = { text = 0, bars = 0 };
        ScanFrameTree(rootsFound[rootKeys[i]], rootKeys[i], allText, allBars, importantTexts, 0, rootKeys[i], counters, {});
        if #importantTexts >= (limit or 20) then break; end
    end
    local out = {};
    for i = 1, math.min(#importantTexts, limit or 20) do table.insert(out, importantTexts[i]); end
    return out;
end

local function MatchControlSpellName(name)
    local lowered = Lower(name);
    if lowered == "" then return nil; end
    for i = 1, #CONTROL_SPELL_HINTS do
        local entry = CONTROL_SPELL_HINTS[i];
        if string.find(lowered, entry.needle, 1, true) then
            return entry;
        end
    end
    return nil;
end

local function ScanAuraNames(unit, helpful)
    local out = {};
    local fn = helpful and UnitBuff or UnitDebuff;
    if type(fn) ~= "function" then return out; end
    for i = 1, 40 do
        local name = SafeCall(fn, unit, i);
        if not name then break; end
        table.insert(out, tostring(name));
    end
    return out;
end

DetectControlSpellHint = function()
    if type(UnitChannelInfo) == "function" then
        local name = SafeCall(UnitChannelInfo, "player");
        local entry = MatchControlSpellName(name);
        if entry then return { key = entry.key, label = entry.label, spell = tostring(name), source = "player channel" }; end
    end
    if type(UnitCastingInfo) == "function" then
        local name = SafeCall(UnitCastingInfo, "player");
        local entry = MatchControlSpellName(name);
        if entry then return { key = entry.key, label = entry.label, spell = tostring(name), source = "player cast" }; end
    end
    local units = { "player", "pet", "target", "focus" };
    for u = 1, #units do
        local unit = units[u];
        local helpfulNames = ScanAuraNames(unit, true);
        for i = 1, #helpfulNames do
            local entry = MatchControlSpellName(helpfulNames[i]);
            if entry then return { key = entry.key, label = entry.label, spell = tostring(helpfulNames[i]), source = unit.." buff" }; end
        end
        local harmfulNames = ScanAuraNames(unit, false);
        for i = 1, #harmfulNames do
            local entry = MatchControlSpellName(harmfulNames[i]);
            if entry then return { key = entry.key, label = entry.label, spell = tostring(harmfulNames[i]), source = unit.." debuff" }; end
        end
    end
    return nil;
end

local function ControlHintText(hint)
    if not hint then return "none detected"; end
    local spell = hint.spell and hint.spell ~= "" and (" ("..tostring(hint.spell)..")") or "";
    return tostring(hint.label or hint.key or "control spell")..spell.." via "..tostring(hint.source or "unknown source");
end

local function CountButtonSourceStats(prefix, maxCount)
    local existing, activeish, actionSlots, textured, substantial = 0, 0, 0, 0, 0;
    for i = 1, maxCount do
        local button = _G[prefix..i];
        if button then
            existing = existing + 1;
            local shown = RawShown(button);
            local visible = RawVisible(button);
            if shown == true or visible == true then activeish = activeish + 1; end
            local action = ButtonAction(button, false);
            if action then
                actionSlots = actionSlots + 1;
                if SafeTexture(action) ~= nil then textured = textured + 1; end
                if ActionHasSubstantialData(action) then substantial = substantial + 1; end
            end
        end
    end
    return existing, activeish, actionSlots, textured, substantial;
end

local function ButtonStatsText(label, existing, activeish, actionSlots, textured, substantial)
    return label..": slots="..existing.." visible-ish="..activeish.." textured="..textured.." action-slots="..actionSlots.." real-ish="..substantial;
end

local function ShortStatusText(context)
    if not context or context.kind == "inactive" then
        return "No vehicle/control state detected.";
    end
    if context.kind == "vehicle" then
        return "Vehicle/control active.";
    end
    if context.kind == "pet-control" then
        if context.hint and context.hint.label then
            return tostring(context.hint.label).." active.";
        end
        return "Pet/control active.";
    end
    if context.kind == "spell-control" then
        if context.hint and context.hint.label then
            return tostring(context.hint.label).." active.";
        end
        return "Spell-control active.";
    end
    return "Control state detected; unit/resource not readable yet.";
end

local function ShortActionSourceText(label, detected, slots)
    detected = tonumber(detected or 0) or 0;
    slots = tonumber(slots or 0) or 0;
    if detected > 0 then
        if slots > 0 then
            return label..": "..detected.." detected ("..slots.." slots)";
        end
        return label..": "..detected.." detected";
    end
    if slots > 0 then
        return label..": none ("..slots.." slots scanned)";
    end
    return label..": none";
end

local function UnitResourceData(unit)
    local data = { unit = unit };
    data.exists = UnitExistsSafe(unit);
    data.name = CallGlobal("UnitName", unit) or unit;
    data.hp = tonumber(CallGlobal("UnitHealth", unit) or 0) or 0;
    data.hpMax = tonumber(CallGlobal("UnitHealthMax", unit) or 0) or 0;
    data.power = tonumber(CallGlobal("UnitPower", unit) or 0) or 0;
    data.powerMax = tonumber(CallGlobal("UnitPowerMax", unit) or 0) or 0;
    if data.power == 0 and type(UnitMana) == "function" then data.power = tonumber(SafeCall(UnitMana, unit) or data.power) or data.power; end
    if data.powerMax == 0 and type(UnitManaMax) == "function" then data.powerMax = tonumber(SafeCall(UnitManaMax, unit) or data.powerMax) or data.powerMax; end
    local pt, token = CallGlobal("UnitPowerType", unit);
    data.powerType = token or POWER_NAMES[tonumber(pt or -1)] or tostring(pt or "n/a");
    return data;
end

local function ResourceDataLooksUsable(data)
    if not data then return false; end
    if data.exists == false then return false; end
    return (tonumber(data.hpMax or 0) or 0) > 0 or (tonumber(data.hp or 0) or 0) > 0 or (tonumber(data.powerMax or 0) or 0) > 0;
end

local function PercentText(current, maximum)
    current = tonumber(current or 0) or 0;
    maximum = tonumber(maximum or 0) or 0;
    if maximum <= 0 then return "n/a"; end
    local pct = (current / maximum) * 100;
    if pct < 0 then pct = 0; end
    if pct > 100 then pct = 100; end
    -- Blizzard's vertical vehicle health bar text in Strand rounded 6467/191101
    -- to 4%, while a normal nearest/floor style would show 3%. Use a capped
    -- ceil for positive partial values so the cockpit mirrors that UI better.
    if current > 0 and pct > 0 and pct < 100 then return tostring(math.ceil(pct)).."%"; end
    return tostring(math.floor(pct + 0.5)).."%";
end

local function ResourceAmountText(current, maximum)
    return Num(current).."/"..Num(maximum).." ("..PercentText(current, maximum)..")";
end

local function BestVehicleResourceData()
    local vehicle = UnitResourceData("vehicle");
    if ResourceDataLooksUsable(vehicle) then return vehicle, "vehicle"; end
    local pet = UnitResourceData("pet");
    if ResourceDataLooksUsable(pet) then return pet, "pet fallback"; end
    return nil, "none";
end

local function ExitAvailabilityText()
    if type(CanExitVehicle) ~= "function" then return "unknown"; end
    local value = SafeCall(CanExitVehicle);
    if value == nil then return "unknown"; end
    -- WotLK/private clients may return 1 instead of boolean true. Lua treats
    -- that as truthy, but equality checks against true do not.
    return IsTrueish(value) and "yes" or "no";
end


local function BuildControlContext()
    local context = {};
    context.overall = VehicleActivitySummary();
    context.data, context.dataSource = BestVehicleResourceData();
    context.hint = DetectControlSpellHint();
    context.inVehicle = IsTrueish(CallGlobal("UnitInVehicle", "player"));
    context.hasVehicleUI = IsTrueish(CallGlobal("UnitHasVehicleUI", "player"));
    context.canExit = IsTrueish(CallGlobal("CanExitVehicle"));
    context.offset = tonumber(CallGlobal("GetBonusBarOffset") or 0) or 0;

    local fromVehicleUnit = context.data and context.dataSource == "vehicle";
    local fromPet = context.data and context.dataSource == "pet fallback";
    local explicitVehicle = context.inVehicle or context.hasVehicleUI or context.canExit or fromVehicleUnit;
    local petHint = context.hint and (context.hint.key == "eyes-of-the-beast" or context.hint.key == "eye-of-kilrogg");
    local spellHint = context.hint and not petHint;

    if explicitVehicle then
        context.kind = "vehicle";
        context.entityLabel = "Vehicle";
        context.actionLabel = "Vehicle";
    -- v1.71.021: Mind Control can expose the controlled target through the
    -- pet unit on this client. The explicit spell/channel hint is stronger
    -- evidence than the generic pet fallback, so classify it as spell-control.
    elseif spellHint then
        context.kind = "spell-control";
        context.entityLabel = "Controlled unit";
        context.actionLabel = "Control actions";
    elseif fromPet or petHint then
        context.kind = "pet-control";
        context.entityLabel = "Controlled unit";
        context.actionLabel = "Control actions";
    elseif string.find(Lower(context.overall), "inactive", 1, true) then
        context.kind = "inactive";
        context.entityLabel = "Vehicle";
        context.actionLabel = "Vehicle";
    else
        context.kind = "active-unknown";
        context.entityLabel = "Controlled unit";
        context.actionLabel = "Control actions";
    end

    return context;
end

local function BuildCockpitPreviewText()
    local lines = {};
    local context = BuildControlContext();
    local data = context.data;
    local source = context.dataSource;
    local ve, va, vas, vt, vr = CountButtonSourceStats("VehicleMenuBarActionButton", 12);
    local be, ba, bas, bt, br = CountButtonSourceStats("BonusActionButton", 12);
    local pe, pa, pas, pt, pr = CountButtonSourceStats("PossessButton", 12);

    AppendLine(lines, "ButtonForge Vehicle Cockpit Preview");
    AppendLine(lines, "Build: "..VERSION);
    AppendLine(lines, "Status: "..ShortStatusText(context));
    AppendLine(lines, "");

    if data then
        AppendLine(lines, tostring(context.entityLabel or "Vehicle")..": "..tostring(data.name or "unknown").."  (source: "..tostring(source)..")");
        AppendLine(lines, "HP: "..ResourceAmountText(data.hp, data.hpMax));
        if (tonumber(data.powerMax or 0) or 0) > 0 or (tonumber(data.power or 0) or 0) > 0 then
            AppendLine(lines, "Resource: "..ResourceAmountText(data.power, data.powerMax).."  "..tostring(data.powerType or "n/a"));
        else
            if context.kind == "vehicle" then
                AppendLine(lines, "Resource: none / empty on this vehicle");
            else
                AppendLine(lines, "Resource: none / empty on this controlled unit");
            end
        end
    else
        AppendLine(lines, tostring(context.entityLabel or "Vehicle")..": none detected");
        AppendLine(lines, "HP: n/a");
        AppendLine(lines, "Resource: n/a");
    end

    if context.hint then
        AppendLine(lines, "Control hint: "..ControlHintText(context.hint));
    end
    AppendLine(lines, "Exit: "..ExitAvailabilityText().."   Bonus offset: "..Num(CallGlobal("GetBonusBarOffset")));
    AppendLine(lines, "");
    AppendLine(lines, "Abilities");
    AppendLine(lines, ShortActionSourceText(tostring(context.actionLabel or "Vehicle"), vr, ve));
    AppendLine(lines, ShortActionSourceText("Bonus source", br, be));
    AppendLine(lines, ShortActionSourceText("Possess", pr, pe));
    AppendLine(lines, "");
    AppendLine(lines, "Special resource: none detected here yet.");
    AppendLine(lines, "Read-only preview. Full details are in Open Probe / Copy Full.");
    return table.concat(lines, "\n");
end

function VP.BuildCockpitPreview()
    local text = BuildCockpitPreviewText();
    Settings().LastCockpitPreview = text;
    return text;
end

local function AddCockpitSourceSummary(lines, light)
    AppendLine(lines, "Cockpit source summary");
    AppendLine(lines, "Overall state: "..VehicleActivitySummary());
    AppendLine(lines, "");

    AppendLine(lines, "Resource candidates");
    AppendLine(lines, "player: "..UnitResourceLine("player"));
    AppendLine(lines, "vehicle: "..UnitResourceLine("vehicle"));
    AppendLine(lines, "pet fallback: "..UnitResourceLine("pet"));
    AddFrameBriefWithTexts(lines, "VehicleMenuBarHealthBar");
    AddFrameBriefWithTexts(lines, "VehicleMenuBarPowerBar");
    AddFrameBriefWithTexts(lines, "VehicleMenuBarPitchFramePitchBar");
    AppendLine(lines, "");

    AppendLine(lines, "Control / exit candidates");
    AppendLine(lines, "CanExitVehicle(): "..BoolText(CallGlobal("CanExitVehicle")));
    AppendLine(lines, FrameBrief("MainMenuBarVehicleLeaveButton"));
    AppendLine(lines, FrameBrief("VehicleSeatIndicator"));
    AppendLine(lines, FrameBrief("PossessBarFrame"));
    AppendLine(lines, "");

    AppendLine(lines, "Ability/button-source candidates");
    local ve, va, vas, vt, vr = CountButtonSourceStats("VehicleMenuBarActionButton", 12);
    local be, ba, bas, bt, br = CountButtonSourceStats("BonusActionButton", 12);
    local pe, pa, pas, pt, pr = CountButtonSourceStats("PossessButton", 12);
    local ae, aa, aas, at, ar = CountButtonSourceStats("ActionButton", 12);
    AppendLine(lines, ButtonStatsText("VehicleMenuBarActionButton1-12", ve, va, vas, vt, vr));
    AppendLine(lines, ButtonStatsText("BonusActionButton1-12", be, ba, bas, bt, br));
    AppendLine(lines, ButtonStatsText("PossessButton1-12", pe, pa, pas, pt, pr));
    AppendLine(lines, ButtonStatsText("ActionButton1-12", ae, aa, aas, at, ar));
    AppendLine(lines, "GetBonusBarOffset(): "..Num(CallGlobal("GetBonusBarOffset")));
    AppendLine(lines, "");

    AppendLine(lines, "Potential special-resource text");
    local important = CollectImportantTexts(12, light);
    if #important == 0 then
        AppendLine(lines, "No keyword matches detected yet. This is normal for simple vehicles and outside control states.");
    else
        for i = 1, #important do AppendLine(lines, important[i]); end
    end
    AppendLine(lines, "");

    AppendLine(lines, "Control-spell hints");
    local hint = DetectControlSpellHint();
    if hint then
        AppendLine(lines, "Control hint: "..ControlHintText(hint));
    else
        AppendLine(lines, "No known control-spell hint detected from current cast/channel or unit auras.");
    end
    local castName = type(UnitCastingInfo) == "function" and SafeCall(UnitCastingInfo, "player") or nil;
    local channelName = type(UnitChannelInfo) == "function" and SafeCall(UnitChannelInfo, "player") or nil;
    AppendLine(lines, "Player cast: "..tostring(castName or "none"));
    AppendLine(lines, "Player channel: "..tostring(channelName or "none"));
    AppendLine(lines, "");
end

local function AddDirectResourceFrameScan(lines)
    AppendLine(lines, "Vehicle resource frames / direct scan");
    local any = false;
    for i = 1, #DIRECT_RESOURCE_FRAMES do
        local name = DIRECT_RESOURCE_FRAMES[i];
        local frame = _G[name];
        if frame then
            any = true;
            local barText = GetStatusBarValues(frame);
            AppendLine(lines, name..": found, "..FrameActivityText(frame)..", "..SizeText(frame)..(barText and (", "..barText) or ""));
            local regions = RegionList(frame);
            local regionCount = 0;
            for r = 1, #regions do
                local text = RegionText(regions[r]);
                if text and tostring(text) ~= "" then
                    regionCount = regionCount + 1;
                    AppendLine(lines, "  text "..tostring(regionCount)..": \""..tostring(text).."\"");
                    if regionCount >= 8 then break; end
                end
            end
        end
    end
    if not any then AppendLine(lines, "No direct vehicle resource frames found yet."); end
    AppendLine(lines, "");
end

function VP.BuildReport()
    local lines = {};
    AppendLine(lines, "ButtonForge Vehicle / Possess Probe Report");
    AppendLine(lines, "Build: "..VERSION);
    if type(date) == "function" then AppendLine(lines, "Client time: "..tostring(date("%Y-%m-%d %H:%M:%S"))); end
    local zone = (type(GetRealZoneText) == "function" and SafeCall(GetRealZoneText)) or (type(GetZoneText) == "function" and SafeCall(GetZoneText)) or "unknown";
    AppendLine(lines, "Zone: "..tostring(zone));
    AppendLine(lines, "");

    AddCockpitSourceSummary(lines, false);

    AppendLine(lines, "State");
    local controlContext = BuildControlContext();
    AppendLine(lines, "Vehicle/Possess activity: "..controlContext.overall);
    AppendLine(lines, "Detected control class: "..tostring(controlContext.kind or "unknown"));
    if controlContext.hint then AppendLine(lines, "Control hint: "..ControlHintText(controlContext.hint)); end
    AppendLine(lines, "UnitInVehicle(player): "..BoolText(CallGlobal("UnitInVehicle", "player")));
    AppendLine(lines, "UnitHasVehicleUI(player): "..BoolText(CallGlobal("UnitHasVehicleUI", "player")));
    if FunctionAvailable("HasVehicleActionBar") then
        AppendLine(lines, "HasVehicleActionBar(): "..BoolText(CallGlobal("HasVehicleActionBar")));
    else
        AppendLine(lines, "HasVehicleActionBar(): missing on this 3.3.5a client; using resource/frame/action scan instead");
    end
    AppendLine(lines, "CanExitVehicle(): "..BoolText(CallGlobal("CanExitVehicle")));
    AppendLine(lines, "GetBonusBarOffset(): "..Num(CallGlobal("GetBonusBarOffset")));
    AppendLine(lines, "BonusActionBarFrame id: "..Num(_G.BonusActionBarFrame and Method(_G.BonusActionBarFrame, "GetID")));
    AppendLine(lines, "PossessBarFrame id: "..Num(_G.PossessBarFrame and Method(_G.PossessBarFrame, "GetID")));
    AppendLine(lines, "");

    AppendLine(lines, "Units / resources");
    AppendLine(lines, UnitResourceLine("player"));
    AppendLine(lines, UnitResourceLine("vehicle"));
    AppendLine(lines, UnitResourceLine("pet"));
    AppendLine(lines, "");

    AddDirectResourceFrameScan(lines);

    AppendLine(lines, "API availability");
    local apiNames = { "UnitInVehicle", "UnitHasVehicleUI", "HasVehicleActionBar", "CanExitVehicle", "GetBonusBarOffset", "GetActionInfo", "UnitPower", "UnitPowerMax", "UnitPowerType" };
    for i = 1, #apiNames do AppendLine(lines, apiNames[i]..": "..(FunctionAvailable(apiNames[i]) and "available" or "missing")); end
    AppendLine(lines, "");

    AppendLine(lines, "Runtime frames");
    local rootsFound = {};
    for i = 1, #ROOT_FRAMES do
        local name = ROOT_FRAMES[i];
        local frame = _G[name];
        if frame then
            rootsFound[name] = frame;
            local layer = LayerText(frame);
            AppendLine(lines, name..": found, "..FrameActivityText(frame)..", "..SizeText(frame)..(layer ~= "" and (", "..layer) or ""));
        else
            AppendLine(lines, name..": missing");
        end
    end
    AppendLine(lines, "");

    local allText = {};
    local allBars = {};
    local importantTexts = {};
    local rootKeys = PairsSortedKeys(rootsFound);
    for i = 1, #rootKeys do
        local name = rootKeys[i];
        local frame = rootsFound[name];
        if frame and RawVisible(frame) ~= false then
            local counters = { text = 0, bars = 0 };
            ScanFrameTree(frame, name, allText, allBars, importantTexts, 0, name, counters, {});
        end
    end

    AppendLine(lines, "Potential resource/mechanic text matches");
    if #importantTexts == 0 then AppendLine(lines, "No keyword matches detected in visible scanned text.");
    else
        for i = 1, math.min(#importantTexts, 40) do AppendLine(lines, importantTexts[i]); end
    end
    AppendLine(lines, "");

    AppendLine(lines, "Visible text / FontStrings");
    if #allText == 0 then AppendLine(lines, "No visible text found under scanned frames.");
    else
        for i = 1, math.min(#allText, 120) do AppendLine(lines, allText[i]); end
        if #allText > 120 then AppendLine(lines, "...trimmed "..tostring(#allText - 120).." text line(s)"); end
    end
    AppendLine(lines, "");

    AppendLine(lines, "Visible StatusBars");
    if #allBars == 0 then AppendLine(lines, "No visible status bars found under scanned frames.");
    else
        for i = 1, math.min(#allBars, 120) do AppendLine(lines, allBars[i]); end
        if #allBars > 120 then AppendLine(lines, "...trimmed "..tostring(#allBars - 120).." status bar line(s)"); end
    end
    AppendLine(lines, "");

    AddActionScan(lines);

    AppendLine(lines, "Notes");
    AppendLine(lines, "This probe only reads live client state. It does not hide, move, or replace Blizzard vehicle/possess UI.");
    AppendLine(lines, "If a boss resource is visible on the native UI but missing here, send a screenshot and this report so the scan target can be expanded.");

    local report = table.concat(lines, "\n");
    Settings().LastReport = report;
    return report;
end

function VP.BuildSummaryReport()
    local lines = {};
    AppendLine(lines, "ButtonForge Vehicle / Possess Probe Summary");
    AppendLine(lines, "Build: "..VERSION);
    if type(date) == "function" then AppendLine(lines, "Client time: "..tostring(date("%Y-%m-%d %H:%M:%S"))); end
    local zone = (type(GetRealZoneText) == "function" and SafeCall(GetRealZoneText)) or (type(GetZoneText) == "function" and SafeCall(GetZoneText)) or "unknown";
    AppendLine(lines, "Zone: "..tostring(zone));
    AppendLine(lines, "");
    AddCockpitSourceSummary(lines, true);
    AppendLine(lines, "Core state");
    AppendLine(lines, "UnitInVehicle(player): "..BoolText(CallGlobal("UnitInVehicle", "player")));
    AppendLine(lines, "UnitHasVehicleUI(player): "..BoolText(CallGlobal("UnitHasVehicleUI", "player")));
    AppendLine(lines, "CanExitVehicle(): "..BoolText(CallGlobal("CanExitVehicle")));
    AppendLine(lines, "GetBonusBarOffset(): "..Num(CallGlobal("GetBonusBarOffset")));
    AppendLine(lines, "");
    AppendLine(lines, "Notes");
    AppendLine(lines, "Summary mode is intentionally short. Use Copy Full Report when a vehicle/control state is active or when a resource is missing.");
    AppendLine(lines, "This probe only reads live client state. It does not hide, move, or replace Blizzard vehicle/possess UI.");
    local report = table.concat(lines, "\n");
    Settings().LastSummaryReport = report;
    return report;
end

local M = { frame = nil, edit = nil, live = false, liveElapsed = 0, highlights = {}, cockpitFrame = nil, cockpitText = nil, cockpitDirty = false, cockpitElapsed = 0 };

local function ClearHighlights()
    if type(M.highlights) == "table" then
        for i = 1, #M.highlights do
            if M.highlights[i] then M.highlights[i]:Hide(); end
        end
    end
    M.highlights = {};
end

local function HighlightFrames()
    if InCombatLockdown and InCombatLockdown() then
        Print("Highlighting detected frames is disabled during combat.", 1, 0.25, 0.25);
        return;
    end
    ClearHighlights();
    local count = 0;
    for i = 1, #HIGHLIGHT_FRAMES do
        local target = _G[HIGHLIGHT_FRAMES[i]];
        if target and Method(target, "IsVisible") ~= false and Method(target, "GetWidth") and Method(target, "GetHeight") then
            local w = Method(target, "GetWidth") or 0;
            local h = Method(target, "GetHeight") or 0;
            if w > 4 and h > 4 then
                count = count + 1;
                local ov = CreateFrame("Frame", nil, UIParent);
                ov:SetFrameStrata("TOOLTIP");
                ov:SetFrameLevel(9000 + count);
                ov:SetPoint("TOPLEFT", target, "TOPLEFT", -2, 2);
                ov:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", 2, -2);
                ov:SetBackdrop({ bgFile="Interface\\ChatFrame\\ChatFrameBackground", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", tile=true, tileSize=8, edgeSize=8, insets={left=1,right=1,top=1,bottom=1} });
                ov:SetBackdropColor(0, 0.45, 1, 0.08);
                ov:SetBackdropBorderColor(0.2, 0.8, 1, 1);
                ov:Show();
                table.insert(M.highlights, ov);
            end
        end
    end
    Print("Diagnostic-highlighted "..tostring(count).." key vehicle frame(s) for 10 seconds. Use Copy Summary for the data report.");
    local timer = CreateFrame("Frame");
    local elapsed = 0;
    timer:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + (dt or 0);
        if elapsed >= 10 then ClearHighlights(); self:SetScript("OnUpdate", nil); end
    end);
end

local function SetEditText(text)
    if not M.edit then return; end
    M.edit:SetText(text or "");
    M.edit:SetCursorPosition(0);
    if M.scroll then M.scroll:SetVerticalScroll(0); end
end

function VP.Refresh(showSelect)
    local report = VP.BuildReport();
    SetEditText(report);
    if showSelect and M.edit then M.edit:SetFocus(); M.edit:HighlightText(); end
    return report;
end

function VP.RefreshSummary(showSelect)
    local report = VP.BuildSummaryReport();
    SetEditText(report);
    if showSelect and M.edit then M.edit:SetFocus(); M.edit:HighlightText(); end
    return report;
end

local function CustomButton(parent, text, w, h, x, y, onClick)
    local b = CreateFrame("Button", nil, parent);
    b:SetWidth(w); b:SetHeight(h); b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y);
    b:SetFrameLevel(parent:GetFrameLevel() + 8);
    b:SetBackdrop({ bgFile="Interface\\ChatFrame\\ChatFrameBackground", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", tile=true, tileSize=8, edgeSize=8, insets={left=1,right=1,top=1,bottom=1} });
    b:SetBackdropColor(0.055, 0.06, 0.075, 1);
    b:SetBackdropBorderColor(0.22, 0.25, 0.32, 1);
    b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
    b.Text:SetAllPoints(b);
    b.Text:SetJustifyH("CENTER");
    b.Text:SetText(text or "Button");
    b:SetScript("OnClick", onClick);
    b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(0.85, 0.68, 0.18, 1); end);
    b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(0.22, 0.25, 0.32, 1); end);
    return b;
end

function VP.RefreshCockpitPreview()
    local text = VP.BuildCockpitPreview();
    if M.cockpitText then M.cockpitText:SetText(text or ""); end
    return text;
end

local function EnsureCockpitFrame()
    if M.cockpitFrame then return M.cockpitFrame; end
    local f = CreateFrame("Frame", "ButtonForgeVehicleCockpitPreviewFrame", UIParent);
    M.cockpitFrame = f;
    f:SetWidth(560);
    f:SetHeight(306);
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 145);
    f:SetFrameStrata("DIALOG");
    f:SetFrameLevel(3600);
    f:SetToplevel(true);
    f:EnableMouse(true);
    f:SetMovable(true);
    f:RegisterForDrag("LeftButton");
    f:SetScript("OnDragStart", f.StartMoving);
    f:SetScript("OnDragStop", f.StopMovingOrSizing);
    if f.SetClampedToScreen then f:SetClampedToScreen(true); end
    f:SetBackdrop({ bgFile="Interface\\DialogFrame\\UI-DialogBox-Background-Dark", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", tile=true, tileSize=16, edgeSize=12, insets={left=3,right=3,top=3,bottom=3} });
    f:SetBackdropColor(0.018, 0.022, 0.030, 0.97);
    f:SetBackdropBorderColor(0.28, 0.34, 0.46, 1);
    f:Hide();

    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "ButtonForgeVehicleCockpitPreviewFrame"); end

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal");
    title:SetPoint("TOP", f, "TOP", 0, -12);
    title:SetText("ButtonForge Vehicle Cockpit Preview");

    local note = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall");
    note:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -34);
    note:SetWidth(520);
    note:SetJustifyH("LEFT");
    note:SetText("Display-only preview from live vehicle data. It does not replace Blizzard/Bartender UI.");

    local body = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
    M.cockpitText = body;
    body:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -58);
    body:SetWidth(520);
    body:SetHeight(206);
    body:SetJustifyH("LEFT");
    body:SetJustifyV("TOP");
    body:SetText("");

    CustomButton(f, "Refresh", 92, 22, 18, -270, function() VP.RefreshCockpitPreview(); end);
    CustomButton(f, "Open Probe", 104, 22, 118, -270, function() VP.Open(); end);
    CustomButton(f, "Close", 82, 22, 460, -270, function() f:Hide(); end);

    f:SetScript("OnShow", function() M.cockpitDirty = false; VP.RefreshCockpitPreview(); end);
    f:SetScript("OnUpdate", function(self, elapsed)
        if not M.cockpitDirty then return; end
        M.cockpitElapsed = (M.cockpitElapsed or 0) + (elapsed or 0);
        if M.cockpitElapsed >= 0.75 then
            M.cockpitElapsed = 0;
            M.cockpitDirty = false;
            VP.RefreshCockpitPreview();
        end
    end);

    return f;
end

function VP.OpenCockpitPreview()
    local f = EnsureCockpitFrame();
    f:Show();
    f:Raise();
    VP.RefreshCockpitPreview();
end

function VP.ToggleCockpitPreview()
    local f = EnsureCockpitFrame();
    if f:IsShown() then f:Hide(); else VP.OpenCockpitPreview(); end
end

local function EnsureFrame()
    if M.frame then return M.frame; end
    local f = CreateFrame("Frame", "ButtonForgeVehiclePossessProbeFrame", UIParent);
    M.frame = f;
    f:SetWidth(920);
    f:SetHeight(640);
    f:SetPoint("CENTER");
    f:SetFrameStrata("DIALOG");
    f:SetFrameLevel(3500);
    f:SetToplevel(true);
    f:EnableMouse(true);
    f:SetMovable(true);
    f:RegisterForDrag("LeftButton");
    f:SetScript("OnDragStart", f.StartMoving);
    f:SetScript("OnDragStop", f.StopMovingOrSizing);
    if f.SetClampedToScreen then f:SetClampedToScreen(true); end
    f:SetBackdrop({ bgFile="Interface\\DialogFrame\\UI-DialogBox-Background-Dark", edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border", tile=true, tileSize=16, edgeSize=16, insets={left=4,right=4,top=4,bottom=4} });
    f:SetBackdropColor(0.02, 0.024, 0.032, 0.98);
    f:Hide();

    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "ButtonForgeVehiclePossessProbeFrame"); end

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge");
    title:SetPoint("TOP", f, "TOP", 0, -16);
    title:SetText("ButtonForge Vehicle / Possess Probe");

    local subtitle = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall");
    subtitle:SetPoint("TOPLEFT", f, "TOPLEFT", 24, -44);
    subtitle:SetWidth(760);
    subtitle:SetJustifyH("LEFT");
    subtitle:SetText("Probe-only. Reads live vehicle/possess resources, visible text/status bars, and action-slot state. Diag Highlight only draws temporary blue boxes; Copy Summary is the data feature.");

    CustomButton(f, "Refresh Full", 104, 24, 22, -76, function() VP.Refresh(false); end);
    CustomButton(f, "Copy Full", 94, 24, 136, -76, function() VP.Refresh(true); Print("Full report selected. Press CTRL+C to copy it."); end);
    CustomButton(f, "Copy Summary", 112, 24, 240, -76, function() VP.RefreshSummary(true); Print("Summary selected. Press CTRL+C to copy it."); end);
    CustomButton(f, "Diag Highlight", 126, 24, 362, -76, function() VP.Refresh(false); HighlightFrames(); end);
    M.liveButton = CustomButton(f, "Live Summary: Off", 120, 24, 498, -76, function(self)
        M.live = not M.live;
        if self and self.Text then self.Text:SetText(M.live and "Live Summary: On" or "Live Summary: Off"); end
        M.liveDirty = false;
        VP.RefreshSummary(false);
    end);
    CustomButton(f, "Open Cockpit", 118, 24, 628, -76, function() VP.OpenCockpitPreview(); end);
    CustomButton(f, "Close", 72, 24, 824, -16, function() f:Hide(); end);

    local tip = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall");
    tip:SetPoint("TOPLEFT", f, "TOPLEFT", 24, -104);
    tip:SetWidth(860);
    tip:SetJustifyH("LEFT");
    tip:SetText("Opening/live mode uses the lighter summary to avoid FPS spikes. Use Copy Full manually when a real vehicle/cannon/drake/possession resource is visible; use Open Cockpit for a display-only preview.");

    local bg = CreateFrame("Frame", nil, f);
    bg:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -128);
    bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -32, 24);
    bg:SetFrameLevel(f:GetFrameLevel() + 1);
    bg:SetBackdrop({ bgFile="Interface\\ChatFrame\\ChatFrameBackground", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", tile=true, tileSize=8, edgeSize=8, insets={left=2,right=2,top=2,bottom=2} });
    bg:SetBackdropColor(0.012, 0.014, 0.018, 0.98);
    bg:SetBackdropBorderColor(0.16, 0.2, 0.26, 1);

    local scroll = CreateFrame("ScrollFrame", "ButtonForgeVehiclePossessProbeScroll", f, "UIPanelScrollFrameTemplate");
    M.scroll = scroll;
    scroll:SetPoint("TOPLEFT", bg, "TOPLEFT", 8, -8);
    scroll:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", -28, 8);
    scroll:SetFrameLevel(f:GetFrameLevel() + 3);

    local edit = CreateFrame("EditBox", "ButtonForgeVehiclePossessProbeEditBox", scroll);
    M.edit = edit;
    edit:SetMultiLine(true);
    edit:SetAutoFocus(false);
    edit:SetFontObject(ChatFontNormal);
    edit:SetWidth(825);
    edit:SetHeight(3000);
    edit:SetTextInsets(6, 6, 6, 6);
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus(); end);
    edit:SetScript("OnTextChanged", function(self)
        -- WotLK 3.3.5a EditBox does not reliably expose GetNumLines(),
        -- so count newline characters instead of calling that method.
        local lines = CountTextLines(self:GetText());
        local newHeight = math.max(3000, lines * 15 + 40);
        if math.abs((self:GetHeight() or 0) - newHeight) > 1 then
            self:SetHeight(newHeight);
        end
    end);
    scroll:SetScrollChild(edit);

    f:SetScript("OnShow", function() M.liveDirty = false; VP.RefreshSummary(false); end);
    f:SetScript("OnHide", function() ClearHighlights(); end);
    f:SetScript("OnUpdate", function(self, elapsed)
        if not M.live or not M.liveDirty then return; end
        M.liveElapsed = (M.liveElapsed or 0) + (elapsed or 0);
        if M.liveElapsed >= 2.00 then
            M.liveElapsed = 0;
            M.liveDirty = false;
            VP.RefreshSummary(false);
        end
    end);

    return f;
end

function VP.Open()
    local f = EnsureFrame();
    f:Show();
    f:Raise();
end

function VP.CopyReport()
    local f = EnsureFrame();
    f:Show();
    f:Raise();
    VP.Refresh(true);
    Print("Full report selected. Press CTRL+C to copy it.");
end

function VP.CopySummaryReport()
    local f = EnsureFrame();
    f:Show();
    f:Raise();
    VP.RefreshSummary(true);
    Print("Summary selected. Press CTRL+C to copy it.");
end

function VP.Toggle()
    local f = EnsureFrame();
    if f:IsShown() then f:Hide(); else VP.Open(); end
end

ButtonForge_OpenVehiclePossessProbe = VP.Open;
ButtonForge_ToggleVehiclePossessProbe = VP.Toggle;
ButtonForge_CopyVehiclePossessProbeReport = VP.CopyReport;
ButtonForge_CopyVehiclePossessProbeSummary = VP.CopySummaryReport;
ButtonForge_OpenVehicleCockpitPreview = VP.OpenCockpitPreview;
ButtonForge_ToggleVehicleCockpitPreview = VP.ToggleCockpitPreview;
if type(BFUtil) == "table" then
    BFUtil.BuildVehiclePossessProbeReport = VP.BuildReport;
    BFUtil.BuildVehiclePossessProbeSummary = VP.BuildSummaryReport;
    BFUtil.BuildVehicleCockpitPreview = VP.BuildCockpitPreview;
    BFUtil.OpenVehiclePossessProbe = VP.Open;
    BFUtil.OpenVehicleCockpitPreview = VP.OpenCockpitPreview;
end

local events = CreateFrame("Frame");
events:RegisterEvent("PLAYER_ENTERING_WORLD");
events:RegisterEvent("UNIT_HEALTH");
events:RegisterEvent("UNIT_MAXHEALTH");
events:RegisterEvent("UNIT_POWER");
events:RegisterEvent("UNIT_MAXPOWER");
events:RegisterEvent("UNIT_DISPLAYPOWER");
events:RegisterEvent("ACTIONBAR_PAGE_CHANGED");
events:RegisterEvent("ACTIONBAR_SLOT_CHANGED");
events:RegisterEvent("UPDATE_BONUS_ACTIONBAR");
if pcall(events.RegisterEvent, events, "UPDATE_VEHICLE_ACTIONBAR") then end
if pcall(events.RegisterEvent, events, "UNIT_ENTERED_VEHICLE") then end
if pcall(events.RegisterEvent, events, "UNIT_EXITED_VEHICLE") then end
if pcall(events.RegisterEvent, events, "UPDATE_POSSESS_BAR") then end

events:SetScript("OnEvent", function(self, event, arg1)
    -- Avoid doing a recursive full scan inside bursty vehicle/actionbar events.
    -- Live mode refreshes the lightweight summary from OnUpdate at a throttled interval.
    if M.live and M.frame and M.frame:IsShown() then M.liveDirty = true; end
    if M.cockpitFrame and M.cockpitFrame:IsShown() then M.cockpitDirty = true; end
end);

-- Slash bridge. Loaded after the main user-functions file, so this wraps the
-- current handler without replacing the rest of ButtonForge's command system.
local oldSlash = ButtonForge_BufoSlashHandler;
ButtonForge_BufoSlashHandler = function(msg, editbox)
    local raw = string.lower(tostring(msg or ""));
    raw = string.gsub(raw, "^%s+", "");
    raw = string.gsub(raw, "%s+$", "");
    if raw == "vehicleprobe" or raw == "-vehicleprobe" or raw == "vehicle probe" or raw == "-vehicle probe" or raw == "possessprobe" or raw == "-possessprobe" or raw == "specialprobe" or raw == "-specialprobe" or raw == "vp" or raw == "-vp" then
        return VP.Open();
    end
    if raw == "copyvehicleprobe" or raw == "-copyvehicleprobe" or raw == "vehicleprobereport" or raw == "-vehicleprobereport" then
        return VP.CopyReport();
    end
    if raw == "vehicleprobesummary" or raw == "-vehicleprobesummary" or raw == "copyvehicleprobesummary" or raw == "-copyvehicleprobesummary" or raw == "vpsummary" or raw == "-vpsummary" then
        return VP.CopySummaryReport();
    end
    if raw == "vehiclecockpit" or raw == "-vehiclecockpit" or raw == "vehicle cockpit" or raw == "-vehicle cockpit" or raw == "cockpit" or raw == "-cockpit" or raw == "vpcockpit" or raw == "-vpcockpit" then
        return VP.OpenCockpitPreview();
    end
    if oldSlash then return oldSlash(msg, editbox); end
end;
