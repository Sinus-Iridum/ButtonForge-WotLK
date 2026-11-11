-- ButtonForge WotLK 3.3.5a: lifecycle repair and startup diagnostics.
local Util, Bar = BFUtil, BFBar;
if not Util or not Bar then return; end
local Stats = { loads=0, loadMs=0, newBars=0, visualRefreshes=0, rebuilds=0, visualMs=0 };
Util.StabilityStats = Stats;

local function Now()
    if debugprofilestop then return debugprofilestop(); end
    return (GetTime and GetTime() or 0) * 1000;
end
local function Print(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("ButtonForge: "..tostring(text), 0.7, 1, 0.8); end
end
local function Copy(value, seen)
    if type(value) ~= "table" then return value; end
    seen = seen or {};
    if seen[value] then return seen[value]; end
    local out = {}; seen[value] = out;
    for k,v in pairs(value) do out[Copy(k,seen)] = Copy(v,seen); end
    return out;
end
local function Backup(reason, value)
    local store = ButtonForgeSave.StabilityRecovery037;
    if type(store) ~= "table" then
        store = { PreviousRecovery=store }; ButtonForgeSave.StabilityRecovery037 = store;
    end
    table.insert(store, { Reason=reason, Original=Copy(value) });
end
local function Finite(value)
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge;
end

-- Only malformed fields are changed. Keep unknown fields, extra saved slots,
-- profile snapshots, macros and valid large collection bars intact.
function Util.NormalizeBarSave(save, index)
    if type(ButtonForgeSave) ~= "table" then Util.EnsureSavedDataShape(true); end
    local original, changed = save, false;
    local function BeforeChange()
        if not changed then Backup("bar "..tostring(index or "new"), original); changed = true; end
    end
    if type(save) ~= "table" then BeforeChange(); save = {}; end
    local max = BFConst.MaxButtonsPerBar or 1500;
    local function Number(field, default, integer, minimum, maximum)
        local value = tonumber(save[field]);
        if not Finite(value) or (minimum and value < minimum) or (maximum and value > maximum) then value = default; end
        if integer then value = math.floor(value); end
        if save[field] ~= value then BeforeChange(); save[field] = value; end
    end
    Number("Rows", 1, true, 1, max);
    Number("Cols", 1, true, 1, max);
    if save.Rows * save.Cols > max then
        BeforeChange(); save.Rows = math.max(1, math.floor(max / save.Cols));
    end
    Number("Scale", 1, false, 0.000001);
    Number("Left", 0, false);
    Number("Top", 0, false);
    Number("Order", math.max(0,(tonumber(index) or 1)-1), true, 0, BFConst.MaxButtonsTotal or 5000);
    if save.ButtonGap ~= nil then Number("ButtonGap", BFConst.BG or 6, false, 0, 64); end
    if save.Alpha ~= nil then Number("Alpha", 1, false, 0, 1); end
    if save.VDriver ~= nil and type(save.VDriver) ~= "string" then BeforeChange(); save.VDriver = ""; end
    if save.StanceLiveVDriver ~= nil and type(save.StanceLiveVDriver) ~= "string" then BeforeChange(); save.StanceLiveVDriver = nil; end
    if save.Label ~= nil and type(save.Label) ~= "string" then BeforeChange(); save.Label = ""; end
    local defaults = { HSpec1=false, HSpec2=false, HVehicle=true, HBonusBar=true,
        BonusBar=false, GridAlwaysOn=true, ButtonsLocked=false, TooltipsOn=true };
    for key,default in pairs(defaults) do
        if save[key] ~= nil and type(save[key]) ~= "boolean" then BeforeChange(); save[key] = default; end
    end
    if type(save.Buttons) ~= "table" then BeforeChange(); save.Buttons = {}; end
    for slot = 1, save.Rows * save.Cols do
        -- Missing slots are populated by the original constructor. Keeping an
        -- empty array empty also retains its normal new-bar capacity checks.
        if save.Buttons[slot] ~= nil and type(save.Buttons[slot]) ~= "table" then BeforeChange(); save.Buttons[slot] = {}; end
        local button = save.Buttons[slot];
        if button and button.KeyBinding ~= nil and type(button.KeyBinding) ~= "string" then
            BeforeChange(); button.KeyBinding = nil;
        end
    end
    return save, changed;
end

local OriginalEnsure = Util.EnsureSavedDataShape;
function Util.EnsureSavedDataShape(silent)
    local root = ButtonForgeSave;
    if root ~= nil and type(root) ~= "table" then
        ButtonForgeSave = {}; Backup("invalid saved root", root);
    end
    local oldBars = type(ButtonForgeSave) == "table" and ButtonForgeSave.Bars;
    local save = OriginalEnsure(silent);
    if oldBars ~= nil and type(oldBars) ~= "table" then Backup("invalid bar list", oldBars); end
    return save;
end
function Util.NormalizeSavedBars()
    local save = Util.EnsureSavedDataShape(true);
    if save.VehicleControlRemovedBackup ~= nil and type(save.VehicleControlRemovedBackup) ~= "table" then
        Backup("invalid removed-control backup",save.VehicleControlRemovedBackup);
        save.VehicleControlRemovedBackup = {};
    end
    local keys, sparse = {}, false;
    for key in pairs(save.Bars) do
        if Finite(key) and key >= 1 and key == math.floor(key) then table.insert(keys,key);
        else sparse = true; end
    end
    table.sort(keys);
    for i=1,#keys do if keys[i] ~= i then sparse = true; end end
    if sparse then
        Backup("non-array bar list", save.Bars);
        local bars = {}; for i=1,#keys do bars[i] = save.Bars[keys[i]]; end
        save.Bars = bars;
    end
    for i=1,#save.Bars do save.Bars[i] = Util.NormalizeBarSave(save.Bars[i],i); end
    return save.Bars;
end

-- Reused action widgets can remain disabled after their previous bar hid.
-- Synchronize them explicitly without altering any saved keys or ownership rules.
function Bar:SyncButtonState(rebuild)
    if InCombatLockdown() or not self.ButtonFrame then return false; end
    if rebuild then
        self.ButtonFrame:Execute("wipe(Buttons);");
        for i=1,#(self.Buttons or {}) do
            self.ButtonFrame:SetFrameRef("Button", self.Buttons[i].Widget);
            self.ButtonFrame:Execute('tinsert(Buttons, owner:GetFrameRef("Button"));');
        end
    end
    local shown = self.ButtonFrame:IsShown();
    for i=1,#(self.Buttons or {}) do
        local widget = self.Buttons[i].Widget;
        if shown then widget:Enable(); else widget:Disable(); end
    end
    return true;
end
local OriginalSetVD = Bar.SetVD;
function Bar:SetVD(text)
    if InCombatLockdown() then return OriginalSetVD(self,text); end
    local result = OriginalSetVD(self,text);
    local prefix = "";
    if not self.TempVDSet then
        if self.BarSave.HSpec1 then prefix=prefix.."[spec:1] hide; "; end
        if self.BarSave.HSpec2 then prefix=prefix.."[spec:2] hide; "; end
        if self.BarSave.HVehicle then prefix=prefix.."[vehicleui] hide; "; end
        if self.BarSave.HBonusBar then prefix=prefix.."[bonusbar:5] hide; "; end
    end
    self.StabilityDriver = self.TempVDSet and "show" or prefix..((text and text~="") and text or "show");
    self:SyncButtonState(false);
    return result;
end
for _,method in ipairs({"SetNumButtons", "SetButtonsFromSave"}) do
    local original = Bar[method];
    Bar[method] = function(self,...)
        local result = original(self,...);
        self:SyncButtonState(false);
        return result;
    end;
end
local OriginalConfigure = Bar.Configure;
function Bar:Configure(save)
    if InCombatLockdown() then return; end
    save = Util.NormalizeBarSave(save);
    return OriginalConfigure(self,save);
end
local OriginalNewBar = Util.NewBar;
function Util.NewBar(left,top,save)
    if save ~= nil and not InCombatLockdown() then
        local original = save;
        save = Util.NormalizeBarSave(save);
        if original ~= save and type(ButtonForgeSave.Bars) == "table" then
            for i=1,#ButtonForgeSave.Bars do
                if ButtonForgeSave.Bars[i] == original then ButtonForgeSave.Bars[i] = save; break; end
            end
        end
    end
    local bar = OriginalNewBar(left,top,save);
    if bar then Stats.newBars = Stats.newBars+1; end
    return bar;
end
local OriginalLoad = Util.Load;
function Util.Load(...)
    Util.NormalizeSavedBars();
    local started = Now();
    local result = OriginalLoad(...);
    Stats.loads, Stats.loadMs = Stats.loads+1, Now()-started;
    return result;
end
local OriginalVisual = Util.RefreshLiveButtonVisuals;
function Util.RefreshLiveButtonVisuals(silent,softOnly)
    local started = Now();
    if not InCombatLockdown() then
        Stats.visualRefreshes = Stats.visualRefreshes+1;
        if not softOnly then Stats.rebuilds=Stats.rebuilds+1; end
    end
    local result = OriginalVisual(silent,softOnly);
    Stats.visualMs = Stats.visualMs + Now()-started;
    for i=1,#(Util.ActiveBars or {}) do Util.ActiveBars[i]:SyncButtonState(false); end
    return result;
end
local OriginalRepair = Util.RepairButtonLayers;
function Util.RepairButtonLayers(silent)
    if InCombatLockdown() then return OriginalRepair(silent); end
    local result = OriginalRepair(silent);
    for i=1,#(Util.ActiveBars or {}) do Util.ActiveBars[i]:SyncButtonState(true); end
    return result;
end

local function SaveReport(lines)
    local report = table.concat(lines,"\n");
    if type(ButtonForgeGlobalSettings) == "table" then ButtonForgeGlobalSettings.LastStabilityReport = report; end
    for i=1,#lines do Print(lines[i]); end
    return report;
end
function Util.StartupStatus()
    local slots=0;
    for i=1,#(Util.ActiveBars or {}) do slots=slots+#(Util.ActiveBars[i].Buttons or {}); end
    local version = (GetAddOnMetadata and GetAddOnMetadata("ButtonForge", "X-Fork-Version")) or "?";
    return SaveReport({string.format("v%s: loads=%d, initial bar load=%.1f ms, bars=%d, slots=%d", version,Stats.loads,Stats.loadMs,#(Util.ActiveBars or {}),slots),
        string.format("visual refreshes=%d, full rebuild requests=%d, total visual refresh=%.1f ms; bar configurations=%d",Stats.visualRefreshes,Stats.rebuilds,Stats.visualMs,Stats.newBars),
        "Timings cover ButtonForge bar/visual work, not the complete client login."});
end
function Util.BarStabilityReport(label)
    label = string.lower(label or "SideA");
    local version = (GetAddOnMetadata and GetAddOnMetadata("ButtonForge", "X-Fork-Version")) or "?";
    local lines = {"v"..version.." bar state; combat="..tostring(InCombatLockdown())};
    local found = false;
    for i=1,#(Util.ActiveBars or {}) do
        local bar=Util.ActiveBars[i]; local save=bar.BarSave or {};
        if string.lower(tostring(save.Label or "")) == label then
            found = true;
            local frame=bar.ButtonFrame;
            table.insert(lines,tostring(save.Label)..": shown="..tostring(frame:IsShown())..", visible="..tostring(frame:IsVisible())..", driver="..tostring(bar.StabilityDriver)..", state="..tostring(frame:GetAttribute("state-visibility")));
            for slot=1,#(bar.Buttons or {}) do
                local button=bar.Buttons[slot]; local w=button.Widget;
                local key=button.ButtonSave and button.ButtonSave.KeyBinding;
                local action="";
                if key and GetBindingAction then local ok,a=pcall(GetBindingAction,key,true); if ok then action=tostring(a); end end
                table.insert(lines,string.format("slot %d %s: enabled=%s shown=%s mouse=%s key=%s owner=%s",slot,tostring(w:GetName()),tostring(w:IsEnabled()),tostring(w:IsShown()),tostring(w:IsMouseEnabled()),tostring(key or ""),action));
            end
        end
    end
    if GetMouseFocus then local focus=GetMouseFocus(); table.insert(lines,"mouse focus="..tostring(focus and focus:GetName())); end
    if not found then table.insert(lines,"No matching live bar: "..label); end
    return SaveReport(lines);
end
local PreviousSlash = ButtonForge_BufoSlashHandler;
ButtonForge_BufoSlashHandler = function(message,...)
    local command,arg = string.match(tostring(message or ""),"^%s*%-?([%w]+)%s*(.-)%s*$");
    command = string.lower(command or "");
    if command == "startupstatus" then return Util.StartupStatus(); end
    if command == "stability" then return Util.BarStabilityReport(arg~="" and arg or "SideA"); end
    return PreviousSlash(message,...);
end;
