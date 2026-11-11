--[[
    ButtonForge text style controls for WotLK 3.3.5a
    v1.67.001

    Account-wide sizing/styling for ButtonForge-owned button text:
    keybind labels, macro/count labels, and BF native cooldown numbers/fallback.
    External addon text, such as DrDamage and normal OmniCC timers, remains owned by those addons.
    v1.66.000: adds font preset pickers and professional OmniCC-style fallback imitation.
]]

local Util = BFUtil;
if not Util then return; end

local tonumber = tonumber;
local tostring = tostring;
local type = type;
local pairs = pairs;
local pcall = pcall;
local math = math;

local DEFAULTS_VERSION = 5;
local DEFAULTS = {
    -- KeybindSize is the old base size. Small bars still receive the old adaptive up-scaling below while using Legacy adaptive.
    KeybindSize = 12,
    CountSize = 12,
    MacroSize = 10,
    CooldownSize = 20,
    SharpText = false,
    OmniCCFallbackStyle = false,
    TextFontPreset = "Legacy adaptive",
    NumberFontPreset = "Default numbers",
    KeybindColor = { 0.6, 0.6, 0.6, 1 },
    CountColor = { 1, 1, 1, 1 },
    MacroColor = { 1, 1, 1, 1 },
    CooldownColor = { 1, 0.82, 0, 1 },
    CooldownUseRangeColors = false,
    CooldownSoonColor = { 1, 0, 0, 1 },
    CooldownSecondsColor = { 1, 1, 0, 1 },
    CooldownMinutesColor = { 1, 1, 1, 1 },
    CooldownHoursColor = { 0.7, 0.7, 0.7, 1 },
    CooldownDaysColor = { 0.7, 0.7, 0.7, 1 },
};

local MINMAX = {
    KeybindSize = { 6, 22 },
    CountSize = { 6, 24 },
    MacroSize = { 6, 22 },
    CooldownSize = { 8, 40 },
};

local TEXT_FONT_PRESETS = {
    "Legacy adaptive",
    "Blizzard default",
    "Arial Narrow",
    "Friz Quadrata",
    "Morpheus",
    "Skurri",
};

local NUMBER_FONT_PRESETS = {
    "Default numbers",
    "Blizzard default",
    "Arial Narrow",
    "Friz Quadrata",
    "Morpheus",
    "Skurri",
};

local FONT_PRESET_PATHS = {
    ["Blizzard default"] = function() return STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"; end,
    ["Arial Narrow"] = function() return "Fonts\\ARIALN.TTF"; end,
    ["Friz Quadrata"] = function() return "Fonts\\FRIZQT__.TTF"; end,
    ["Morpheus"] = function() return "Fonts\\MORPHEUS.TTF"; end,
    ["Skurri"] = function() return "Fonts\\SKURRI.TTF"; end,
};

local function BFText_Print(msg, r, g, b)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("ButtonForge: "..tostring(msg), r or 0.5, g or 1, b or 0, 1);
    end
end

local function BFText_ListContains(list, value)
    for i = 1, #list do if list[i] == value then return true; end end
    return false;
end

local COLOR_SETTINGS = {
    KeybindColor = true,
    CountColor = true,
    MacroColor = true,
    CooldownColor = true,
    CooldownSoonColor = true,
    CooldownSecondsColor = true,
    CooldownMinutesColor = true,
    CooldownHoursColor = true,
    CooldownDaysColor = true,
};

local function BFText_CopyColor(c)
    if type(c) ~= "table" then return { 1, 1, 1, 1 }; end
    return { tonumber(c[1]) or 1, tonumber(c[2]) or 1, tonumber(c[3]) or 1, tonumber(c[4]) or 1 };
end

local function BFText_NormalizeColor(name, value)
    local fallback = DEFAULTS[name] or { 1, 1, 1, 1 };
    if type(value) ~= "table" then value = fallback; end
    local r = tonumber(value[1]); if r == nil then r = fallback[1] or 1; end
    local g = tonumber(value[2]); if g == nil then g = fallback[2] or 1; end
    local b = tonumber(value[3]); if b == nil then b = fallback[3] or 1; end
    local a = tonumber(value[4]); if a == nil then a = fallback[4] or 1; end
    if r < 0 then r = 0 elseif r > 1 then r = 1 end
    if g < 0 then g = 0 elseif g > 1 then g = 1 end
    if b < 0 then b = 0 elseif b > 1 then b = 1 end
    if a < 0 then a = 0 elseif a > 1 then a = 1 end
    return { r, g, b, a };
end

local BFText_CachedSettings, BFText_CachedRoot;
local BFText_Revision = 0;
local BFText_FontCache = setmetatable({}, {__mode = "k"});
local BFText_ColorCache = setmetatable({}, {__mode = "k"});
local BFText_ButtonCache = setmetatable({}, {__mode = "k"});
local BFText_CooldownCache = setmetatable({}, {__mode = "k"});
local BFText_ScaleCache = setmetatable({}, {__mode = "k"});

local function BFText_SetScale(fs, value)
    if fs.SetScale and BFText_ScaleCache[fs] ~= value then
        fs:SetScale(value); BFText_ScaleCache[fs] = value;
    end
end

local function BFText_ApplyColor(fs, color)
    if not fs then return; end
    local old = BFText_ColorCache[fs];
    if old and old[1] == color[1] and old[2] == color[2] and old[3] == color[3] and old[4] == color[4] then return; end
    if fs.SetTextColor then fs:SetTextColor(color[1], color[2], color[3], color[4]); end
    if fs.SetVertexColor then fs:SetVertexColor(color[1], color[2], color[3], color[4]); end
    if not old then old = {}; BFText_ColorCache[fs] = old; end
    old[1], old[2], old[3], old[4] = color[1], color[2], color[3], color[4];
end

local function BFText_Settings()
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    ButtonForgeGlobalSettings.TextStyle = ButtonForgeGlobalSettings.TextStyle or {};
    local cfg = ButtonForgeGlobalSettings.TextStyle;
    if BFText_CachedSettings == cfg and BFText_CachedRoot == ButtonForgeGlobalSettings then return cfg; end
    for k, v in pairs(DEFAULTS) do
        if cfg[k] == nil then
            if type(v) == "table" then cfg[k] = BFText_CopyColor(v); else cfg[k] = v; end
        end
    end
    for k in pairs(COLOR_SETTINGS) do cfg[k] = BFText_NormalizeColor(k, cfg[k]); end
    if not BFText_ListContains(TEXT_FONT_PRESETS, cfg.TextFontPreset) then cfg.TextFontPreset = DEFAULTS.TextFontPreset; end
    if not BFText_ListContains(NUMBER_FONT_PRESETS, cfg.NumberFontPreset) then cfg.NumberFontPreset = DEFAULTS.NumberFontPreset; end
    -- v1.65.000/001 briefly used fixed keybind defaults (10/15), which did not match the old adaptive look.
    -- If the user only has one of those automatic defaults, migrate back to the old base default.
    if (cfg.DefaultsVersion == nil or tonumber(cfg.DefaultsVersion) < 3) and (tonumber(cfg.KeybindSize) == 10 or tonumber(cfg.KeybindSize) == 15) then
        cfg.KeybindSize = DEFAULTS.KeybindSize;
    end
    cfg.DefaultsVersion = DEFAULTS_VERSION;
    BFText_CachedSettings, BFText_CachedRoot = cfg, ButtonForgeGlobalSettings;
    BFText_Revision = BFText_Revision + 1;
    return cfg;
end

local function BFText_Clamp(name, value)
    value = tonumber(value) or DEFAULTS[name] or 10;
    local mm = MINMAX[name];
    if mm then
        if value < mm[1] then value = mm[1]; end
        if value > mm[2] then value = mm[2]; end
    end
    return value;
end

local function BFText_GetDefaultFont()
    if GameFontNormal and GameFontNormal.GetFont then
        local font = GameFontNormal:GetFont();
        if font then return font; end
    end
    return STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF";
end

local function BFText_GetNumberFont()
    if NumberFontNormalHuge and NumberFontNormalHuge.GetFont then
        local font = NumberFontNormalHuge:GetFont();
        if font then return font; end
    end
    if NumberFontNormal and NumberFontNormal.GetFont then
        local font = NumberFontNormal:GetFont();
        if font then return font; end
    end
    return STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF";
end

local function BFText_GetFontForPreset(preset, fallback)
    local resolver = FONT_PRESET_PATHS[preset];
    if resolver then
        local ok, font = pcall(resolver);
        if ok and font then return font; end
    end
    if fallback then return fallback(); end
    return STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF";
end

local function BFText_GetConfiguredTextFont()
    local cfg = BFText_Settings();
    if cfg.TextFontPreset == "Legacy adaptive" then return BFText_GetDefaultFont(); end
    return BFText_GetFontForPreset(cfg.TextFontPreset, BFText_GetDefaultFont);
end

local function BFText_GetConfiguredNumberFont()
    local cfg = BFText_Settings();
    if cfg.NumberFontPreset == "Default numbers" then return BFText_GetNumberFont(); end
    return BFText_GetFontForPreset(cfg.NumberFontPreset, BFText_GetNumberFont);
end

local function BFText_SetFont(fs, font, size, flags)
    if not fs or not fs.SetFont then return; end
    font, size = font or BFText_GetDefaultFont(), size or 10;
    local old = BFText_FontCache[fs];
    if old and old[1] == font and old[2] == size and old[3] == flags then return; end
    local ok = pcall(fs.SetFont, fs, font, size, flags);
    if ok then
        if not old then old = {}; BFText_FontCache[fs] = old; end
        old[1], old[2], old[3] = font, size, flags;
    end
end

local BFText_GetButtonEffectiveScale;
local BFText_ResolveKeybindFontAndSize;

local function BFText_ApplyButtonStyle(button)
    if not button or not button.Widget then return; end
    local cfg = BFText_Settings();
    local scale = BFText_GetButtonEffectiveScale(button);
    local key = button.ButtonSave and button.ButtonSave.KeyBinding;
    local old = BFText_ButtonCache[button];
    if old and old.cfg == cfg and old.revision == BFText_Revision and old.scale == scale and old.key == key and old.cooldown == button.BFCooldownText then return; end
    if not old then old = {}; BFText_ButtonCache[button] = old; end
    old.cfg, old.revision, old.scale, old.key, old.cooldown = cfg, BFText_Revision, scale, key, button.BFCooldownText;
    local textFont = BFText_GetConfiguredTextFont();
    local numberFont = BFText_GetConfiguredNumberFont();
    local outline = "OUTLINE";

    if button.WHotKey then
        local keyFont, keySize = BFText_ResolveKeybindFontAndSize(button, BFText_Clamp("KeybindSize", cfg.KeybindSize), textFont, cfg.TextFontPreset);
        BFText_SetFont(button.WHotKey, keyFont, keySize, outline);
        BFText_ApplyColor(button.WHotKey, cfg.KeybindColor);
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
        if button.WHotKey.ClearAllPoints and button.WHotKey.SetPoint then
            local hasKey = button.ButtonSave and button.ButtonSave["KeyBinding"];
            button.WHotKey:ClearAllPoints();
            if cfg.SharpText then
                button.WHotKey:SetPoint("TOPLEFT", button.Widget, "TOPLEFT", 0, -1);
            elseif hasKey then
                button.WHotKey:SetPoint("TOPLEFT", button.Widget, "TOPLEFT", -2, -2);
            else
                button.WHotKey:SetPoint("TOPLEFT", button.Widget, "TOPLEFT", 1, -2);
            end
        end
    end

    if button.WCount then
        BFText_SetFont(button.WCount, numberFont, BFText_Clamp("CountSize", cfg.CountSize), outline);
        BFText_ApplyColor(button.WCount, cfg.CountColor);
        if button.WCount.SetJustifyH then button.WCount:SetJustifyH("RIGHT"); end
        if button.WCount.ClearAllPoints and button.WCount.SetPoint then
            button.WCount:ClearAllPoints();
            if cfg.SharpText then
                button.WCount:SetPoint("BOTTOMRIGHT", button.Widget, "BOTTOMRIGHT", -1, 1);
            else
                button.WCount:SetPoint("BOTTOMRIGHT", button.Widget, "BOTTOMRIGHT", -2, 2);
            end
        end
    end

    if button.WName then
        BFText_SetFont(button.WName, textFont, BFText_Clamp("MacroSize", cfg.MacroSize), outline);
        BFText_ApplyColor(button.WName, cfg.MacroColor);
        if button.WName.SetJustifyH then button.WName:SetJustifyH("CENTER"); end
        if button.WName.ClearAllPoints and button.WName.SetPoint then
            button.WName:ClearAllPoints();
            if cfg.SharpText then
                button.WName:SetPoint("BOTTOM", button.Widget, "BOTTOM", 0, 1);
            else
                button.WName:SetPoint("BOTTOM", button.Widget, "BOTTOM", 0, 2);
            end
        end
    end

    if button.BFCooldownText and Util.ApplyCooldownTextStyle then
        Util.ApplyCooldownTextStyle(button.BFCooldownText, button, button.BFCooldownTinyFallback and true or false);
    end
end

BFText_GetButtonEffectiveScale = function(button)
    if button and button.Widget and button.Widget.GetEffectiveScale then
        local ok, scale = pcall(button.Widget.GetEffectiveScale, button.Widget);
        if ok and tonumber(scale) and tonumber(scale) > 0 then return tonumber(scale); end
    end
    local scale = 1;
    local bar = button and button.Widget and button.Widget.GetParent and button.Widget:GetParent() and button.Widget:GetParent().ParentBar;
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

BFText_ResolveKeybindFontAndSize = function(button, baseSize, configuredFont, textPreset)
    local font = configuredFont or BFText_GetDefaultFont();
    local size = tonumber(baseSize) or DEFAULTS.KeybindSize;
    local eff = BFText_GetButtonEffectiveScale(button);
    -- Preserve the pre-font-control small-bar readability behavior only while using Legacy adaptive.
    if textPreset == "Legacy adaptive" then
        if eff <= 0.42 then
            font = "Fonts\\ARIALN.TTF";
            size = math.max(size, 18);
        elseif eff <= 0.52 then
            font = "Fonts\\ARIALN.TTF";
            size = math.max(size, 16);
        elseif eff <= 0.65 then
            font = "Fonts\\ARIALN.TTF";
            size = math.max(size, 14);
        end
    end
    return font, size;
end

local function BFText_ForEachButton(func)
    local bars = Util.ActiveBars;
    if type(bars) ~= "table" then return; end
    for bi = 1, #bars do
        local buttons = bars[bi] and bars[bi].Buttons;
        if type(buttons) == "table" then
            for slot = 1, #buttons do
                if buttons[slot] then func(buttons[slot]); end
            end
        end
    end
end

function Util.ApplyTextStyleToButton(button, force)
    if force and button then
        BFText_ButtonCache[button] = nil;
        for _, fs in pairs({button.WHotKey, button.WCount, button.WName}) do
            BFText_FontCache[fs], BFText_ColorCache[fs] = nil, nil;
        end
    end
    BFText_ApplyButtonStyle(button);
end

function Util.RefreshButtonTextStyle()
    -- Setters/imports may replace values in the existing settings table.
    BFText_CachedSettings = nil;
    BFText_ForEachButton(BFText_ApplyButtonStyle);
    if Util.RefreshNativeCooldownText then Util.RefreshNativeCooldownText(); end
end

function Util.GetButtonTextStyleValue(name)
    local cfg = BFText_Settings();
    return cfg[name];
end

function Util.SetButtonTextStyleValue(name, value, silent)
    local cfg = BFText_Settings();
    if MINMAX[name] then
        cfg[name] = BFText_Clamp(name, value);
    elseif DEFAULTS[name] ~= nil then
        cfg[name] = value and true or false;
    else
        return;
    end
    Util.RefreshButtonTextStyle();
    if not silent then BFText_Print("Text style updated."); end
end

function Util.StepButtonTextStyleValue(name, delta)
    local cfg = BFText_Settings();
    local current = tonumber(cfg[name]) or DEFAULTS[name] or 10;
    Util.SetButtonTextStyleValue(name, current + (tonumber(delta) or 0));
end

function Util.ResetButtonTextStyle()
    local cfg = BFText_Settings();
    for k, v in pairs(DEFAULTS) do
        if type(v) == "table" then cfg[k] = BFText_CopyColor(v); else cfg[k] = v; end
    end
    Util.RefreshButtonTextStyle();
    BFText_Print("Button text style reset to defaults.");
end

function Util.GetSharpTextPositioningEnabled()
    return BFText_Settings().SharpText == true;
end

function Util.SetSharpTextPositioningEnabled(enabled)
    Util.SetButtonTextStyleValue("SharpText", enabled and true or false, true);
    BFText_Print("Sharper text positioning: "..((enabled and true or false) and "on" or "off"));
end

function Util.GetOmniCCFallbackStyleEnabled()
    return BFText_Settings().OmniCCFallbackStyle == true;
end

function Util.SetOmniCCFallbackStyleEnabled(enabled)
    Util.SetButtonTextStyleValue("OmniCCFallbackStyle", enabled and true or false, true);
    BFText_Print("OmniCC-like BF fallback style: "..((enabled and true or false) and "on" or "off"));
end

function Util.GetTextFontPresetNames()
    local out = {};
    for i = 1, #TEXT_FONT_PRESETS do out[i] = TEXT_FONT_PRESETS[i]; end
    return out;
end

function Util.GetNumberFontPresetNames()
    local out = {};
    for i = 1, #NUMBER_FONT_PRESETS do out[i] = NUMBER_FONT_PRESETS[i]; end
    return out;
end

function Util.GetTextFontPreset()
    return BFText_Settings().TextFontPreset or DEFAULTS.TextFontPreset;
end

function Util.SetTextFontPreset(preset)
    if not BFText_ListContains(TEXT_FONT_PRESETS, preset) then preset = DEFAULTS.TextFontPreset; end
    BFText_Settings().TextFontPreset = preset;
    Util.RefreshButtonTextStyle();
    BFText_Print("Button text font: "..tostring(preset));
end

function Util.GetNumberFontPreset()
    return BFText_Settings().NumberFontPreset or DEFAULTS.NumberFontPreset;
end

function Util.SetNumberFontPreset(preset)
    if not BFText_ListContains(NUMBER_FONT_PRESETS, preset) then preset = DEFAULTS.NumberFontPreset; end
    BFText_Settings().NumberFontPreset = preset;
    Util.RefreshButtonTextStyle();
    BFText_Print("Button number font: "..tostring(preset));
end

function Util.GetButtonTextColor(name)
    local cfg = BFText_Settings();
    name = tostring(name or "");
    if not COLOR_SETTINGS[name] then name = "CooldownColor"; end
    local c = cfg[name];
    return c[1], c[2], c[3], c[4];
end

function Util.SetButtonTextColor(name, r, g, b, a, silent)
    local cfg = BFText_Settings();
    name = tostring(name or "");
    if not COLOR_SETTINGS[name] then return; end
    cfg[name] = BFText_NormalizeColor(name, { r, g, b, a });
    Util.RefreshButtonTextStyle();
    if not silent then BFText_Print("Text color updated."); end
end

function Util.GetCooldownRangeColorsEnabled()
    return BFText_Settings().CooldownUseRangeColors == true;
end

function Util.SetCooldownRangeColorsEnabled(enabled)
    BFText_Settings().CooldownUseRangeColors = enabled and true or false;
    Util.RefreshButtonTextStyle();
    BFText_Print("Cooldown range colors: "..((enabled and true or false) and "on" or "off"));
end

local function BFText_CooldownPeriodColorName(period)
    if period == "soon" then return "CooldownSoonColor"; end
    if period == "seconds" then return "CooldownSecondsColor"; end
    if period == "minutes" then return "CooldownMinutesColor"; end
    if period == "days" then return "CooldownDaysColor"; end
    return "CooldownHoursColor";
end

local function BFText_OmniCCDefaultColor(period)
    if period == "soon" then return 1, 0, 0, 1; end
    if period == "seconds" then return 1, 1, 0, 1; end
    if period == "hours" then return 0.7, 0.7, 0.7, 1; end
    return 1, 1, 1, 1;
end

local function BFText_OmniCCDefaultScale(period)
    if period == "soon" then return 1.5; end
    if period == "hours" then return 0.75; end
    return 1;
end

function Util.GetOmniCCPeriodStyle(remaining)
    remaining = tonumber(remaining) or 0;
    if remaining < 5.5 then return "soon"; end
    if remaining < 59.5 then return "seconds"; end
    if remaining < (60 * 59.5) then return "minutes"; end
    if remaining < (3600 * 23.5) then return "hours"; end
    return "days";
end

function Util.ApplyOmniCCFallbackValueStyle(text, remaining)
    if not text then return; end
    local period = Util.GetOmniCCPeriodStyle and Util.GetOmniCCPeriodStyle(remaining) or "seconds";
    local r, g, b, a = BFText_OmniCCDefaultColor(period);
    local scale = BFText_OmniCCDefaultScale(period);
    if OmniCC and OmniCC.GetPeriodColor then
        local ok, rr, gg, bb, aa = pcall(OmniCC.GetPeriodColor, OmniCC, period);
        if ok and tonumber(rr) then r, g, b, a = rr, gg or g, bb or b, aa or a; end
    end
    if OmniCC and OmniCC.GetPeriodScale then
        local ok, occScale = pcall(OmniCC.GetPeriodScale, OmniCC, period);
        if ok and tonumber(occScale) then scale = tonumber(occScale); end
    end
    if text.SetTextColor then text:SetTextColor(r or 1, g or 1, b or 1, a or 1); BFText_ColorCache[text] = nil; end
    BFText_SetScale(text, scale or 1);
end

function Util.ApplyCooldownTextStyle(text, button, isTinyFallback)
    if not text then return; end
    local cfg = BFText_Settings();
    local old = BFText_CooldownCache[text];
    if old and old.cfg == cfg and old.revision == BFText_Revision and old.button == button and old.tiny == isTinyFallback then return; end
    if not old then old = {}; BFText_CooldownCache[text] = old; end
    old.cfg, old.revision, old.button, old.tiny = cfg, BFText_Revision, button, isTinyFallback;
    local font = BFText_GetConfiguredNumberFont();
    local size = BFText_Clamp("CooldownSize", cfg.CooldownSize);
    local flags = "OUTLINE";

    if isTinyFallback and cfg.OmniCCFallbackStyle == true then
        font = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF";
        size = 18;
        flags = "OUTLINE";
        if OmniCC and OmniCC.GetFontInfo then
            local ok, occFont, occSize, occFlags = pcall(OmniCC.GetFontInfo, OmniCC);
            if ok then
                if occFont then font = occFont; end
                if tonumber(occSize) then size = tonumber(occSize); end
                if occFlags then flags = occFlags; end
            end
        end
    end

    BFText_SetFont(text, font, size, flags);
    BFText_SetScale(text, 1);
    if text.SetJustifyH then text:SetJustifyH("CENTER"); end
    if text.SetJustifyV then text:SetJustifyV("MIDDLE"); end
    if text.ClearAllPoints and text.SetPoint and button and button.Widget then
        text:ClearAllPoints();
        text:SetPoint("CENTER", button.Widget, "CENTER", 0, 0);
    end
    if cfg.OmniCCFallbackStyle == true and isTinyFallback then
        text:SetTextColor(1, 1, 1, 1); BFText_ColorCache[text] = nil;
    else
        BFText_ApplyColor(text, cfg.CooldownColor);
    end
end

function Util.ApplyCooldownValueColor(text, remaining, isTinyFallback)
    if not text then return; end
    local cfg = BFText_Settings();
    if isTinyFallback and cfg.OmniCCFallbackStyle == true then
        if Util.ApplyOmniCCFallbackValueStyle then Util.ApplyOmniCCFallbackValueStyle(text, remaining); end
        return;
    end
    local color = cfg.CooldownColor;
    if cfg.CooldownUseRangeColors == true then
        local period = Util.GetOmniCCPeriodStyle and Util.GetOmniCCPeriodStyle(remaining) or "seconds";
        color = cfg[BFText_CooldownPeriodColorName(period)] or color;
    end
    BFText_ApplyColor(text, color);
    BFText_SetScale(text, 1);
end
