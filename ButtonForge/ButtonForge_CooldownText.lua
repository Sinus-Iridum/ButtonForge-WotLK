--[[
    ButtonForge native cooldown number text for WotLK 3.3.5a
    v1.67.000

    Optional BF-owned cooldown countdowns and optional OmniCC handoff.
    v1.66.000: OmniCC-like fallback follows loaded OmniCC font/color/format, otherwise defaults to OmniCC 3.0.4 style.
    v1.65.000: uses shared ButtonForge text style controls for native/fallback cooldown text.
    v1.64.004: uses a local chat printer for cross-tab auto-disable warnings.
    v1.64.003: clearer chat warnings when cooldown-number modes auto-disable each other.
    v1.64.002: OmniCC mode uses BF native fallback for tiny BF buttons that OmniCC hides by min-font-size.
    Both are off by default and external addon files are not modified.
]]

local Util = BFUtil;
if not Util then return; end

local BFCD = { ActiveButtons = {} };
local type = type;
local tonumber = tonumber;
local tostring = tostring;
local math_floor = math.floor;
local math_ceil = math.ceil;
local UIParent = UIParent;
local GetTime = GetTime;
local CreateFrame = CreateFrame;
local pcall = pcall;

local MIN_DURATION = 1.5; -- avoid showing the normal GCD as a big number
local TICK = 0.10;
local DAY, HOUR, MINUTE = 86400, 3600, 60;
local DAYISH, HOURISH, MINUTEISH = 3600 * 23.5, 60 * 59.5, 59.5;
local math_round = function(x) return math_floor((tonumber(x) or 0) + 0.5); end

local function BFCD_Print(msg, r, g, b)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("ButtonForge: "..tostring(msg), r or 0.5, g or 1, b or 0, 1);
    end
end

local function BFCD_Settings()
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    ButtonForgeGlobalSettings.CooldownText = ButtonForgeGlobalSettings.CooldownText or {};
    local cfg = ButtonForgeGlobalSettings.CooldownText;
    if cfg.NativeEnabled == nil then cfg.NativeEnabled = false; end
    if cfg.OmniCCEnabled == nil then cfg.OmniCCEnabled = false; end
    if cfg.NativeEnabled == true and cfg.OmniCCEnabled == true then cfg.OmniCCEnabled = false; end
    if cfg.HideDrDamage == nil then cfg.HideDrDamage = false; end
    return cfg;
end

function Util.IsOmniCCAvailable()
    return (OmniCC and OmniCC.Timer) and true or false;
end

function Util.GetNativeCooldownTextEnabled()
    local cfg = BFCD_Settings();
    return cfg.NativeEnabled == true;
end

function Util.GetOmniCCCooldownTextEnabled()
    local cfg = BFCD_Settings();
    return cfg.OmniCCEnabled == true;
end

function Util.GetHideDrDamageDuringCooldownTextEnabled()
    local cfg = BFCD_Settings();
    return cfg.HideDrDamage == true;
end

local function BFCD_FormatTime(remaining)
    remaining = tonumber(remaining) or 0;
    if remaining <= 0 then return ""; end
    if remaining >= 86400 then
        return tostring(math_ceil(remaining / 86400)).."d";
    elseif remaining >= 3600 then
        return tostring(math_ceil(remaining / 3600)).."h";
    elseif remaining >= 60 then
        return tostring(math_ceil(remaining / 60)).."m";
    else
        return tostring(math_ceil(remaining));
    end
end

local function BFCD_StopOmniCCTimer(cooldownFrame)
    if not cooldownFrame then return; end
    if OmniCC and OmniCC.Timer and OmniCC.Timer.Get then
        local ok, timer = pcall(OmniCC.Timer.Get, OmniCC.Timer, cooldownFrame);
        if ok and timer and timer.Stop then pcall(timer.Stop, timer); end
    end
end

local function BFCD_SetCooldownFrameOmniCCAllowed(cooldownFrame, allowed)
    if not cooldownFrame then return; end
    if allowed then
        cooldownFrame.noCooldownCount = nil;
    else
        cooldownFrame.noCooldownCount = true;
        BFCD_StopOmniCCTimer(cooldownFrame);
    end
end

local function BFCD_EnsureText(button)
    if not button or not button.Widget then return nil; end
    if button.BFCooldownText then return button.BFCooldownText; end
    local text = button.Widget:CreateFontString(nil, "OVERLAY", "NumberFontNormalHuge");
    text:SetPoint("CENTER", button.Widget, "CENTER", 0, 0);
    text:SetJustifyH("CENTER");
    text:SetJustifyV("MIDDLE");
    text:SetTextColor(1, 0.82, 0, 1);
    if Util.ApplyCooldownTextStyle then Util.ApplyCooldownTextStyle(text, button, false); end
    text:SetText("");
    text:Hide();
    button.BFCooldownText = text;
    return text;
end

local function BFCD_HideNativeTextOnly(button)
    if button and button.BFCooldownText then
        button.BFCooldownText:SetText("");
        button.BFCooldownText:Hide();
    end
    if button then button.BFCooldownActive = false; button.BFCooldownDisplayText = nil; end
end

local function BFCD_HideDrDamage(button)
    if not button or not button.Widget then return; end
    if button.Widget.drd then button.Widget.drd:Hide(); end
end

local function BFCD_GetOmniCCMinFontSize()
    if OmniCC and OmniCC.GetMinFontSize then
        local ok, value = pcall(OmniCC.GetMinFontSize, OmniCC);
        if ok and tonumber(value) then return tonumber(value); end
    end
    return 9;
end

local function BFCD_GetOmniCCBaseFontSize()
    if OmniCC and OmniCC.GetFontInfo then
        local ok, _, size = pcall(OmniCC.GetFontInfo, OmniCC);
        if ok and tonumber(size) then return tonumber(size); end
    end
    if OmniCC and OmniCC.GetFontSize then
        local ok, value = pcall(OmniCC.GetFontSize, OmniCC);
        if ok and tonumber(value) then return tonumber(value); end
    end
    return 18;
end

local function BFCD_OmniCCScalesText()
    if OmniCC and OmniCC.ScalingText then
        local ok, value = pcall(OmniCC.ScalingText, OmniCC);
        if ok then return value and true or false; end
    end
    return true;
end

local function BFCD_OmniCCFallbackStyleEnabled()
    return Util.GetOmniCCFallbackStyleEnabled and Util.GetOmniCCFallbackStyleEnabled() == true;
end

local function BFCD_GetOmniCCMinDuration()
    if OmniCC and OmniCC.GetMinDuration then
        local ok, value = pcall(OmniCC.GetMinDuration, OmniCC);
        if ok and tonumber(value) then return tonumber(value); end
    end
    return 3;
end

local function BFCD_GetOmniCCTenthsDuration()
    if OmniCC and OmniCC.GetTenthsDuration then
        local ok, value = pcall(OmniCC.GetTenthsDuration, OmniCC);
        if ok and tonumber(value) then return tonumber(value); end
    end
    return 0;
end

local function BFCD_GetOmniCCMMSSDuration()
    if OmniCC and OmniCC.GetMMSSDuration then
        local ok, value = pcall(OmniCC.GetMMSSDuration, OmniCC);
        if ok and tonumber(value) then return tonumber(value); end
    end
    return 0;
end

local function BFCD_FormatOmniCCTime(remaining)
    local s = tonumber(remaining) or 0;
    if s <= 0 then return ""; end
    local tenths = BFCD_GetOmniCCTenthsDuration();
    if s < tenths then
        return string.format("%.1f", s);
    elseif s < MINUTEISH then
        local seconds = math_round(s);
        if seconds == 0 then return ""; end
        return tostring(seconds);
    elseif s < BFCD_GetOmniCCMMSSDuration() then
        local seconds = math_round(s);
        return string.format("%d:%02d", math_floor(seconds / MINUTE), seconds % MINUTE);
    elseif s < HOURISH then
        return tostring(math_round(s / MINUTE)).."m";
    elseif s < DAYISH then
        return tostring(math_round(s / HOUR)).."h";
    else
        return tostring(math_round(s / DAY)).."d";
    end
end

local function BFCD_ShouldUseOmniCCTinyFallback(button)
    -- OmniCC 3.0.4 hides text when effective font size is below its global MinFontSize.
    -- For very small BF bars, keep OmniCC enabled for normal buttons but let BF draw the tiny-button countdown.
    if not button or not button.WCooldown then return false; end
    if not Util.IsOmniCCAvailable or not Util.IsOmniCCAvailable() then return false; end
    local frame = button.WCooldown;
    local width = (frame.GetWidth and frame:GetWidth()) or (button.Widget and button.Widget.GetWidth and button.Widget:GetWidth()) or 36;
    local size = BFCD_GetOmniCCBaseFontSize();
    if BFCD_OmniCCScalesText() then size = size * (width / 36); end
    local effective = 1;
    if frame.GetEffectiveScale and UIParent and UIParent.GetScale then
        local ok, frameScale = pcall(frame.GetEffectiveScale, frame);
        local ok2, parentScale = pcall(UIParent.GetScale, UIParent);
        if ok and ok2 and tonumber(frameScale) and tonumber(parentScale) and tonumber(parentScale) > 0 then
            effective = tonumber(frameScale) / tonumber(parentScale);
        end
    end
    return (effective * size) < BFCD_GetOmniCCMinFontSize();
end

local function BFCD_ShowNativeText(button, remaining, isTinyFallback)
    local text = BFCD_EnsureText(button);
    if text then
        button.BFCooldownTinyFallback = isTinyFallback and true or false;
        if Util.ApplyCooldownTextStyle then Util.ApplyCooldownTextStyle(text, button, button.BFCooldownTinyFallback); end
        if button.BFCooldownTinyFallback and BFCD_OmniCCFallbackStyleEnabled() then
            local value = BFCD_FormatOmniCCTime(remaining);
            if value ~= button.BFCooldownDisplayText then text:SetText(value); button.BFCooldownDisplayText = value; end
        else
            local value = BFCD_FormatTime(remaining);
            if value ~= button.BFCooldownDisplayText then text:SetText(value); button.BFCooldownDisplayText = value; end
        end
        if Util.ApplyCooldownValueColor then Util.ApplyCooldownValueColor(text, remaining, button.BFCooldownTinyFallback); end
        if not text:IsShown() then text:Show(); end
    end
end

function BFCD.ScheduleDrDamageRefresh(delay)
    if not Util.RefreshDrDamage then return; end
    BFCD.RefreshDelay = delay or 0.15;
end

function BFCD.ClearButton(button, allowDrDamageRefresh)
    if not button then return; end
    BFCD.ActiveButtons[button] = nil;
    button.BFCooldownDisplayText = nil;
    button.BFCooldownStart = nil;
    button.BFCooldownDuration = nil;
    button.BFCooldownEnable = nil;
    button.BFCooldownActive = false;
    button.BFCooldownExternalActive = false;
    button.BFCooldownTinyFallback = false;
    if button.BFCooldownText then
        button.BFCooldownText:SetText("");
        button.BFCooldownText:Hide();
    end
    if allowDrDamageRefresh and Util.GetHideDrDamageDuringCooldownTextEnabled and Util.GetHideDrDamageDuringCooldownTextEnabled() then
        BFCD.ScheduleDrDamageRefresh(0.15);
    end
end

function Util.ClearNativeCooldownText(button)
    BFCD.ClearButton(button, true);
end

function BFCD.IsRealCooldown(start, duration, enable, now)
    start = tonumber(start) or 0;
    duration = tonumber(duration) or 0;
    if enable == nil then enable = 0; end
    if start <= 0 or duration <= MIN_DURATION or enable == 0 then return false; end
    now = now or GetTime();
    return (start + duration - now) > 0;
end

function BFCD.UpdateButton(button, now)
    if not button then return false; end
    now = now or GetTime();
    local cfg = BFCD_Settings();
    local start = tonumber(button.BFCooldownStart) or 0;
    local duration = tonumber(button.BFCooldownDuration) or 0;
    local enable = button.BFCooldownEnable;
    local real = BFCD.IsRealCooldown(start, duration, enable, now);

    if not real then
        local wasActive = button.BFCooldownExternalActive or button.BFCooldownActive;
        BFCD.ClearButton(button, wasActive);
        return false;
    end

    local remaining = (start + duration) - now;

    if cfg.NativeEnabled == true then
        BFCD_ShowNativeText(button, remaining, false);
        button.BFCooldownActive = true;
        button.BFCooldownExternalActive = false;
        if cfg.HideDrDamage == true then BFCD_HideDrDamage(button); end
        return true;
    end

    if cfg.OmniCCEnabled == true then
        if BFCD_ShouldUseOmniCCTinyFallback(button) then
            if BFCD_OmniCCFallbackStyleEnabled() and duration < BFCD_GetOmniCCMinDuration() then
                BFCD_HideNativeTextOnly(button);
                button.BFCooldownExternalActive = false;
                return false;
            end
            -- Block OmniCC only for this tiny BF cooldown frame, otherwise its hidden timer can still linger.
            if button.WCooldown then BFCD_SetCooldownFrameOmniCCAllowed(button.WCooldown, false); end
            BFCD_ShowNativeText(button, remaining, true);
            button.BFCooldownActive = true;
            button.BFCooldownExternalActive = true;
            if cfg.HideDrDamage == true then BFCD_HideDrDamage(button); end
            return true;
        else
            if button.WCooldown then BFCD_SetCooldownFrameOmniCCAllowed(button.WCooldown, true); end
            BFCD_HideNativeTextOnly(button);
            button.BFCooldownExternalActive = true;
            if cfg.HideDrDamage == true then BFCD_HideDrDamage(button); return true; end
            return false;
        end
    end

    local wasActive = button.BFCooldownExternalActive or button.BFCooldownActive;
    BFCD.ClearButton(button, wasActive);
    return false;
end

function Util.ApplyCooldownTextPolicy()
    local cfg = BFCD_Settings();
    local baseAllowOmniCC = (cfg.OmniCCEnabled == true and cfg.NativeEnabled ~= true);
    local bars = Util.ActiveBars;
    if type(bars) ~= "table" then return; end
    for bi = 1, #bars do
        local buttons = bars[bi] and bars[bi].Buttons;
        if type(buttons) == "table" then
            for slot = 1, #buttons do
                local button = buttons[slot];
                if button and button.WCooldown then
                    -- Tiny buttons get BF fallback while OmniCC owns normal-sized BF cooldowns.
                    local allow = baseAllowOmniCC and not BFCD_ShouldUseOmniCCTinyFallback(button);
                    BFCD_SetCooldownFrameOmniCCAllowed(button.WCooldown, allow);
                end
            end
        end
    end
end

function BFCD.UpdateAll()
    local active = false;
    local now = GetTime();
    for button in pairs(BFCD.ActiveButtons) do
        if BFCD.UpdateButton(button, now) then active = true;
        else BFCD.ActiveButtons[button] = nil; end
    end
    return active;
end

function BFCD.StartTicker()
    if not BFCD.Frame or BFCD.Frame:GetScript("OnUpdate") then return; end
    BFCD.Frame:SetScript("OnUpdate", function(self, elapsed)
        if BFCD.InitialRefreshPending then
            BFCD.InitialRefreshPending = nil;
            Util.RefreshNativeCooldownText();
        end
        if BFCD.RefreshDelay then
            BFCD.RefreshDelay = BFCD.RefreshDelay - (elapsed or 0);
            if BFCD.RefreshDelay <= 0 then
                BFCD.RefreshDelay = nil;
                if Util.RefreshDrDamage then Util.RefreshDrDamage(true); end
            end
        end
        self.Elapsed = (self.Elapsed or 0) + (elapsed or 0);
        if self.Elapsed < TICK then return; end
        self.Elapsed = 0;
        local stillActive = BFCD.UpdateAll();
        if not stillActive and not BFCD.RefreshDelay then
            self:SetScript("OnUpdate", nil);
        end
    end);
end

function Util.NotifyNativeCooldownChanged(button, start, duration, enable)
    if not button then return; end
    button.BFCooldownStart = tonumber(start) or 0;
    button.BFCooldownDuration = tonumber(duration) or 0;
    button.BFCooldownEnable = enable;
    local cfg = BFCD_Settings();
    local real = BFCD.IsRealCooldown(start, duration, enable, GetTime());
    if cfg.NativeEnabled == true and real then
        if BFCD.UpdateButton(button, GetTime()) then BFCD.ActiveButtons[button] = true; end
        BFCD.StartTicker();
    elseif cfg.OmniCCEnabled == true and real then
        if BFCD.UpdateButton(button, GetTime()) then BFCD.ActiveButtons[button] = true;
        else BFCD.ActiveButtons[button] = nil; end
        if (cfg.HideDrDamage == true) or BFCD_ShouldUseOmniCCTinyFallback(button) then BFCD.StartTicker(); end
    else
        BFCD.ClearButton(button, (button.BFCooldownActive or button.BFCooldownExternalActive) and true or false);
    end
end

function Util.RefreshNativeCooldownText()
    if Util.ApplyCooldownTextPolicy then Util.ApplyCooldownTextPolicy(); end
    local bars = Util.ActiveBars;
    if type(bars) == "table" then
        for bi = 1, #bars do
            local buttons = bars[bi] and bars[bi].Buttons;
            if type(buttons) == "table" then
                for slot = 1, #buttons do
                    local button = buttons[slot];
                    if button and button.UpdateCooldown then
                        pcall(button.UpdateCooldown, button);
                    end
                end
            end
        end
    end
    local active = BFCD.UpdateAll();
    if (Util.GetNativeCooldownTextEnabled and Util.GetNativeCooldownTextEnabled()) or (Util.GetOmniCCCooldownTextEnabled and Util.GetOmniCCCooldownTextEnabled()) or active then
        BFCD.StartTicker();
    end
end

function Util.SetNativeCooldownTextEnabled(enabled)
    local cfg = BFCD_Settings();
    cfg.NativeEnabled = enabled and true or false;
    if cfg.NativeEnabled and cfg.OmniCCEnabled then
        cfg.OmniCCEnabled = false;
        BFCD_Print("Integrations changed: OmniCC cooldown mode was automatically turned OFF because ButtonForge native cooldown numbers were turned ON.", 1, 0.82, 0.2)
    end
    if Util.ApplyCooldownTextPolicy then Util.ApplyCooldownTextPolicy(); end
    if cfg.NativeEnabled then
        Util.RefreshNativeCooldownText();
    else
        BFCD.UpdateAll();
        if Util.RefreshDrDamage then Util.RefreshDrDamage(true); end
    end
    BFCD_Print("ButtonForge native cooldown numbers: "..(cfg.NativeEnabled and "on" or "off"))
end

function Util.SetOmniCCCooldownTextEnabled(enabled)
    local cfg = BFCD_Settings();
    cfg.OmniCCEnabled = enabled and true or false;
    if cfg.OmniCCEnabled and cfg.NativeEnabled then
        cfg.NativeEnabled = false;
        BFCD.UpdateAll();
        BFCD_Print("General changed: ButtonForge native cooldown numbers were automatically turned OFF because OmniCC cooldown mode was turned ON.", 1, 0.82, 0.2)
    end
    if Util.ApplyCooldownTextPolicy then Util.ApplyCooldownTextPolicy(); end
    if cfg.OmniCCEnabled then
        Util.RefreshNativeCooldownText();
    else
        BFCD.UpdateAll();
        if Util.RefreshDrDamage then Util.RefreshDrDamage(true); end
    end
    BFCD_Print("OmniCC cooldown text on ButtonForge buttons: "..(cfg.OmniCCEnabled and "on" or "off")..((cfg.OmniCCEnabled and not Util.IsOmniCCAvailable()) and " (OmniCC not loaded yet)" or ""))
end

function Util.SetHideDrDamageDuringCooldownTextEnabled(enabled)
    local cfg = BFCD_Settings();
    cfg.HideDrDamage = enabled and true or false;
    if cfg.HideDrDamage then
        if Util.RefreshNativeCooldownText then Util.RefreshNativeCooldownText(); else BFCD.UpdateAll(); end
    elseif Util.RefreshDrDamage then
        Util.RefreshDrDamage(true);
    end
    BFCD_Print("Hide DrDamage while cooldown numbers are active: "..(cfg.HideDrDamage and "on" or "off"))
end

-- Core cooldown events already call UpdateCooldown, which notifies this
-- module per button. Do not add a second global refresh for those events.
BFCD.Frame = CreateFrame("Frame");
if Util.RegisterCallback then
    Util.RegisterCallback(function(_, event, name)
        if event == "INITIALISED" then
            BFCD.InitialRefreshPending = true;
            BFCD.StartTicker();
        elseif event == "BUTTON_ALLOCATED" or event == "BUTTON_DEALLOCATED" then
            local widget = name and _G[name];
            local button = widget and widget.ParentButton;
            if event == "BUTTON_DEALLOCATED" then
                if button then BFCD.ClearButton(button, false); end
            elseif button and button.WCooldown then
                local cfg = BFCD_Settings();
                local allow = cfg.OmniCCEnabled == true and cfg.NativeEnabled ~= true and not BFCD_ShouldUseOmniCCTinyFallback(button);
                BFCD_SetCooldownFrameOmniCCAllowed(button.WCooldown, allow);
            end
        end
    end, nil);
end
