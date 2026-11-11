--[[
    ButtonForge Vehicle Resource Widget for WotLK 3.3.5a
    v1.71.034: scale, opacity, footer, and position polish; still read-only and safe.

    Safety rules:
    - no action buttons
    - no keybinds
    - no SecureActionButtonTemplate usage
    - no bonus bar manipulation
    - no hiding/replacing Blizzard/Bartender vehicle UI
    - no ButtonForge bar creation or mutation
]]

local VERSION = (GetAddOnMetadata and GetAddOnMetadata("ButtonForge", "X-Fork-Version")) or "1.72.002";
local W = {};
ButtonForgeVehicleResourceWidget = W;

local POWER_NAMES = {
    [0] = "MANA",
    [1] = "RAGE",
    [2] = "FOCUS",
    [3] = "ENERGY",
    [4] = "HAPPINESS",
    [5] = "RUNES",
    [6] = "RUNIC_POWER",
};

local CONTROL_SPELL_HINTS = {
    { needle = "mind control", key = "mind-control", label = "Mind Control", class = "spell-control" },
    { needle = "eyes of the beast", key = "eyes-of-the-beast", label = "Eyes of the Beast", class = "pet-control" },
    { needle = "eye of kilrogg", key = "eye-of-kilrogg", label = "Eye of Kilrogg", class = "pet-control" },
    { needle = "the eye of acherus", key = "eye-of-acherus", label = "The Eye of Acherus", class = "spell-control" },
    { needle = "control undead", key = "control-undead", label = "Control Undead", class = "spell-control" },
    { needle = "enslave demon", key = "enslave-demon", label = "Enslave Demon", class = "spell-control" },
};

local frame, eventFrame;
local updateElapsed = 0;
local updateDirty = true;
local pollInterval = 2;
local lastActiveSnapshot = nil;
local Settings;

local function Print(msg, r, g, b)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("ButtonForge Vehicle Resource: "..tostring(msg), r or 0.7, g or 1, b or 0.2);
    end
end

local function SafeCall(fn, ...)
    if type(fn) ~= "function" then return nil; end
    local ok, a, b, c, d, e = pcall(fn, ...);
    if ok then return a, b, c, d, e; end
    return nil;
end

local function CallGlobal(name, ...)
    if type(_G[name]) ~= "function" then return nil; end
    return SafeCall(_G[name], ...);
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
        return string.format("%.1f", v);
    end
    return tostring(v);
end

local function Percent(current, maximum)
    current = tonumber(current or 0) or 0;
    maximum = tonumber(maximum or 0) or 0;
    if maximum <= 0 then return nil; end
    local pct = (current / maximum) * 100;
    if pct < 0 then pct = 0; end
    if pct > 100 then pct = 100; end
    if current > 0 and pct > 0 and pct < 100 then return math.ceil(pct); end
    return math.floor(pct + 0.5);
end

local function PercentText(current, maximum)
    local p = Percent(current, maximum);
    if not p then return "n/a"; end
    return tostring(p).."%";
end

local function AmountText(current, maximum)
    return Num(current).."/"..Num(maximum).." ("..PercentText(current, maximum)..")";
end

local function ShortAmountText(current, maximum)
    local p = Percent(current, maximum);
    if not p then return "n/a"; end
    return Num(current).."/"..Num(maximum).."  "..tostring(p).."%";
end

local function ClampMode(mode)
    mode = string.lower(tostring(mode or "full"));
    if mode ~= "compact" then mode = "full"; end
    return mode;
end

local function ClampScale(scale)
    scale = tonumber(scale) or 1;
    if scale < 0.5 then scale = 0.5; end
    if scale > 2.0 then scale = 2.0; end
    return scale;
end

local function ClampOpacity(opacity)
    opacity = tonumber(opacity) or 0.88;
    if opacity < 0.35 then opacity = 0.35; end
    if opacity > 1.0 then opacity = 1.0; end
    return opacity;
end

local function OpacityLabel(opacity)
    opacity = ClampOpacity(opacity);
    if opacity <= 0.60 then return "Low"; end
    if opacity >= 0.98 then return "High"; end
    return "Normal";
end

local function OpacityValueForLabel(label)
    label = string.lower(tostring(label or "normal"));
    if label == "low" then return 0.55; end
    if label == "high" then return 1.0; end
    return 0.88;
end

local function ApplyHPColor(bar, current, maximum)
    if not bar or not bar.SetStatusBarColor then return; end
    local p = Percent(current, maximum);
    if not p then
        bar:SetStatusBarColor(0.35, 0.35, 0.35, 1);
    elseif p <= 20 then
        bar:SetStatusBarColor(0.90, 0.10, 0.10, 1);
    elseif p <= 50 then
        bar:SetStatusBarColor(0.95, 0.70, 0.10, 1);
    else
        bar:SetStatusBarColor(0.10, 0.85, 0.10, 1);
    end
end

local function HasMeaningfulPower(data)
    if not data then return false; end
    local pmax = tonumber(data.powerMax or 0) or 0;
    local pval = tonumber(data.power or 0) or 0;
    return pmax > 0 or pval > 0;
end

local function DisplayPowerName(token, compact)
    local t = tostring(token or "Resource");
    if t == "" or t == "n/a" then t = "Resource"; end
    if t == "RUNIC_POWER" then return compact and "RP" or "RUNIC POWER"; end
    if t == "HAPPINESS" then return compact and "HAPPY" or "HAPPINESS"; end
    return t;
end

local function SamplePreviewData()
    return {
        unit = "preview",
        exists = true,
        name = "Sample Vehicle",
        hp = 100,
        hpMax = 100,
        power = 0,
        powerMax = 0,
        powerType = "",
        previewSample = true,
    };
end

local function ResizeForState(mode, hasPower)
    if not frame then return; end
    mode = ClampMode(mode);
    local sizeKey = mode..":"..tostring(hasPower);
    if frame.BFSizeKey == sizeKey then return; end
    frame.BFSizeKey = sizeKey;
    if mode == "compact" then
        -- Compact mode has two real layouts now:
        -- 1 row for simple HP-only vehicles, 2 rows for pet/control resources.
        frame:SetWidth(315);
        if hasPower then frame:SetHeight(66); else frame:SetHeight(48); end
        return;
    end
    frame:SetWidth(360);
    if hasPower then frame:SetHeight(102); else frame:SetHeight(80); end
end

local function ApplyLayout(mode, hasPower)
    if not frame then return; end
    mode = ClampMode(mode);
    local cfg = Settings();
    local showFooter = cfg.FooterVisible ~= false;
    local layoutKey = mode..":"..tostring(hasPower)..":"..tostring(showFooter);
    if frame.BFLayoutKey == layoutKey then return; end
    frame.BFLayoutKey = layoutKey;

    frame.Title:ClearAllPoints();
    frame.Badge:ClearAllPoints();
    frame.State:ClearAllPoints();
    frame.HPLabel:ClearAllPoints();
    frame.HPBar:ClearAllPoints();
    frame.PowerLabel:ClearAllPoints();
    frame.PowerBar:ClearAllPoints();
    frame.Footer:ClearAllPoints();

    if mode == "compact" then
        frame.Title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -7);
        frame.Title:SetWidth(215);
        frame.Title:SetJustifyH("LEFT");

        frame.Badge:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -8);
        frame.Badge:SetWidth(70);
        frame.Badge:SetJustifyH("RIGHT");

        frame.State:Hide();
        frame.Footer:Hide();

        frame.HPLabel:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -25);
        frame.HPLabel:SetWidth(44);
        frame.HPLabel:SetJustifyH("LEFT");
        frame.HPLabel:SetText("HP");
        frame.HPLabel:Show();

        frame.HPBar:SetPoint("LEFT", frame.HPLabel, "RIGHT", 8, 0);
        frame.HPBar:SetWidth(245);
        frame.HPBar:SetHeight(10);
        frame.HPBar:Show();

        if hasPower then
            frame.PowerLabel:SetPoint("TOPLEFT", frame.HPLabel, "BOTTOMLEFT", 0, -6);
            frame.PowerLabel:SetWidth(44);
            frame.PowerLabel:SetJustifyH("LEFT");
            frame.PowerLabel:Show();

            frame.PowerBar:SetPoint("LEFT", frame.PowerLabel, "RIGHT", 8, 0);
            frame.PowerBar:SetWidth(245);
            frame.PowerBar:SetHeight(10);
            frame.PowerBar:Show();
        else
            frame.PowerLabel:Hide();
            frame.PowerBar:Hide();
        end
        return;
    end

    frame.Title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -8);
    frame.Title:SetWidth(250);
    frame.Title:SetJustifyH("LEFT");

    frame.Badge:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -9);
    frame.Badge:SetWidth(80);
    frame.Badge:SetJustifyH("RIGHT");

    frame.State:SetPoint("TOPLEFT", frame.Title, "BOTTOMLEFT", 0, -2);
    frame.State:SetJustifyH("LEFT");
    frame.State:Show();

    frame.HPLabel:SetPoint("TOPLEFT", frame.State, "BOTTOMLEFT", 0, -8);
    frame.HPLabel:SetWidth(64);
    frame.HPLabel:SetJustifyH("LEFT");
    frame.HPLabel:SetText("HP");
    frame.HPLabel:Show();

    frame.HPBar:SetPoint("LEFT", frame.HPLabel, "RIGHT", 8, 0);
    frame.HPBar:SetWidth(260);
    frame.HPBar:SetHeight(12);
    frame.HPBar:Show();

    frame.PowerLabel:SetPoint("TOPLEFT", frame.HPLabel, "BOTTOMLEFT", 0, -9);
    frame.PowerLabel:SetWidth(64);
    frame.PowerLabel:SetJustifyH("LEFT");
    frame.PowerBar:SetPoint("LEFT", frame.PowerLabel, "RIGHT", 8, 0);
    frame.PowerBar:SetWidth(260);
    frame.PowerBar:SetHeight(12);

    frame.Footer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, 7);
    frame.Footer:SetWidth(340);
    frame.Footer:SetJustifyH("LEFT");
    if showFooter then frame.Footer:Show(); else frame.Footer:Hide(); end
end

Settings = function()
    ButtonForgeSave = ButtonForgeSave or {};
    if type(ButtonForgeSave.VehicleResourceWidget) ~= "table" then ButtonForgeSave.VehicleResourceWidget = {}; end
    local cfg = ButtonForgeSave.VehicleResourceWidget;
    if cfg.Enabled == nil then cfg.Enabled = true; end
    if cfg.Locked == nil then cfg.Locked = false; end
    if cfg.Preview == nil then cfg.Preview = false; end
    if cfg.Mode == nil then cfg.Mode = "full"; end
    cfg.Mode = ClampMode(cfg.Mode);
    if cfg.X == nil then cfg.X = 0; end
    if cfg.Y == nil then cfg.Y = 170; end
    if cfg.Scale == nil then cfg.Scale = 1; end
    cfg.Scale = ClampScale(cfg.Scale);
    if cfg.Opacity == nil then cfg.Opacity = 0.88; end
    cfg.Opacity = ClampOpacity(cfg.Opacity);
    if cfg.FooterVisible == nil then cfg.FooterVisible = true; end
    if cfg.ShowVehicles == nil then cfg.ShowVehicles = true; end
    if cfg.ShowControls == nil then cfg.ShowControls = true; end
    if cfg.AutoHide == nil then cfg.AutoHide = true; end
    return cfg;
end

local function UnitExistsSafe(unit)
    if type(UnitExists) == "function" then return SafeCall(UnitExists, unit); end
    if unit == "player" and type(UnitName) == "function" then return SafeCall(UnitName, unit) ~= nil; end
    return nil;
end

local function ReadUnit(unit)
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

local function ResourceLooksUsable(data)
    if not data then return false; end
    if data.exists == false then return false; end
    return (tonumber(data.hpMax or 0) or 0) > 0 or (tonumber(data.hp or 0) or 0) > 0 or (tonumber(data.powerMax or 0) or 0) > 0;
end

local function Method(obj, method, ...)
    if not obj then return nil; end
    local ok, fn = pcall(function() return obj[method]; end);
    if not ok or type(fn) ~= "function" then return nil; end
    return SafeCall(fn, obj, ...);
end

local function ReadStatusBar(name)
    local bar = _G[name];
    if not bar then return nil; end
    local shown = Method(bar, "IsShown");
    local visible = Method(bar, "IsVisible");
    local w = tonumber(Method(bar, "GetWidth") or 0) or 0;
    local h = tonumber(Method(bar, "GetHeight") or 0) or 0;
    if not (shown == true or visible == true) then return nil; end
    if w <= 1 or h <= 1 then return nil; end
    local minv, maxv = Method(bar, "GetMinMaxValues");
    local val = Method(bar, "GetValue");
    maxv = tonumber(maxv or 0) or 0;
    val = tonumber(val or 0) or 0;
    if maxv <= 0 then return nil; end
    return { value = val, max = maxv };
end

local function Lower(s) return string.lower(tostring(s or "")); end

local function MatchControlSpellName(name)
    local lowered = Lower(name);
    if lowered == "" then return nil; end
    for i = 1, #CONTROL_SPELL_HINTS do
        local entry = CONTROL_SPELL_HINTS[i];
        if string.find(lowered, entry.needle, 1, true) then return entry, tostring(name); end
    end
    return nil;
end

local function ScanAuraNames(unit, helpful)
    local out = {};
    if type(UnitAura) == "function" then
        for i = 1, 40 do
            local name = SafeCall(UnitAura, unit, i, helpful and "HELPFUL" or "HARMFUL");
            if not name then break; end
            table.insert(out, name);
        end
    elseif helpful and type(UnitBuff) == "function" then
        for i = 1, 40 do local name = SafeCall(UnitBuff, unit, i); if not name then break; end table.insert(out, name); end
    elseif (not helpful) and type(UnitDebuff) == "function" then
        for i = 1, 40 do local name = SafeCall(UnitDebuff, unit, i); if not name then break; end table.insert(out, name); end
    end
    return out;
end

local function DetectControlSpellHint()
    local name = nil;
    if type(UnitChannelInfo) == "function" then
        name = SafeCall(UnitChannelInfo, "player");
        local entry, spell = MatchControlSpellName(name);
        if entry then return { key = entry.key, label = entry.label, class = entry.class, spell = spell, source = "player channel" }; end
    end
    if type(UnitCastingInfo) == "function" then
        name = SafeCall(UnitCastingInfo, "player");
        local entry, spell = MatchControlSpellName(name);
        if entry then return { key = entry.key, label = entry.label, class = entry.class, spell = spell, source = "player cast" }; end
    end
    local units = { "player", "pet", "target", "focus" };
    for u = 1, #units do
        local unit = units[u];
        local helpful = ScanAuraNames(unit, true);
        for i = 1, #helpful do
            local entry, spell = MatchControlSpellName(helpful[i]);
            if entry then return { key = entry.key, label = entry.label, class = entry.class, spell = spell, source = unit.." buff" }; end
        end
        local harmful = ScanAuraNames(unit, false);
        for i = 1, #harmful do
            local entry, spell = MatchControlSpellName(harmful[i]);
            if entry then return { key = entry.key, label = entry.label, class = entry.class, spell = spell, source = unit.." debuff" }; end
        end
    end
    return nil;
end

local function ControlHintText(hint)
    if not hint then return "none"; end
    local spell = hint.spell and hint.spell ~= "" and (" ("..tostring(hint.spell)..")") or "";
    return tostring(hint.label or hint.key or "control spell")..spell.." via "..tostring(hint.source or "unknown");
end

local function CaptureState()
    local state = {};
    state.vehicle = ReadUnit("vehicle");
    state.pet = ReadUnit("pet");
    state.player = ReadUnit("player");
    state.hint = DetectControlSpellHint();
    state.inVehicle = IsTrueish(CallGlobal("UnitInVehicle", "player"));
    state.hasVehicleUI = IsTrueish(CallGlobal("UnitHasVehicleUI", "player"));
    state.canExit = IsTrueish(CallGlobal("CanExitVehicle"));
    state.offset = tonumber(CallGlobal("GetBonusBarOffset") or 0) or 0;

    local vehicleUsable = ResourceLooksUsable(state.vehicle);
    local petUsable = ResourceLooksUsable(state.pet);
    local explicitVehicle = state.inVehicle or state.hasVehicleUI or state.canExit or vehicleUsable;

    if explicitVehicle then
        state.kind = "vehicle";
        state.label = "Vehicle";
        state.source = vehicleUsable and "vehicle" or "vehicle state";
        state.data = vehicleUsable and state.vehicle or nil;
    elseif state.hint and state.hint.class == "spell-control" then
        state.kind = "spell-control";
        state.label = state.hint.label or "Spell control";
        state.source = petUsable and "pet fallback" or "control hint";
        state.data = petUsable and state.pet or nil;
    elseif state.hint and state.hint.class == "pet-control" then
        state.kind = "pet-control";
        state.label = state.hint.label or "Pet control";
        state.source = petUsable and "pet fallback" or "control hint";
        state.data = petUsable and state.pet or nil;
    else
        -- Deliberately do not treat a normal pet as active.  That was the path
        -- that made the experimental bar too broad.  This widget only displays
        -- pet resources when a known control spell hints that the pet unit is
        -- actually the controlled entity.
        state.kind = "inactive";
        state.label = "Inactive";
        state.source = "none";
        state.data = nil;
    end

    if state.kind == "vehicle" and not state.data then
        local hb = ReadStatusBar("VehicleMenuBarHealthBar");
        if hb then
            state.data = { unit = "vehicle-frame", exists = true, name = "Vehicle", hp = hb.value, hpMax = hb.max, power = 0, powerMax = 0, powerType = "" };
            state.source = "VehicleMenuBarHealthBar";
        end
    end

    state.active = state.kind ~= "inactive";
    return state;
end

local function StateAutoShowAllowed(cfg, state)
    if not state or state.active ~= true then return false; end
    if state.kind == "vehicle" then return cfg.ShowVehicles ~= false; end
    return cfg.ShowControls ~= false;
end

local function CopyData(data)
    if type(data) ~= "table" then return nil; end
    local out = {};
    for k, v in pairs(data) do out[k] = v; end
    return out;
end

local function CopyStateSnapshot(state)
    if type(state) ~= "table" then return nil; end
    local out = {};
    for k, v in pairs(state) do out[k] = v; end
    out.data = CopyData(state.data);
    out.vehicle = CopyData(state.vehicle);
    out.pet = CopyData(state.pet);
    out.player = CopyData(state.player);
    out.hint = CopyData(state.hint);
    out.stale = false;
    return out;
end

local function ApplyPosition()
    if not frame then return; end
    local cfg = Settings();
    frame:SetScale(tonumber(cfg.Scale) or 1);
    frame:ClearAllPoints();
    frame:SetPoint("CENTER", UIParent, "CENTER", tonumber(cfg.X) or 0, tonumber(cfg.Y) or 170);
end

local function SavePosition()
    if not frame or not UIParent then return; end
    local cx, cy = frame:GetCenter();
    local ux, uy = UIParent:GetCenter();
    if cx and cy and ux and uy then
        local cfg = Settings();
        cfg.X = math.floor((cx - ux) + 0.5);
        cfg.Y = math.floor((cy - uy) + 0.5);
    end
end

local function ApplyWidgetAppearance()
    if not frame or not frame.SetBackdropColor then return; end
    local cfg = Settings();
    if frame.BFMouseLocked ~= cfg.Locked then
        frame.BFMouseLocked = cfg.Locked;
        if cfg.Locked and frame.StopMovingOrSizing then frame:StopMovingOrSizing(); end
        frame:EnableMouse(not cfg.Locked);
        frame:SetMovable(not cfg.Locked);
    end
    local opacity = ClampOpacity(cfg.Opacity);
    local appearanceKey = tostring(cfg.Locked)..":"..tostring(opacity);
    if frame.BFAppearanceKey == appearanceKey then return; end
    frame.BFAppearanceKey = appearanceKey;
    frame:SetBackdropColor(0.02, 0.02, 0.02, opacity);
    if cfg.Locked then
        frame:SetBackdropBorderColor(0.35, 0.35, 0.35, 0.95);
    else
        frame:SetBackdropBorderColor(0.55, 0.43, 0.10, 1);
    end
end

local function SetStatusBar(bar, text, current, maximum, shortText)
    current = tonumber(current or 0) or 0;
    maximum = tonumber(maximum or 0) or 0;
    if maximum <= 0 then
        bar:SetMinMaxValues(0, 1);
        bar:SetValue(0);
        text:SetText("n/a");
        return nil;
    end
    if current < 0 then current = 0; end
    if current > maximum then current = maximum; end
    bar:SetMinMaxValues(0, maximum);
    bar:SetValue(current);
    text:SetText(shortText and ShortAmountText(current, maximum) or AmountText(current, maximum));
    return Percent(current, maximum);
end

local function CreateWidget()
    if frame or not UIParent then return; end
    frame = CreateFrame("Frame", "ButtonForgeVehicleResourceWidgetFrame", UIParent);
    frame:SetWidth(340);
    frame:SetHeight(78);
    frame:SetFrameStrata("MEDIUM");
    frame:SetMovable(true);
    frame:EnableMouse(true);
    frame:RegisterForDrag("LeftButton");
    frame:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 }
    });
    frame:SetBackdropColor(0.02, 0.02, 0.02, 0.88);
    frame:SetBackdropBorderColor(0.55, 0.43, 0.10, 1);

    frame.Title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal");
    frame.Title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -8);
    frame.Title:SetText("ButtonForge Vehicle Resource");

    frame.Badge = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall");
    frame.Badge:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -9);
    frame.Badge:SetText("read-only");

    frame.State = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
    frame.State:SetPoint("TOPLEFT", frame.Title, "BOTTOMLEFT", 0, -2);
    frame.State:SetJustifyH("LEFT");
    frame.State:SetText("inactive");

    frame.HPLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall");
    frame.HPLabel:SetPoint("TOPLEFT", frame.State, "BOTTOMLEFT", 0, -8);
    frame.HPLabel:SetText("HP");

    frame.HPBar = CreateFrame("StatusBar", nil, frame);
    frame.HPBar:SetPoint("LEFT", frame.HPLabel, "RIGHT", 54, 0);
    frame.HPBar:SetWidth(230);
    frame.HPBar:SetHeight(12);
    frame.HPBar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar");
    frame.HPBar:SetStatusBarColor(0.1, 0.85, 0.1, 1);
    frame.HPBar.bg = frame.HPBar:CreateTexture(nil, "BACKGROUND");
    frame.HPBar.bg:SetAllPoints(frame.HPBar);
    frame.HPBar.bg:SetTexture("Interface\\TargetingFrame\\UI-StatusBar");
    frame.HPBar.bg:SetVertexColor(0.08, 0.18, 0.08, 0.8);
    frame.HPText = frame.HPBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
    frame.HPText:SetPoint("CENTER", frame.HPBar, "CENTER", 0, 0);

    frame.PowerLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall");
    frame.PowerLabel:SetPoint("TOPLEFT", frame.HPLabel, "BOTTOMLEFT", 0, -9);
    frame.PowerLabel:SetText("Resource");

    frame.PowerBar = CreateFrame("StatusBar", nil, frame);
    frame.PowerBar:SetPoint("LEFT", frame.PowerLabel, "RIGHT", 20, 0);
    frame.PowerBar:SetWidth(230);
    frame.PowerBar:SetHeight(12);
    frame.PowerBar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar");
    frame.PowerBar:SetStatusBarColor(0.15, 0.35, 1, 1);
    frame.PowerBar.bg = frame.PowerBar:CreateTexture(nil, "BACKGROUND");
    frame.PowerBar.bg:SetAllPoints(frame.PowerBar);
    frame.PowerBar.bg:SetTexture("Interface\\TargetingFrame\\UI-StatusBar");
    frame.PowerBar.bg:SetVertexColor(0.05, 0.08, 0.18, 0.8);
    frame.PowerText = frame.PowerBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
    frame.PowerText:SetPoint("CENTER", frame.PowerBar, "CENTER", 0, 0);

    frame.Footer = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall");
    frame.Footer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, 7);
    frame.Footer:SetText("Read-only: no buttons, no keybinds.");

    frame:SetScript("OnDragStart", function(self)
        if Settings().Locked then return; end
        self:StartMoving();
    end);
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing();
        SavePosition();
    end);
    frame:SetScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP");
            GameTooltip:AddLine("ButtonForge Vehicle Resource", 0.7, 1, 0.2);
            GameTooltip:AddLine("Display-only resource widget. It cannot cast, bind keys, or change bars.", 1, 1, 1);
            if not Settings().Locked then GameTooltip:AddLine("Drag to move. /bufo -vehiclewidget lock to lock.", 0.5, 0.7, 1); end
            GameTooltip:Show();
        end
    end);
    frame:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide(); end end);

    ApplyPosition();
    ApplyWidgetAppearance();
end

local function UpdateWidget(force)
    local cfg = Settings();
    updateElapsed = 0; updateDirty = false;
    pollInterval = 2;
    if not cfg.Enabled then
        if frame then frame:Hide(); end
        return;
    end
    CreateWidget();
    if not frame then return; end
    ApplyWidgetAppearance();

    local state = CaptureState();
    local autoAllowed = StateAutoShowAllowed(cfg, state);
    if autoAllowed then
        lastActiveSnapshot = CopyStateSnapshot(state);
    elseif state.active then
        -- A real state exists, but the user disabled this class. Do not keep an
        -- older sticky state visible over it.
        lastActiveSnapshot = nil;
    end

    local sticky = false;
    if (not cfg.AutoHide) and (not cfg.Preview) and (not autoAllowed) and lastActiveSnapshot then
        state = CopyStateSnapshot(lastActiveSnapshot) or state;
        if state then state.stale = true; end
        sticky = true;
    end

    local shouldShow = cfg.Preview or autoAllowed or sticky;
    if shouldShow then pollInterval = 0.25; end
    if not shouldShow then
        frame:Hide();
        return;
    end

    local preview = cfg.Preview and not autoAllowed;
    local data = state.data;
    if preview then data = SamplePreviewData(); end
    local hasPower = HasMeaningfulPower(data) and not (data and data.previewSample);
    local mode = ClampMode(cfg.Mode);
    local compact = mode == "compact";
    ResizeForState(mode, hasPower);
    ApplyLayout(mode, hasPower);

    frame:Show();

    if compact then
        if data then
            frame.Title:SetText(tostring(data.name or state.label or "Vehicle"));
            frame.Badge:SetText(PercentText(data.hp, data.hpMax));
        else
            frame.Title:SetText("Vehicle Resource");
            frame.Badge:SetText("n/a");
        end
    else
        frame.Title:SetText(preview and "Vehicle Resource Preview" or "ButtonForge Vehicle Resource");
        frame.Badge:SetText(preview and "sample" or "read-only");
    end

    if data then
        if not compact then
            if preview then
                frame.State:SetText("Sample Vehicle");
            else
                frame.State:SetText(tostring(state.label)..": "..tostring(data.name or "unknown"));
            end
        end
        SetStatusBar(frame.HPBar, frame.HPText, data.hp, data.hpMax, compact);
        ApplyHPColor(frame.HPBar, data.hp, data.hpMax);

        if hasPower then
            frame.PowerLabel:SetText(DisplayPowerName(data.powerType, compact));
            frame.PowerLabel:Show(); frame.PowerBar:Show();
            SetStatusBar(frame.PowerBar, frame.PowerText, data.power, data.powerMax, compact);
        else
            frame.PowerLabel:Hide(); frame.PowerBar:Hide();
        end
    else
        if not compact then
            frame.State:SetText(tostring(state.label)..": no readable unit yet");
        end
        SetStatusBar(frame.HPBar, frame.HPText, 0, 0, compact);
        ApplyHPColor(frame.HPBar, 0, 0);
        frame.PowerLabel:Hide(); frame.PowerBar:Hide();
    end

    if not compact and cfg.FooterVisible ~= false then
        if preview then
            frame.Footer:SetText("Preview only. Hidden automatically during normal play.");
        elseif state.stale then
            frame.Footer:SetText("Last active state. Auto-hide is off.");
        else
            local exitText = "State: "..tostring(state.kind);
            if state.kind == "vehicle" then
                exitText = "Exit: "..(state.canExit and "yes" or "no/unknown").."   Offset: "..tostring(state.offset or 0);
            elseif state.hint then
                exitText = exitText.."   Hint: "..tostring(state.hint.label or state.hint.key or "control");
            end
            frame.Footer:SetText(exitText);
        end
    end
end

local function Status()
    local cfg = Settings();
    local state = CaptureState();
    local visible = frame and frame:IsShown() and true or false;
    Print("version="..VERSION.." enabled="..tostring(cfg.Enabled ~= false).." preview="..tostring(cfg.Preview == true).." visible="..tostring(visible).." locked="..tostring(cfg.Locked == true).." mode="..tostring(cfg.Mode or "full").." scale="..tostring(cfg.Scale or 1).." opacity="..OpacityLabel(cfg.Opacity).." footer="..tostring(cfg.FooterVisible ~= false));
    Print("vehicles="..tostring(cfg.ShowVehicles ~= false).." controls="..tostring(cfg.ShowControls ~= false).." autoHide="..tostring(cfg.AutoHide ~= false).." state="..tostring(state.kind).." active="..tostring(state.active));
    Print("source="..tostring(state.source).." offset="..tostring(state.offset or 0).." canExit="..tostring(state.canExit).." x="..tostring(cfg.X or 0).." y="..tostring(cfg.Y or 0));
    if state.data then
        local powerText = HasMeaningfulPower(state.data) and (" Power="..AmountText(state.data.power, state.data.powerMax).." "..tostring(state.data.powerType or "")) or " Power=none";
        Print(tostring(state.label).."="..tostring(state.data.name).." HP="..AmountText(state.data.hp, state.data.hpMax)..powerText);
    else
        Print("resource unit: none readable; inactive preview uses a clean sample only when preview=true.");
    end
    if state.hint then Print("hint="..ControlHintText(state.hint)); end
end

function W.Update(force) UpdateWidget(force); end
function W.Status() Status(); end
function W.GetInfo()
    local cfg = Settings();
    local state = CaptureState();
    local visible = frame and frame:IsShown() and true or false;
    return {
        version = VERSION,
        enabled = cfg.Enabled ~= false,
        preview = cfg.Preview == true,
        visible = visible,
        locked = cfg.Locked == true,
        mode = tostring(cfg.Mode or "full"),
        scale = cfg.Scale or 1,
        opacity = cfg.Opacity or 0.88,
        opacityLabel = OpacityLabel(cfg.Opacity),
        footerVisible = cfg.FooterVisible ~= false,
        x = cfg.X or 0,
        y = cfg.Y or 0,
        state = tostring(state.kind or "inactive"),
        active = state.active == true,
        source = tostring(state.source or "none"),
        offset = state.offset or 0,
        canExit = state.canExit == true,
        showVehicles = cfg.ShowVehicles ~= false,
        showControls = cfg.ShowControls ~= false,
        autoHide = cfg.AutoHide ~= false,
    };
end
function W.ShowPreview()
    Settings().Enabled = true;
    Settings().Preview = true;
    UpdateWidget(true);
    Print("preview on. Use /bufo -vehiclewidget hide to leave preview.");
end
function W.HidePreview()
    Settings().Preview = false;
    UpdateWidget(true);
    Print("preview off.");
end
function W.TogglePreview()
    local cfg = Settings();
    cfg.Enabled = true;
    cfg.Preview = not cfg.Preview;
    UpdateWidget(true);
    Print("preview "..(cfg.Preview and "on" or "off")..".");
end
function W.SetEnabled(enabled)
    Settings().Enabled = enabled and true or false;
    if not enabled and frame then frame:Hide(); end
    UpdateWidget(true);
    Print("widget "..(enabled and "enabled" or "disabled")..".");
end
function W.SetLocked(locked)
    Settings().Locked = locked and true or false;
    ApplyWidgetAppearance();
    Print("widget "..(locked and "locked" or "unlocked")..".");
end
function W.ResetPosition()
    local cfg = Settings();
    cfg.X = 0; cfg.Y = 170;
    ApplyPosition(); UpdateWidget(true);
    Print("position reset.");
end
function W.SetScale(scale)
    scale = tonumber(scale);
    if not scale or scale <= 0 then Print("Usage: /bufo -vehiclewidget scale 1.0", 1, 0.4, 0.2); return; end
    scale = ClampScale(scale);
    Settings().Scale = scale;
    ApplyPosition(); UpdateWidget(true);
    Print("scale="..string.format("%.2f", scale));
end
function W.NudgeScale(delta)
    delta = tonumber(delta or 0) or 0;
    local cfg = Settings();
    W.SetScale((tonumber(cfg.Scale) or 1) + delta);
end
function W.ResetScale()
    W.SetScale(1);
end
function W.SetOpacity(opacity)
    local value = nil;
    local lowered = string.lower(tostring(opacity or ""));
    if lowered == "low" or lowered == "normal" or lowered == "high" then
        value = OpacityValueForLabel(lowered);
    else
        value = tonumber(opacity);
    end
    if not value then Print("Usage: /bufo -vehiclewidget opacity low|normal|high|0.35-1", 1, 0.4, 0.2); return; end
    value = ClampOpacity(value);
    Settings().Opacity = value;
    ApplyWidgetAppearance(); UpdateWidget(true);
    Print("opacity="..OpacityLabel(value));
end
function W.CycleOpacity()
    local label = OpacityLabel(Settings().Opacity);
    if label == "Low" then W.SetOpacity("normal"); elseif label == "Normal" then W.SetOpacity("high"); else W.SetOpacity("low"); end
end
function W.SetFooterVisible(enabled)
    Settings().FooterVisible = enabled and true or false;
    UpdateWidget(true);
    Print("footer="..tostring(Settings().FooterVisible ~= false));
end
function W.ToggleFooter()
    local cfg = Settings();
    W.SetFooterVisible(not (cfg.FooterVisible ~= false));
end
function W.SetMode(mode)
    mode = ClampMode(mode);
    Settings().Mode = mode;
    UpdateWidget(true);
    Print("mode="..mode..". Use /bufo -vehiclewidget full or compact.");
end
function W.SetShowVehicles(enabled)
    Settings().ShowVehicles = enabled and true or false;
    if not enabled and lastActiveSnapshot and lastActiveSnapshot.kind == "vehicle" then lastActiveSnapshot = nil; end
    UpdateWidget(true);
    Print("show vehicles="..tostring(Settings().ShowVehicles));
end
function W.SetShowControls(enabled)
    Settings().ShowControls = enabled and true or false;
    if not enabled and lastActiveSnapshot and lastActiveSnapshot.kind ~= "vehicle" then lastActiveSnapshot = nil; end
    UpdateWidget(true);
    Print("show controls="..tostring(Settings().ShowControls));
end
function W.SetAutoHide(enabled)
    Settings().AutoHide = enabled and true or false;
    if enabled then lastActiveSnapshot = nil; end
    UpdateWidget(true);
    Print("auto-hide="..tostring(Settings().AutoHide));
end

ButtonForge_OpenVehicleResourceWidget = function() W.ShowPreview(); end
ButtonForge_HideVehicleResourceWidget = function() W.HidePreview(); end
ButtonForge_ToggleVehicleResourceWidget = function() W.TogglePreview(); end
ButtonForge_VehicleResourceWidgetStatus = function() W.Status(); end
ButtonForge_VehicleResourceWidgetInfo = function() return W.GetInfo(); end
ButtonForge_VehicleResourceWidgetCompact = function() W.SetMode("compact"); end
ButtonForge_VehicleResourceWidgetFull = function() W.SetMode("full"); end
ButtonForge_VehicleResourceWidgetToggleLock = function() local cfg = Settings(); W.SetLocked(not cfg.Locked); end
ButtonForge_VehicleResourceWidgetReset = function() W.ResetPosition(); end
ButtonForge_VehicleResourceWidgetScaleDown = function() W.NudgeScale(-0.10); end
ButtonForge_VehicleResourceWidgetScaleUp = function() W.NudgeScale(0.10); end
ButtonForge_VehicleResourceWidgetResetScale = function() W.ResetScale(); end
ButtonForge_VehicleResourceWidgetCycleOpacity = function() W.CycleOpacity(); end
ButtonForge_VehicleResourceWidgetToggleFooter = function() W.ToggleFooter(); end
ButtonForge_VehicleResourceWidgetSetOpacity = function(opacity) W.SetOpacity(opacity); end
ButtonForge_VehicleResourceWidgetSetFooter = function(enabled) W.SetFooterVisible(enabled); end
ButtonForge_VehicleResourceWidgetToggleVehicles = function() local cfg = Settings(); W.SetShowVehicles(not (cfg.ShowVehicles ~= false)); end
ButtonForge_VehicleResourceWidgetToggleControls = function() local cfg = Settings(); W.SetShowControls(not (cfg.ShowControls ~= false)); end
ButtonForge_VehicleResourceWidgetToggleAutoHide = function() local cfg = Settings(); W.SetAutoHide(not (cfg.AutoHide ~= false)); end
ButtonForge_VehicleResourceWidgetSetVehicles = function(enabled) W.SetShowVehicles(enabled); end
ButtonForge_VehicleResourceWidgetSetControls = function(enabled) W.SetShowControls(enabled); end
ButtonForge_VehicleResourceWidgetSetAutoHide = function(enabled) W.SetAutoHide(enabled); end

local function Tokenize(msg)
    local tokens = {};
    for token in string.gmatch(tostring(msg or ""), "%S+") do table.insert(tokens, token); end
    return tokens;
end

local function HandleSlash(msg)
    local t = Tokenize(msg);
    local cmd = string.lower(tostring(t[1] or ""));
    if cmd ~= "-vehiclewidget" and cmd ~= "-vehicleresource" and cmd ~= "-resourcewidget" and cmd ~= "-vehiclehp" then return false; end
    local sub = string.lower(tostring(t[2] or "toggle"));
    if sub == "on" or sub == "enable" or sub == "enabled" then W.SetEnabled(true); return true; end
    if sub == "off" or sub == "disable" or sub == "disabled" then W.SetEnabled(false); return true; end
    if sub == "toggle" then W.SetEnabled(not Settings().Enabled); return true; end
    if sub == "show" or sub == "open" then W.ShowPreview(); return true; end
    if sub == "hide" or sub == "close" then W.HidePreview(); return true; end
    if sub == "preview" then W.TogglePreview(); return true; end
    if sub == "lock" then W.SetLocked(true); return true; end
    if sub == "unlock" then W.SetLocked(false); return true; end
    if sub == "reset" or sub == "resetpos" then W.ResetPosition(); return true; end
    if sub == "scale" then W.SetScale(t[3]); return true; end
    if sub == "smaller" or sub == "scale-down" or sub == "scaledown" then W.NudgeScale(-0.10); return true; end
    if sub == "bigger" or sub == "scale-up" or sub == "scaleup" then W.NudgeScale(0.10); return true; end
    if sub == "resetscale" or sub == "scale-reset" then W.ResetScale(); return true; end
    if sub == "opacity" or sub == "alpha" then W.SetOpacity(t[3] or "normal"); return true; end
    if sub == "footer" then
        local v = string.lower(tostring(t[3] or "toggle"));
        if v == "on" or v == "true" or v == "1" then W.SetFooterVisible(true); elseif v == "off" or v == "false" or v == "0" then W.SetFooterVisible(false); else W.ToggleFooter(); end
        return true;
    end
    if sub == "vehicles" or sub == "vehicle" or sub == "showvehicles" then
        local v = string.lower(tostring(t[3] or "toggle"));
        if v == "on" or v == "true" or v == "1" then W.SetShowVehicles(true); else if v == "off" or v == "false" or v == "0" then W.SetShowVehicles(false); else W.SetShowVehicles(not (Settings().ShowVehicles ~= false)); end end
        return true;
    end
    if sub == "controls" or sub == "control" or sub == "showcontrols" then
        local v = string.lower(tostring(t[3] or "toggle"));
        if v == "on" or v == "true" or v == "1" then W.SetShowControls(true); else if v == "off" or v == "false" or v == "0" then W.SetShowControls(false); else W.SetShowControls(not (Settings().ShowControls ~= false)); end end
        return true;
    end
    if sub == "autohide" or sub == "auto-hide" then
        local v = string.lower(tostring(t[3] or "toggle"));
        if v == "on" or v == "true" or v == "1" then W.SetAutoHide(true); else if v == "off" or v == "false" or v == "0" then W.SetAutoHide(false); else W.SetAutoHide(not (Settings().AutoHide ~= false)); end end
        return true;
    end
    if sub == "full" then W.SetMode("full"); return true; end
    if sub == "compact" then W.SetMode("compact"); return true; end
    if sub == "mode" then W.SetMode(t[3]); return true; end
    if sub == "status" or sub == "info" then W.Status(); return true; end
    Print("Usage: /bufo -vehiclewidget on|off|show|hide|preview|full|compact|lock|unlock|vehicles|controls|autohide|reset|scale <n>|smaller|bigger|resetscale|opacity low|normal|high|footer|status", 1, 0.82, 0.2);
    return true;
end

-- Wrap the full ButtonForge slash handler without replacing normal commands.
local oldHandler = ButtonForge_BufoSlashHandler;
ButtonForge_BufoSlashHandler = function(msg, editbox)
    if HandleSlash(msg) then return; end
    if oldHandler then return oldHandler(msg, editbox); end
end;
SlashCmdList["BUFO"] = function(msg, editbox)
    if ButtonForge_BufoSlashHandler then return ButtonForge_BufoSlashHandler(msg, editbox); end
end;

local function SafeRegister(f, event)
    if f and f.RegisterEvent then pcall(f.RegisterEvent, f, event); end
end

local function CreateEventFrame()
    if eventFrame then return; end
    eventFrame = CreateFrame("Frame");
    local events = {
        "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
        "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE", "UNIT_HEALTH", "UNIT_MAXHEALTH",
        "UNIT_POWER", "UNIT_MANA", "UNIT_RAGE", "UNIT_ENERGY", "UNIT_FOCUS", "UNIT_DISPLAYPOWER",
        "UPDATE_BONUS_ACTIONBAR", "ACTIONBAR_PAGE_CHANGED", "PLAYER_CONTROL_GAINED", "PLAYER_CONTROL_LOST",
        "UNIT_PET", "UNIT_AURA", "PLAYER_TARGET_CHANGED", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP",
        "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
    };
    for i = 1, #events do SafeRegister(eventFrame, events[i]); end
    eventFrame:SetScript("OnEvent", function(self, event, unit)
        if string.sub(event, 1, 5) == "UNIT_" then
            if event == "UNIT_PET" then
                if unit and unit ~= "player" then return; end
            elseif event == "UNIT_AURA" then
                if unit and unit ~= "player" and unit ~= "pet" and unit ~= "vehicle" and unit ~= "target" and unit ~= "focus" then return; end
            elseif unit and unit ~= "player" and unit ~= "pet" and unit ~= "vehicle" then
                return;
            end
        end
        if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then ApplyPosition(); end
        -- Coalesce bursts, including the several power/health events per action.
        updateDirty = true;
    end);
    eventFrame:SetScript("OnUpdate", function(self, elapsed)
        updateElapsed = updateElapsed + (elapsed or 0);
        if updateElapsed >= (updateDirty and 0.05 or pollInterval) then
            UpdateWidget(false);
        end
    end);
end

CreateEventFrame();
