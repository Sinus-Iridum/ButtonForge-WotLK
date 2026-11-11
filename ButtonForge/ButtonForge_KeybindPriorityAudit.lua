--[[
    ButtonForge WotLK 3.3.5a
    v1.71.035: keybind priority / ownership audit.

    Read-only diagnostics for duplicated ESDF-style keys across normal bars,
    bonus bars, stance pages, and any stale/obsolete vehicle-control bars.
    This file does not change bindings, buttons, visibility, or saved bars.
]]

local Util = BFUtil;
local Const = BFConst;

local VERSION = (GetAddOnMetadata and GetAddOnMetadata("ButtonForge", "X-Fork-Version")) or "?";

local function Print(msg, r, g, b)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("ButtonForge: "..tostring(msg), r or 0.75, g or 1, b or 0.35, 1);
    end
end

local function BoolText(v)
    if v == nil then return "n/a"; end
    return v and "true" or "false";
end

local function SafeCall(fn, ...)
    if type(fn) ~= "function" then return nil; end
    local ok, a, b, c, d = pcall(fn, ...);
    if ok then return a, b, c, d; end
    return nil;
end

local function UpperKey(key)
    if not key or key == "" then return nil; end
    return string.upper(tostring(key));
end

local function BarName(bar, index)
    if not bar then return "#"..tostring(index or "?"); end
    local save = bar.BarSave;
    local label = save and save.Label;
    if label and label ~= "" then return tostring(label); end
    return "#"..tostring(index or "?");
end

local function WidgetShown(widget)
    if not widget then return "no-widget"; end
    local shown = widget.IsShown and widget:IsShown();
    local visible = widget.IsVisible and widget:IsVisible();
    if shown and visible then return "shown/visible"; end
    if shown then return "shown/not-visible"; end
    return "hidden";
end

local function BarShown(bar)
    if not bar then return "unknown"; end
    local cf = bar.ControlFrame;
    local bf = bar.ButtonFrame;
    local a = cf and WidgetShown(cf) or "no-control";
    local b = bf and WidgetShown(bf) or "no-buttons";
    return "control="..a..", buttons="..b;
end

local function ClassifyBar(bar)
    local save = bar and bar.BarSave or {};
    local label = save and save.Label and string.lower(tostring(save.Label)) or "";
    if save and (save.ControlBar == true or label == "vehicle / control") then
        return "obsolete-control", "obsolete experimental Vehicle / Control bar";
    end
    if save and save.BonusBar == true then
        return "bonus", "ButtonForge BonusBar";
    end
    if save and save.StanceGroup then
        return "stance", "stance group "..tostring(save.StanceGroup)..(save.StancePage and (" page "..tostring(save.StancePage)) or "");
    end
    return "normal", "normal ButtonForge bar";
end

local function CurrentGameStateText()
    local inCombat = InCombatLockdown and InCombatLockdown() and true or false;
    local inVehicle = SafeCall(UnitInVehicle, "player");
    local hasVehicleUI = SafeCall(UnitHasVehicleUI, "player");
    local canExit = SafeCall(CanExitVehicle);
    local offset = SafeCall(GetBonusBarOffset);
    local petExists = UnitExists and UnitExists("pet") and true or false;
    local channel = SafeCall(UnitChannelInfo, "player");
    local cast = SafeCall(UnitCastingInfo, "player");
    return "combat="..BoolText(inCombat).."  UnitInVehicle="..BoolText(inVehicle).."  UnitHasVehicleUI="..BoolText(hasVehicleUI).."  CanExitVehicle="..BoolText(canExit).."  BonusOffset="..tostring(offset or 0).."  pet="..BoolText(petExists).."  cast="..tostring(cast or "none").."  channel="..tostring(channel or "none");
end

local function CollectKeyOwners(filterKey)
    local ownersByKey = {};
    local allOwners = {};
    filterKey = UpperKey(filterKey);

    if not Util or type(Util.ActiveBars) ~= "table" then
        return ownersByKey, allOwners;
    end

    for bi = 1, #Util.ActiveBars do
        local bar = Util.ActiveBars[bi];
        local save = bar and bar.BarSave or {};
        local buttons = bar and bar.Buttons;
        local class, desc = ClassifyBar(bar);
        local barName = BarName(bar, bi);
        if type(buttons) == "table" then
            for slot = 1, #buttons do
                local btn = buttons[slot];
                local bsave = btn and btn.ButtonSave;
                local key = UpperKey(bsave and bsave.KeyBinding);
                if key and (not filterKey or key == filterKey) then
                    local widget = btn and btn.Widget;
                    local frame = bar and bar.ButtonFrame;
                    local isBonus = frame and frame:GetAttribute("BFBonusBar") == true;
                    local eligible = frame and frame:IsShown() and (not isBonus or frame:GetAttribute("state-bfbonus") == "active");
                    local owner = {
                        Key = key,
                        Bar = barName,
                        BarIndex = bi,
                        Slot = slot,
                        Class = class,
                        ClassDesc = desc,
                        BarShown = BarShown(bar),
                        ButtonShown = WidgetShown(widget),
                        StanceGroup = save and save.StanceGroup,
                        StancePage = save and save.StancePage,
                        BonusBar = save and save.BonusBar and true or false,
                        HVehicle = save and save.HVehicle,
                        HBonusBar = save and save.HBonusBar,
                        VDriver = save and save.VDriver,
                        WidgetName = widget and widget.GetName and widget:GetName() or "n/a",
                        BindingEligible = eligible and true or false,
                        BindingPriority = isBonus and 1 or 0,
                    };
                    ownersByKey[key] = ownersByKey[key] or {};
                    table.insert(ownersByKey[key], owner);
                    table.insert(allOwners, owner);
                end
            end
        end
    end
    return ownersByKey, allOwners;
end

local function SameStanceReuse(entries)
    if #entries <= 1 then return false; end
    local group = entries[1].StanceGroup;
    if not group then return false; end
    for i = 2, #entries do
        if entries[i].StanceGroup ~= group then return false; end
    end
    return true;
end

local function HasClass(entries, class)
    for i = 1, #entries do if entries[i].Class == class then return true; end end
    return false;
end

local function HasHiddenOwner(entries)
    for i = 1, #entries do
        local e = entries[i];
        if e.ButtonShown ~= "shown/visible" then return true; end
    end
    return false;
end

local function RiskFor(entries, actual)
    if #entries <= 1 then
        if entries[1] and entries[1].ButtonShown ~= "shown/visible" then return "INFO", "single saved key on hidden/not-visible ButtonForge button"; end
        return "OK", "single ButtonForge owner";
    end
    if HasClass(entries, "obsolete-control") then
        return "CRITICAL", "obsolete Vehicle / Control bar owns this key";
    end
    if SameStanceReuse(entries) then
        return "OK", "same stance-group/page reuse";
    end
    local hasNormal = HasClass(entries, "normal");
    local hasBonus = HasClass(entries, "bonus");
    local hasStance = HasClass(entries, "stance");
    local hidden = HasHiddenOwner(entries);
    if hasNormal and hasBonus then
        local expected, rank, count = nil, -1, 0;
        for i = 1, #entries do
            local e = entries[i];
            if e.BindingEligible then
                if e.BindingPriority > rank then expected, rank, count = e, e.BindingPriority, 1;
                elseif e.BindingPriority == rank then count = count + 1; end
            end
        end
        if count == 1 then
            if actual == "CLICK "..expected.WidgetName..":LeftButton" then
                return "OK", "normal + BonusBar reuse; effective key target matches the active priority policy";
            end
            return "HIGH", "effective key target differs from the expected active ButtonForge owner; check other overrides";
        elseif count > 1 then
            return "MEDIUM", "multiple eligible owners at the same priority; their existing update order still decides";
        end
        for i = 1, #entries do
            if actual == "CLICK "..entries[i].WidgetName..":LeftButton" then
                return "HIGH", "inactive ButtonForge owner still receives this key";
            end
        end
        return "INFO", "all saved ButtonForge owners are inactive; the key is released";
    end
    if hasNormal and hasStance then
        return hidden and "HIGH" or "MEDIUM", "normal + stance/special page share this key";
    end
    if hidden then
        return "HIGH", "duplicate key includes hidden/not-visible owner; possible stale override-binding risk";
    end
    return "MEDIUM", "duplicate key across different ButtonForge bars";
end

local function SortKeys(keys)
    table.sort(keys, function(a, b) return tostring(a) < tostring(b); end);
end

function Util.BuildKeybindPriorityAudit(filterKey)
    local byKey, allOwners = CollectKeyOwners(filterKey);
    local lines = {};
    local keys = {};
    for key in pairs(byKey) do table.insert(keys, key); end
    SortKeys(keys);

    table.insert(lines, "ButtonForge Keybind Priority / Ownership Audit");
    table.insert(lines, "Build: "..VERSION);
    table.insert(lines, "State: "..CurrentGameStateText());
    table.insert(lines, "Active policy: shown BonusBar in bonusbar:5 > shown normal bars. Hidden bars and inactive BonusBar previews release keys. This report is read-only.");
    table.insert(lines, "Future vehicle/control ownership remains deferred; no dedicated Vehicle Bar is installed. Same-priority duplicate ownership retains existing behavior.");
    table.insert(lines, "");

    local riskCounts = { OK = 0, INFO = 0, MEDIUM = 0, HIGH = 0, CRITICAL = 0 };
    local duplicateKeys = 0;
    local hiddenOwners = 0;
    for i = 1, #allOwners do if allOwners[i].ButtonShown ~= "shown/visible" then hiddenOwners = hiddenOwners + 1; end end

    if #keys == 0 then
        table.insert(lines, filterKey and ("No ButtonForge owner found for key: "..tostring(filterKey)) or "No ButtonForge keybinds found.");
    end

    for ki = 1, #keys do
        local key = keys[ki];
        local entries = byKey[key] or {};
        local actual = SafeCall(GetBindingAction, key, true) or "unavailable";
        local risk, reason = RiskFor(entries, actual);
        riskCounts[risk] = (riskCounts[risk] or 0) + 1;
        if #entries > 1 then duplicateKeys = duplicateKeys + 1; end
        table.insert(lines, key.." -> "..risk.."  ("..tostring(#entries).." owner"..(#entries == 1 and "" or "s")..")  "..reason);
        table.insert(lines, "  Effective key target: "..tostring(actual));
        for i = 1, #entries do
            local e = entries[i];
            local extras = {};
            table.insert(extras, e.ClassDesc or e.Class or "unknown");
            if e.StanceGroup then table.insert(extras, "stanceGroup="..tostring(e.StanceGroup)); end
            if e.StancePage then table.insert(extras, "page="..tostring(e.StancePage)); end
            if e.BonusBar then table.insert(extras, "BonusBar=true"); end
            if e.HVehicle ~= nil then table.insert(extras, "HVehicle="..tostring(e.HVehicle)); end
            if e.HBonusBar ~= nil then table.insert(extras, "HBonusBar="..tostring(e.HBonusBar)); end
            table.insert(lines, "  - "..tostring(e.Bar).." button "..tostring(e.Slot).."  ["..table.concat(extras, ", ").."]");
            table.insert(lines, "    frame: "..tostring(e.ButtonShown).."; bar: "..tostring(e.BarShown).."; widget="..tostring(e.WidgetName));
            table.insert(lines, "    binding eligible="..tostring(e.BindingEligible).."; priority="..(e.BindingPriority == 1 and "bonus" or "normal"));
        end
    end

    table.insert(lines, "");
    table.insert(lines, "Summary: owners="..tostring(#allOwners)..", duplicateKeys="..tostring(duplicateKeys)..", hiddenOrNotVisibleOwners="..tostring(hiddenOwners)..", OK="..tostring(riskCounts.OK or 0)..", INFO="..tostring(riskCounts.INFO or 0)..", MEDIUM="..tostring(riskCounts.MEDIUM or 0)..", HIGH="..tostring(riskCounts.HIGH or 0)..", CRITICAL="..tostring(riskCounts.CRITICAL or 0)..".");
    table.insert(lines, "Interpretation: HIGH/CRITICAL does not automatically mean delete binds. It means the current setup can plausibly steal keys if a hidden/special bar keeps override ownership during combat.");
    table.insert(lines, "Recommended safe test: run this before combat, during bonus/vehicle/control state, and after leaving that state. Compare which key owners remain hidden/not-visible.");
    return table.concat(lines, "\n"), riskCounts;
end

function Util.KeybindPriorityAudit(filterKey)
    local report, counts = Util.BuildKeybindPriorityAudit(filterKey);
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    ButtonForgeGlobalSettings.LastKeybindPriorityAudit = report;
    local critical = counts and (counts.CRITICAL or 0) or 0;
    local high = counts and (counts.HIGH or 0) or 0;
    Print("Keybind priority audit saved to ButtonForgeGlobalSettings.LastKeybindPriorityAudit. HIGH="..tostring(high).." CRITICAL="..tostring(critical)..".", (critical > 0 or high > 0) and 1 or 0.65, (critical > 0 or high > 0) and 0.55 or 1, 0.25);
    for line in string.gmatch(report, "[^\n]+") do
        Print(line, 0.82, 0.82, 0.82);
    end
    return report, counts;
end

-- Optional focused helper for ESDF users: audits the most likely movement-adjacent keys.
function Util.KeybindPriorityAuditESDF()
    local keys = {"Q","W","E","R","T","A","S","D","F","G","Z","X","C","V","1","2","3","4","5"};
    local combined = {};
    for i = 1, #keys do
        local report = Util.BuildKeybindPriorityAudit(keys[i]);
        table.insert(combined, report);
        table.insert(combined, "");
    end
    local out = table.concat(combined, "\n");
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    ButtonForgeGlobalSettings.LastKeybindPriorityAuditESDF = out;
    Print("ESDF keybind priority audit saved to ButtonForgeGlobalSettings.LastKeybindPriorityAuditESDF.", 0.7, 1, 0.2);
    return out;
end

-- Slash wrapper. Put this after UserFunctions and before ButtonForge_Slash dispatch.
local oldSlash = ButtonForge_BufoSlashHandler;
ButtonForge_BufoSlashHandler = function(msg, editbox)
    local raw = string.lower((tostring(msg or ""):gsub("^%s+", ""):gsub("%s+$", "")));
    if raw == "keypriorityaudit" or raw == "-keypriorityaudit" or raw == "keybindpriority" or raw == "-keybindpriority" or raw == "keyownershipaudit" or raw == "-keyownershipaudit" or raw == "keystate" or raw == "-keystate" then
        return Util.KeybindPriorityAudit();
    end
    if raw == "keypriorityesdf" or raw == "-keypriorityesdf" or raw == "keybindpriorityesdf" or raw == "-keybindpriorityesdf" then
        return Util.KeybindPriorityAuditESDF();
    end
    local key = string.match(raw, "^%-?keypriorityaudit%s+(.+)$") or string.match(raw, "^%-?keybindpriority%s+(.+)$") or string.match(raw, "^%-?keyownershipaudit%s+(.+)$");
    if key and key ~= "" then
        return Util.KeybindPriorityAudit(key);
    end
    if oldSlash then return oldSlash(msg, editbox); end
end

