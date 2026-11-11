--[[
    ButtonForge <-> DrDamage compatibility bridge for WotLK 3.3.5a
    v1.62.000

    Keeps DrDamage as the calculation/overlay owner. ButtonForge only tells
    DrDamage which BF buttons are spell buttons and asks it to draw/update its
    usual action-bar text on those button frames.
]]

local Util = BFUtil;
if not Util then return; end

local BFDD = {};
local _G = _G;
local type = type;
local tostring = tostring;
local tonumber = tonumber;
local string_match = string.match;
local string_gsub = string.gsub;
local pcall = pcall;
local unpack = unpack;

local function BFDD_Settings()
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    ButtonForgeGlobalSettings.DrDamageIntegration = ButtonForgeGlobalSettings.DrDamageIntegration or {};
    local cfg = ButtonForgeGlobalSettings.DrDamageIntegration;
    if cfg.Enabled == nil then cfg.Enabled = true; end
    return cfg;
end

function Util.GetDrDamageIntegrationEnabled()
    local cfg = BFDD_Settings();
    return cfg.Enabled ~= false;
end

local function BFDD_HideButton(button)
    local widget = button and button.Widget or button;
    if widget and widget.drd then widget.drd:Hide(); end
end

local function BFDD_HideAll()
    local bars = Util.ActiveBars;
    if type(bars) ~= "table" then return; end
    for bi = 1, #bars do
        local buttons = bars[bi] and bars[bi].Buttons;
        if type(buttons) == "table" then
            for slot = 1, #buttons do
                BFDD_HideButton(buttons[slot]);
            end
        end
    end
end

function Util.SetDrDamageIntegrationEnabled(enabled)
    local cfg = BFDD_Settings();
    cfg.Enabled = enabled and true or false;
    if cfg.Enabled then
        if Util.RefreshDrDamage then Util.RefreshDrDamage(true); end
    else
        BFDD_HideAll();
    end
    if BF_Print then BF_Print("DrDamage text on ButtonForge buttons: "..(cfg.Enabled and "on" or "off")); end
end

local function BFDD_SplitSpellNameRank(button)
    if not button then return nil, nil; end
    local name = button.SpellName;
    local rank = nil;
    local nameRank = button.SpellNameRank;
    if nameRank and nameRank ~= "" then
        local n, r = string_match(nameRank, "^(.-)%((.-)%)$");
        if n and n ~= "" and not name then name = n; end
        if r and r ~= "" then rank = r; end
    end
    if (not rank or rank == "") and button.SpellId and GetSpellInfo then
        local id = tonumber(button.SpellId) or button.SpellId;
        local ok, spellName, spellRank = pcall(GetSpellInfo, id);
        if ok then
            if not name and spellName then name = spellName; end
            if spellRank and spellRank ~= "" then rank = spellRank; end
        end
    end
    if rank == "" then rank = nil; end
    return name, rank;
end

function Util.RefreshDrDamage(silent)
    local cfg = BFDD_Settings();
    if cfg.Enabled == false then BFDD_HideAll(); return false; end
    if not DrDamage or type(DrDamage.CheckAction) ~= "function" then
        BFDD_HideAll();
        if not silent and BF_Print then BF_Print("DrDamage is not loaded.", 1, 0.82, 0.2); end
        return false;
    end

    local updated = 0;
    local bars = Util.ActiveBars;
    if type(bars) ~= "table" then return false; end
    for bi = 1, #bars do
        local buttons = bars[bi] and bars[bi].Buttons;
        if type(buttons) == "table" then
            for slot = 1, #buttons do
                local button = buttons[slot];
                local widget = button and button.Widget;
                if widget and button.Mode == "spell" and not button.SpellMissing then
                    local name, rank = BFDD_SplitSpellNameRank(button);
                    if name and name ~= "" then
                        local ok = pcall(DrDamage.CheckAction, DrDamage, widget, nil, nil, name, rank);
                        if ok then updated = updated + 1; else BFDD_HideButton(button); end
                    else
                        BFDD_HideButton(button);
                    end
                else
                    BFDD_HideButton(button);
                end
            end
        end
    end
    if not silent and BF_Print then BF_Print("Refreshed DrDamage text for "..tostring(updated).." ButtonForge spell button(s).", 0.7, 1, 0.2); end
    return true;
end

function BFDD.Schedule(delay)
    BFDD.Frame.Delay = delay or 0.25;
    BFDD.Frame:SetScript("OnUpdate", function(self, elapsed)
        self.Delay = (self.Delay or 0) - (elapsed or 0);
        if self.Delay > 0 then return; end
        self:SetScript("OnUpdate", nil);
        if Util.RefreshDrDamage then Util.RefreshDrDamage(true); end
    end);
end

function BFDD.HookDrDamage()
    if BFDD.Hooked then return; end
    if DrDamage and type(DrDamage.UpdateAB) == "function" then
        local oldUpdateAB = DrDamage.UpdateAB;
        DrDamage.UpdateAB = function(self, ...)
            oldUpdateAB(self, ...);
            if BFDD and BFDD.Schedule then BFDD.Schedule(0.05); end
        end;
        BFDD.Hooked = true;
    end
end

BFDD.Frame = CreateFrame("Frame");
BFDD.Frame:RegisterEvent("ADDON_LOADED");
BFDD.Frame:RegisterEvent("PLAYER_LOGIN");
BFDD.Frame:RegisterEvent("PLAYER_ENTERING_WORLD");
BFDD.Frame:RegisterEvent("SPELLS_CHANGED");
BFDD.Frame:RegisterEvent("LEARNED_SPELL_IN_TAB");
BFDD.Frame:RegisterEvent("PLAYER_TALENT_UPDATE");
BFDD.Frame:RegisterEvent("CHARACTER_POINTS_CHANGED");
BFDD.Frame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 ~= "DrDamage" and arg1 ~= "ButtonForge" then return; end
    BFDD.HookDrDamage();
    BFDD.Schedule(0.6);
end);

if Util.RegisterCallback then
    Util.RegisterCallback(function(_, event)
        if event == "INITIALISED" or event == "BUTTON_ALLOCATED" or event == "BUTTON_DEALLOCATED" then
            BFDD.HookDrDamage();
            BFDD.Schedule(0.25);
        end
    end, nil);
end

if Util.RefreshLiveButtonVisuals and not Util.BFDD_OriginalRefreshLiveButtonVisuals then
    Util.BFDD_OriginalRefreshLiveButtonVisuals = Util.RefreshLiveButtonVisuals;
    function Util.RefreshLiveButtonVisuals(...)
        local ok = Util.BFDD_OriginalRefreshLiveButtonVisuals(...);
        if BFDD and BFDD.Schedule then BFDD.Schedule(0.25); end
        return ok;
    end
end
