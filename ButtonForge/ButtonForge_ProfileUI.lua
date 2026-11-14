--[[
    ButtonForge Full Options UI for WotLK 3.3.5a
    v1.70.009: refreshes Macro Manager capture labels, adds quick combo dropdowns, and reflows input behavior rows.
    v1.70.007: adds Macro Manager input-combo controls and minimap Macro Manager action support.
    v1.70.004: Macro Manager polish hooks, safer macro import confirmations, and compact Macros tab cleanup.
    v1.70.003: Macro Manager visibility/rebuild, raw cache import polish, and Tools macro import helpers.
    v1.70.002: adds standalone Macro Manager launcher and macros-cache.txt import workflow.
    v1.70.001: polishes Macro Library with folders, icon picker, drag assignment, and SDM/MacroBank import.
    v1.70.000: adds global ButtonForge Macro Library tab and secure BF macro buttons.
    v1.69.020: scope map/catalog/subprofile polish and Titan Panel launcher support.
    v1.69.019: expands Scope Map/tooltips and adds subprofile copy/export/import polish.
    v1.69.012: adds independent Profile Subprofiles for cleaner profile experiments.
    v1.69.014: adds optional option-scope tooltip tags and a searchable scope navigator.
    v1.69.011: polishes minimap capture tooltips, icon alignment, button spacing, and dropdown strata.
    v1.69.010: polishes minimap UI, adds drag-combo guard, compact combo picker, and assigned-actions subpanel.
    v1.69.009: adds minimap button with customizable click-combo actions.
    v1.69.008: adds immediate usability refresh for player power/spellcast events.
    v1.69.007: adds GUI version display and Bartender/Blizzard import geometry options.
    v1.65.003: moves text-style controls to Bars, improves value fields, and avoids TextStyle nil-call.
    v1.65.002: polishes text-style UI boxes/tooltips and cooldown panel spacing.
    v1.65.000: adds ButtonForge-owned text style controls.
    v1.64.004: moves Cooldown Text explanations into tooltips to avoid checkbox association confusion.
    v1.64.003: clarifies cooldown-number UI warnings and OmniCC fallback wording.
    v1.69.004: polishes Dual Spec combined status, reports, and reset safety confirmations.
    v1.69.003: adds Dual Spec per-bar layout snapshots.
    v1.69.002: adds Dual Spec per-bar button snapshots.
    v1.69.001: adds KBP source/destination selectors in Import/Export.
    v1.69.000: adds dedicated Dual Spec tab after Stances.
    v1.67.002: stacks text color rows vertically and re-centers font dropdown labels.
    v1.67.000: adds ButtonForge-owned text color pickers and cooldown range colors.
    v1.66.000: adds Button Text Style font presets and clearer OmniCC fallback wording.
    v1.65.004: adds optional ESC-close GUI setting and polishes Bars text-style layout.
    v1.64.002: moves native BF cooldown numbers to General and adds OmniCC tiny-button fallback.
    v1.64.001: adds optional OmniCC cooldown handoff with mutual exclusion.
    v1.64.000: adds optional native ButtonForge cooldown numbers in Integrations.
    v1.63.001: renames/reorders the external-addon tab to Integrations and widens the standalone UI.
    v1.63.000: adds Compatibility tab for DrDamage, ActionBarSaver, and KeyBindingsProfiler.
    v1.62.000: adds optional DrDamage text integration for ButtonForge buttons.
    v1.61.000: adds Transfer option to center imported bars.
    v1.60.000: adds Transfer copy modes that include keybinds.
    v1.59.000: adds a standalone dynamic ButtonForge keybind GUI.
    v1.58.000: adds dual-spec ButtonForge keybind profile switching.
    v1.57.000: adds ButtonForge-only keybind profiles in Tools > Keybind manager.
    v1.56.000: adds an optional Tools > Duplicate checkbox to center newly duplicated bars/groups.
    v1.52.000: adds exact numeric bar positioning controls to the Bars tab.
    Alpha51: makes Bars tab scrollable and adds advanced visibility presets.
    Alpha47: adds portable Import/Export string tab.
    Alpha46: adds optional keybind import for Blizzard/Bartender action-bar imports.
    Alpha44: adds safety polish: stance mode locks, auto-backup, setup/keybind reports, and Help tab.
    Alpha43: adds Repair tab with restore points, layout scanner, and safe repair actions.
    Alpha38: cleans up the Tools > Duplicate layout: symmetric bar/group rows and shared copy-mode placement.
    Alpha37: moves Tools after Stance and makes the Tools tab scrollable.
    Alpha36: adds Tools tab: duplicate bars/groups, presets, keybind scan, and action-bar import.
    Alpha35: moves Transfer tab after Profiles in the standalone GUI.
    Alpha25: fixes Transfer tab profile selector init ordering.

    A Wrath-native multi-tab Interface Options panel that exposes the slash-command
    features added during the 3.3.5a backport: profiles, bar settings, stance-page
    helpers, and command shortcuts.
]]

local Util = BFUtil;
local Const = BFConst;

local UI = {
    built = false,
    tab = "General",
    tabs = {},
    selectedBFMacro = nil,
    bfMacroSearch = "",
    bfMacroBlizzSource = nil,
    bfMacroAssignBar = nil,
    pages = {},
    selectedProfile = nil,
    copyProfile = nil,
    selectedSubProfile = nil,
    subCopyProfile = nil,
    subCopySubProfile = nil,
    pendingCopySourceProfile = nil,
    pendingCopySourceSubProfile = nil,
    pendingCopyDestProfile = nil,
    pendingCopyDestSubProfile = nil,
    selectedBar = nil,
    selectedStanceGroup = nil,
    selectedStancePage = nil,
    stanceMode = "auto",
    dualSpecBar = nil,
    dualSpecBehavior = nil,
    dualSpecButtonBehavior = nil,
    dualSpecLayoutBehavior = nil,
    minimapCombo = "LeftButton",
    minimapAction = "Toggle edit mode",
    minimapDragCombo = "LeftButton",
    transferProfile = nil,
    transferProfileBar = nil,
    transferCurrentBar = nil,
    transferMode = "Full bar",
    importKeybinds = false,
    toolImportCopyGeometry = false,
    toolImportCenterCopy = false,
    exportType = "Current layout",
    exportMode = "Full",
    exportProfile = nil,
    exportBar = nil,
    exportGroup = nil,
    importName = nil,
    toolCenterCopy = false,
    keybindGuiBar = "All bars",
    keybindGuiSearch = "",
    compatABSProfile = nil,
    compatABSBar = "Action Bar 1 (1-12)",
    compatKBPProfile = nil,
    compatKBPSourceBar = nil,
    compatUseKBPKeys = false,
    compatCenterABS = false,
};

local cbCounter = 0;
local editCounter = 0;

local function BF_UI_EnsureGlobals()
    if type(ButtonForgeGlobalProfiles) ~= "table" then ButtonForgeGlobalProfiles = {}; end
    if type(ButtonForgeGlobalSettings) ~= "table" then ButtonForgeGlobalSettings = {}; end
    if type(ButtonForgeGlobalSettings.ActiveProfileByChar) ~= "table" then ButtonForgeGlobalSettings.ActiveProfileByChar = {}; end
    if type(ButtonForgeGlobalSettings.ActiveSubProfileByChar) ~= "table" then ButtonForgeGlobalSettings.ActiveSubProfileByChar = {}; end
    return ButtonForgeGlobalProfiles, ButtonForgeGlobalSettings;
end

BF_UI_EnsureGlobals();

local function BF_UI_AutoBackupEnabled()
    BF_UI_EnsureGlobals();
    if ButtonForgeGlobalSettings.AutoBackupRiskyActions == nil then ButtonForgeGlobalSettings.AutoBackupRiskyActions = true; end
    return ButtonForgeGlobalSettings.AutoBackupRiskyActions ~= false;
end

local function BF_UI_SetAutoBackupEnabled(enabled)
    BF_UI_EnsureGlobals();
    ButtonForgeGlobalSettings.AutoBackupRiskyActions = enabled and true or false;
    if BFUtil and BFUtil.SetAutoBackupRiskyActions then BFUtil.SetAutoBackupRiskyActions(enabled); end
end

local function BF_UI_RemoveSpecialFrame(frameName)
    if type(UISpecialFrames) ~= "table" then return; end
    for i = #UISpecialFrames, 1, -1 do
        if UISpecialFrames[i] == frameName then table.remove(UISpecialFrames, i); end
    end
end

local function BF_UI_ApplyEscapeCloseSetting()
    local frameName = "ButtonForgeFullUIFrame";
    if type(UISpecialFrames) ~= "table" then return; end
    BF_UI_RemoveSpecialFrame(frameName);
    if ButtonForgeGlobalSettings and ButtonForgeGlobalSettings.CloseGUIOnEscape == true then
        table.insert(UISpecialFrames, frameName);
    end
end

local function BF_UI_EscapeClosesGUIEnabled()
    BF_UI_EnsureGlobals();
    return ButtonForgeGlobalSettings.CloseGUIOnEscape == true;
end

local function BF_UI_SetEscapeClosesGUIEnabled(enabled)
    BF_UI_EnsureGlobals();
    ButtonForgeGlobalSettings.CloseGUIOnEscape = enabled and true or false;
    BF_UI_ApplyEscapeCloseSetting();
end

local function BF_UI_GetStanceLockSummary(group)
    if not group or group == "" then return "Stance group lock: no group selected"; end
    local mode = (BFUtil and BFUtil.GetStanceGroupMode and BFUtil.GetStanceGroupMode(group)) or "unknown";
    local locked = (BFUtil and BFUtil.IsStanceGroupModeLocked and BFUtil.IsStanceGroupModeLocked(group));
    return "Mode: "..tostring(mode or "unknown").."  |  "..(locked and "LOCKED" or "unlocked");
end

local function BF_UI_Print(msg, r, g, b)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("ButtonForge: "..tostring(msg), r or 0.5, g or 1, b or 0, 1);
    end
end

local function BF_UI_Trim(s)
    s = tostring(s or "");
    s = string.gsub(s, "^%s+", "");
    s = string.gsub(s, "%s+$", "");
    return s;
end

local function BF_UI_Key(name)
    name = BF_UI_Trim(name);
    if name == "" then return nil; end
    return string.upper(name);
end

local function BF_UI_CharKey()
    return (UnitName("player") or "Unknown").." - "..(GetRealmName() or "Unknown");
end

local function BF_UI_Quote(s)
    s = BF_UI_Trim(s);
    s = string.gsub(s, '"', "");
    return '"'..s..'"';
end

local function BF_UI_DeepCopy(orig)
    local t = type(orig);
    if t ~= "table" then return orig; end
    local copy = {};
    for k, v in pairs(orig) do
        copy[BF_UI_DeepCopy(k)] = BF_UI_DeepCopy(v);
    end
    return copy;
end

local function BF_UI_Exec(cmd)
    if InCombatLockdown and InCombatLockdown() then
        BF_UI_Print("Cannot change ButtonForge protected settings during combat.", 1, 0.2, 0.2);
        return false;
    end
    if type(ButtonForge_BufoSlashHandler) == "function" then
        ButtonForge_BufoSlashHandler(cmd);
        if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
        return true;
    end
    BF_UI_Print("ButtonForge slash handler is not loaded yet.", 1, 0.2, 0.2);
    return false;
end

local function BF_UI_BarLabel(bar, index)
    if not bar then return ""; end
    local label = bar.BarSave and bar.BarSave["Label"];
    if label and label ~= "" then return label; end
    return "#"..tostring(index or "?");
end

local function BF_UI_FindBar(name)
    if not name or name == "" or not Util or not Util.ActiveBars then return nil, nil; end
    local idx = tonumber(name);
    if idx and Util.ActiveBars[idx] then return Util.ActiveBars[idx], idx; end
    local upper = string.upper(tostring(name));
    for i = 1, #(Util.ActiveBars) do
        local bar = Util.ActiveBars[i];
        local label = BF_UI_BarLabel(bar, i);
        if string.upper(label) == upper then return bar, i; end
        if string.upper("#"..tostring(i)) == upper then return bar, i; end
    end
    return nil, nil;
end

local function BF_UI_IsStanceManagedBar(bar)
    local save = bar and bar.BarSave;
    return save and save["StanceGroup"] and save["StancePage"];
end

local function BF_UI_GetBarNames()
    local normal = {};
    local stance = {};
    if Util and Util.ActiveBars then
        for i = 1, #(Util.ActiveBars) do
            local bar = Util.ActiveBars[i];
            if BF_UI_IsStanceManagedBar(bar) then
                table.insert(stance, BF_UI_BarLabel(bar, i));
            else
                table.insert(normal, BF_UI_BarLabel(bar, i));
            end
        end
    end
    -- Normal bars first. Stance overlay pages are still listed, but after the
    -- regular bars so the UI does not default to an internal stance page.
    for i = 1, #stance do table.insert(normal, stance[i]); end
    return normal;
end

local function BF_UI_SelectFirstBarIfNeeded()
    if UI.selectedBar and BF_UI_FindBar(UI.selectedBar) then return; end
    if Util and Util.ActiveBars then
        for i = 1, #(Util.ActiveBars) do
            local bar = Util.ActiveBars[i];
            if bar and not BF_UI_IsStanceManagedBar(bar) then
                UI.selectedBar = BF_UI_BarLabel(bar, i);
                return;
            end
        end
    end
    local names = BF_UI_GetBarNames();
    UI.selectedBar = names[1];
end

local function BF_UI_GetSelectedBar()
    BF_UI_SelectFirstBarIfNeeded();
    return BF_UI_FindBar(UI.selectedBar);
end

local function BF_UI_ProfileExists(name)
    BF_UI_EnsureGlobals();
    local key = BF_UI_Key(name);
    return key and ButtonForgeGlobalProfiles[key] ~= nil;
end

local function BF_UI_GetProfileDisplayName(name)
    BF_UI_EnsureGlobals();
    local key = BF_UI_Key(name);
    local p = key and ButtonForgeGlobalProfiles[key];
    return p and (p.Name or name or key) or nil;
end

local function BF_UI_GetProfileNames()
    BF_UI_EnsureGlobals();
    local names = {};
    for key, profile in pairs(ButtonForgeGlobalProfiles) do
        table.insert(names, profile.Name or key);
    end
    table.sort(names, function(a, b) return string.lower(tostring(a)) < string.lower(tostring(b)); end);
    return names;
end

local BF_UI_SelectFirstProfileIfNeeded;

function BF_UI_GetProfileRecord(name)
    BF_UI_EnsureGlobals();
    local key = BF_UI_Key(name);
    return key and ButtonForgeGlobalProfiles[key] or nil, key;
end

function BF_UI_GetSubProfileNames(parentName)
    BF_UI_EnsureGlobals();
    if Util and Util.GetSubProfileNames then return Util.GetSubProfileNames(parentName); end
    local names = {};
    local profile = BF_UI_GetProfileRecord(parentName);
    local subs = profile and profile.SubProfiles;
    if type(subs) ~= "table" then return names; end
    for key, sub in pairs(subs) do
        if type(sub) == "table" then table.insert(names, sub.Name or key); else table.insert(names, key); end
    end
    table.sort(names, function(a, b) return string.lower(tostring(a)) < string.lower(tostring(b)); end);
    return names;
end

function BF_UI_SubProfileExists(parentName, subName)
    local profile = BF_UI_GetProfileRecord(parentName);
    local subs = profile and profile.SubProfiles;
    local key = BF_UI_Key(subName);
    return key and type(subs) == "table" and subs[key] ~= nil;
end

function BF_UI_GetSubProfileDisplayName(parentName, subName)
    local profile = BF_UI_GetProfileRecord(parentName);
    local subs = profile and profile.SubProfiles;
    local key = BF_UI_Key(subName);
    local sub = key and type(subs) == "table" and subs[key];
    return type(sub) == "table" and (sub.Name or subName or key) or nil;
end

function BF_UI_CountSubProfiles(parentName)
    local names = BF_UI_GetSubProfileNames(parentName);
    return #names;
end

function BF_UI_SelectFirstSubProfileIfNeeded()
    BF_UI_SelectFirstProfileIfNeeded();
    if UI.selectedSubProfile and BF_UI_SubProfileExists(UI.selectedProfile, UI.selectedSubProfile) then return UI.selectedSubProfile; end
    local names = BF_UI_GetSubProfileNames(UI.selectedProfile);
    UI.selectedSubProfile = names[1];
    return UI.selectedSubProfile;
end

function BF_UI_SelectFirstCopySubProfileIfNeeded()
    BF_UI_SelectFirstProfileIfNeeded();
    if not UI.subCopyProfile or not BF_UI_ProfileExists(UI.subCopyProfile) then UI.subCopyProfile = UI.selectedProfile; end
    if UI.subCopySubProfile and BF_UI_SubProfileExists(UI.subCopyProfile, UI.subCopySubProfile) then return UI.subCopySubProfile; end
    local names = BF_UI_GetSubProfileNames(UI.subCopyProfile);
    UI.subCopySubProfile = names[1];
    return UI.subCopySubProfile;
end

function BF_UI_GetSubProfileCopyModes()
    return {"Full copy", "Layout/settings only", "Button contents only", "Keybinds only", "Visibility only"};
end

function BF_UI_SelectSubProfileCopyModeIfNeeded()
    local modes = BF_UI_GetSubProfileCopyModes();
    local selected = UI.subCopyMode or "Full copy";
    for i = 1, #modes do if modes[i] == selected then UI.subCopyMode = selected; return selected; end end
    UI.subCopyMode = modes[1];
    return UI.subCopyMode;
end

function BF_UI_GetActiveSubProfile()
    BF_UI_EnsureGlobals();
    local active = ButtonForgeGlobalSettings.ActiveSubProfileByChar and ButtonForgeGlobalSettings.ActiveSubProfileByChar[BF_UI_CharKey()];
    if type(active) ~= "table" then return nil; end
    if BF_UI_ProfileExists(active.ParentProfile) and BF_UI_SubProfileExists(active.ParentProfile, active.SubProfile) then return active; end
    return nil;
end

local function BF_UI_GetProfileBarNames(profileName)
    BF_UI_EnsureGlobals();
    if Util and Util.GetProfileBarNames then
        return Util.GetProfileBarNames(profileName);
    end
    local names = {};
    local key = BF_UI_Key(profileName);
    local profile = key and ButtonForgeGlobalProfiles[key];
    local bars = profile and profile.Bars;
    if type(bars) ~= "table" then return names; end
    for i = 1, #bars do
        local save = bars[i];
        table.insert(names, (save and save["Label"] and save["Label"] ~= "") and save["Label"] or ("#"..tostring(i)));
    end
    return names;
end

local function BF_UI_SelectTransferDefaults()
    BF_UI_SelectFirstProfileIfNeeded();
    if not UI.transferProfile or not BF_UI_ProfileExists(UI.transferProfile) then
        UI.transferProfile = UI.selectedProfile;
    end
    local names = BF_UI_GetProfileBarNames(UI.transferProfile);
    local found = false;
    for i = 1, #names do if names[i] == UI.transferProfileBar then found = true; break; end end
    if not found then UI.transferProfileBar = names[1]; end
    if not UI.transferCurrentBar or not BF_UI_FindBar(UI.transferCurrentBar) then
        UI.transferCurrentBar = UI.selectedBar;
    end
    UI.transferMode = UI.transferMode or "Full bar";
end

local function BF_UI_SetActiveProfile(name)
    BF_UI_EnsureGlobals();
    local key = BF_UI_Key(name);
    if key and ButtonForgeGlobalProfiles[key] then
        local display = ButtonForgeGlobalProfiles[key].Name or name;
        ButtonForgeGlobalSettings.ActiveProfileByChar[BF_UI_CharKey()] = display;
        if ButtonForgeGlobalSettings.ActiveSubProfileByChar then ButtonForgeGlobalSettings.ActiveSubProfileByChar[BF_UI_CharKey()] = nil; end
        UI.selectedProfile = display;
        UI.selectedSubProfile = nil;
        return display;
    end
    return nil;
end

local function BF_UI_GetActiveProfile()
    BF_UI_EnsureGlobals();
    local name = ButtonForgeGlobalSettings.ActiveProfileByChar[BF_UI_CharKey()];
    if name and BF_UI_ProfileExists(name) then return BF_UI_GetProfileDisplayName(name); end
    return nil;
end

BF_UI_SelectFirstProfileIfNeeded = function()
    if UI.selectedProfile and BF_UI_ProfileExists(UI.selectedProfile) then return; end
    local active = BF_UI_GetActiveProfile();
    if active then UI.selectedProfile = active; return; end
    local names = BF_UI_GetProfileNames();
    UI.selectedProfile = names[1];
end

local function BF_UI_GetStanceGroups()
    local seen = {};
    local groups = {};
    if Util and Util.ActiveBars then
        for i = 1, #(Util.ActiveBars) do
            local save = Util.ActiveBars[i].BarSave;
            local group = save and save["StanceGroup"];
            if group and group ~= "" and not seen[group] then
                seen[group] = true;
                table.insert(groups, group);
            end
        end
    end
    table.sort(groups, function(a, b) return string.lower(tostring(a)) < string.lower(tostring(b)); end);
    return groups;
end

local function BF_UI_GetStancePages(group)
    local pages = {};
    local records = {};
    if group and Util and Util.ActiveBars then
        for i = 1, #(Util.ActiveBars) do
            local bar = Util.ActiveBars[i];
            local save = bar and bar.BarSave;
            if save and save["StanceGroup"] == group then
                table.insert(records, {
                    name = save["StancePage"] or BF_UI_BarLabel(bar, i),
                    index = tonumber(save["StancePageIndex"] or 9999) or 9999,
                    label = BF_UI_BarLabel(bar, i),
                });
            end
        end
    end
    table.sort(records, function(a, b)
        if a.index == b.index then return string.lower(tostring(a.name)) < string.lower(tostring(b.name)); end
        return a.index < b.index;
    end);
    for i = 1, #records do table.insert(pages, records[i].name); end
    return pages;
end

local function BF_UI_SelectFirstStanceIfNeeded()
    if UI.selectedStanceGroup then
        local pages = BF_UI_GetStancePages(UI.selectedStanceGroup);
        if #pages > 0 then
            if not UI.selectedStancePage then UI.selectedStancePage = pages[1]; end
            return;
        end
    end
    local groups = BF_UI_GetStanceGroups();
    UI.selectedStanceGroup = groups[1];
    local pages = BF_UI_GetStancePages(UI.selectedStanceGroup);
    UI.selectedStancePage = pages[1];
end

local function BF_UI_GetKeybindProfileNames()
    if Util and Util.GetKeybindProfileNames then return Util.GetKeybindProfileNames(); end
    local settings = ButtonForgeGlobalSettings or {};
    local profiles = settings.KeybindProfiles or {};
    local names = {};
    for _, profile in pairs(profiles) do if profile and profile.Name then table.insert(names, profile.Name); end end
    table.sort(names, function(a, b) return string.lower(tostring(a)) < string.lower(tostring(b)); end);
    return names;
end

local function BF_UI_SelectFirstKeybindProfileIfNeeded()
    local names = BF_UI_GetKeybindProfileNames();
    if UI.keybindProfile then
        for i = 1, #names do if names[i] == UI.keybindProfile then return; end end
    end
    UI.keybindProfile = names[1];
end

local function BF_UI_GetKeybindProfileNamesWithNone()
    local names = BF_UI_GetKeybindProfileNames();
    table.insert(names, 1, "<none>");
    return names;
end

local function BF_UI_GetDualSpecKeybindProfile(spec)
    if Util and Util.GetDualSpecKeybindProfile then return Util.GetDualSpecKeybindProfile(spec) or "<none>"; end
    local settings = (ButtonForgeGlobalSettings and ButtonForgeGlobalSettings.DualSpecKeybindProfiles) or {};
    local name = settings["Spec"..tostring(spec)];
    if not name or name == "" then return "<none>"; end
    return name;
end

local function BF_UI_DualSpecKeybindsEnabled()
    if Util and Util.GetDualSpecKeybindSettings then
        local cfg = Util.GetDualSpecKeybindSettings();
        return cfg and cfg.Enabled and true or false;
    end
    local settings = (ButtonForgeGlobalSettings and ButtonForgeGlobalSettings.DualSpecKeybindProfiles) or {};
    return settings.Enabled and true or false;
end

local function BF_UI_SetDualSpecKeybindProfile(spec, item)
    item = BF_UI_Trim(item or "");
    if item == "<none>" then item = ""; end
    if Util and Util.SetDualSpecKeybindProfile then Util.SetDualSpecKeybindProfile(spec, item); end
    ButtonForge_FullUI_Refresh();
end

local function BF_UI_GetCurrentSpec()
    local spec = nil;
    if GetActiveTalentGroup then spec = tonumber(GetActiveTalentGroup()); end
    if spec ~= 1 and spec ~= 2 then return nil; end
    return spec;
end
local function BF_UI_GetCurrentSpecText()
    local spec = BF_UI_GetCurrentSpec();
    if spec == 1 then return "Spec 1"; end
    if spec == 2 then return "Spec 2"; end
    return "unknown";
end
local function BF_UI_GetDualSpecBar()
    if UI.dualSpecBar and BF_UI_FindBar(UI.dualSpecBar) then return BF_UI_FindBar(UI.dualSpecBar); end
    BF_UI_SelectFirstBarIfNeeded();
    UI.dualSpecBar = UI.selectedBar;
    return BF_UI_FindBar(UI.dualSpecBar);
end
local function BF_UI_GetSpecBehaviorFromSave(save)
    if not save then return "Shared between specs"; end
    local h1 = save["HSpec1"] and true or false;
    local h2 = save["HSpec2"] and true or false;
    if h1 and h2 then return "Hidden in both specs"; end
    if h1 then return "Show only in Spec 2"; end
    if h2 then return "Show only in Spec 1"; end
    return "Shared between specs";
end
local function BF_UI_GetSelectedSpecBehavior()
    local bar = BF_UI_GetDualSpecBar(); return BF_UI_GetSpecBehaviorFromSave(bar and bar.BarSave);
end
local function BF_UI_SetSpecBehaviorOnBar(bar, behavior)
    if not bar or not bar.BarSave then return false; end
    local hide1, hide2 = false, false;
    if behavior == "Show only in Spec 1" then hide2 = true;
    elseif behavior == "Show only in Spec 2" then hide1 = true;
    elseif behavior == "Hidden in both specs" then hide1, hide2 = true, true; end
    if bar.SetHSpec1 and bar.SetHSpec2 then bar:SetHSpec1(hide1); bar:SetHSpec2(hide2); else bar.BarSave.HSpec1=hide1; bar.BarSave.HSpec2=hide2; end
    return true;
end
local function BF_UI_SetSelectedSpecBehavior(behavior)
    local bar = BF_UI_GetDualSpecBar(); if not bar then BF_UI_Print("Select a bar first.",1,0.2,0.2); return; end
    if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot change dual-spec bar visibility during combat.",1,0.2,0.2); return; end
    UI.selectedBar = BF_UI_BarLabel(bar); UI.dualSpecBar = UI.selectedBar; UI.dualSpecBehavior = behavior;
    BF_UI_SetSpecBehaviorOnBar(bar, behavior); ButtonForge_FullUI_Refresh();
end
local function BF_UI_GetButtonContentBehaviorFromSave(save)
    if save and save.DualSpecButtonMode == "buttons" then return "Different buttons per spec"; end
    return "Shared buttons";
end
local function BF_UI_GetSelectedButtonContentBehavior()
    local bar = BF_UI_GetDualSpecBar(); return BF_UI_GetButtonContentBehaviorFromSave(bar and bar.BarSave);
end
local function BF_UI_SetSelectedButtonContentBehavior(behavior)
    local bar = BF_UI_GetDualSpecBar(); if not bar then return; end
    UI.selectedBar = BF_UI_BarLabel(bar); UI.dualSpecBar = UI.selectedBar;
    if BFUtil and BFUtil.SetDualSpecButtonMode then BFUtil.SetDualSpecButtonMode(bar, behavior == "Different buttons per spec" and "buttons" or "shared"); end
    ButtonForge_FullUI_Refresh();
end
local function BF_UI_CopyCurrentButtonsToSpec(spec) local bar=BF_UI_GetDualSpecBar(); if bar and BFUtil and BFUtil.CopyCurrentButtonsToDualSpec then BFUtil.CopyCurrentButtonsToDualSpec(bar, spec); ButtonForge_FullUI_Refresh(); end end
local function BF_UI_CopySpecButtons(fromSpec,toSpec) local bar=BF_UI_GetDualSpecBar(); if bar and BFUtil and BFUtil.CopyDualSpecButtons then BFUtil.CopyDualSpecButtons(bar, fromSpec, toSpec); ButtonForge_FullUI_Refresh(); end end
local function BF_UI_ResetSelectedSpecButtonsNow() local bar=BF_UI_GetDualSpecBar(); if bar and BFUtil and BFUtil.ResetDualSpecButtons then BFUtil.ResetDualSpecButtons(bar); ButtonForge_FullUI_Refresh(); end end
local function BF_UI_ResetSelectedSpecButtons() local bar=BF_UI_GetDualSpecBar(); if not bar then BF_UI_Print("Select a bar first.",1,0.2,0.2); return; end; StaticPopup_Show("BUTTONFORGE_DUALSPEC_RESET_BUTTONS"); end
local function BF_UI_GetLayoutBehaviorFromSave(save)
    if save and save.DualSpecLayoutMode == "layout" then return "Different layout per spec"; end
    return "Shared layout";
end

local function BF_UI_DualSpecYesNo(value)
    return value and "yes" or "no";
end

local function BF_UI_DualSpecButtonSlots(save, spec)
    local store = type(save) == "table" and type(save.DualSpecButtons) == "table" and save.DualSpecButtons or nil;
    local snap = store and store[spec];
    return type(snap) == "table" and #snap or 0;
end

local function BF_UI_DualSpecLayoutStored(save, spec)
    local store = type(save) == "table" and type(save.DualSpecLayouts) == "table" and save.DualSpecLayouts or nil;
    return type(store and store[spec]) == "table";
end

local function BF_UI_DualSpecCombinedMode(save)
    local buttons = save and save.DualSpecButtonMode == "buttons";
    local layout = save and save.DualSpecLayoutMode == "layout";
    if buttons and layout then return "Different buttons + layout"; end
    if buttons then return "Different buttons only"; end
    if layout then return "Different layout only"; end
    return "Fully shared";
end

local function BF_UI_DualSpecSelectedSummary(save)
    if not save then return "No bar selected."; end
    local name = tostring(save["Label"] or "<unnamed>");
    return "Selected: |cffffffff"..name.."|r   Combined: |cffffffff"..BF_UI_DualSpecCombinedMode(save).."|r   Visibility: |cffffffff"..BF_UI_GetSpecBehaviorFromSave(save).."|r";
end

local function BF_UI_DualSpecSelectedDetailSummary(save)
    if not save then return ""; end
    return "Buttons: |cffffffff"..BF_UI_GetButtonContentBehaviorFromSave(save).."|r   Layout: |cffffffff"..BF_UI_GetLayoutBehaviorFromSave(save).."|r   S1 buttons: |cffffffff"..tostring(BF_UI_DualSpecButtonSlots(save, 1)).."|r   S2 buttons: |cffffffff"..tostring(BF_UI_DualSpecButtonSlots(save, 2)).."|r   S1 layout: |cffffffff"..BF_UI_DualSpecYesNo(BF_UI_DualSpecLayoutStored(save, 1)).."|r   S2 layout: |cffffffff"..BF_UI_DualSpecYesNo(BF_UI_DualSpecLayoutStored(save, 2)).."|r";
end

local function BF_UI_DualSpecSelectedLastSummary(save)
    if not save then return ""; end
    local lastButtons = save.DualSpecLastAppliedSpec and ("Spec "..tostring(save.DualSpecLastAppliedSpec)) or "none";
    local lastLayout = save.DualSpecLastAppliedLayoutSpec and ("Spec "..tostring(save.DualSpecLastAppliedLayoutSpec)) or "none";
    return "Last buttons/layout applied or captured: |cffffffff"..lastButtons.." / "..lastLayout.."|r";
end
local function BF_UI_GetSelectedLayoutBehavior() local bar=BF_UI_GetDualSpecBar(); return BF_UI_GetLayoutBehaviorFromSave(bar and bar.BarSave); end
local function BF_UI_SetSelectedLayoutBehavior(behavior)
    local bar = BF_UI_GetDualSpecBar(); if not bar then return; end
    UI.selectedBar = BF_UI_BarLabel(bar); UI.dualSpecBar = UI.selectedBar;
    if BFUtil and BFUtil.SetDualSpecLayoutMode then BFUtil.SetDualSpecLayoutMode(bar, behavior == "Different layout per spec" and "layout" or "shared"); end
    ButtonForge_FullUI_Refresh();
end
local function BF_UI_CopyCurrentLayoutToSpec(spec) local bar=BF_UI_GetDualSpecBar(); if bar and BFUtil and BFUtil.CopyCurrentLayoutToDualSpec then BFUtil.CopyCurrentLayoutToDualSpec(bar, spec); ButtonForge_FullUI_Refresh(); end end
local function BF_UI_CopySpecLayout(fromSpec,toSpec) local bar=BF_UI_GetDualSpecBar(); if bar and BFUtil and BFUtil.CopyDualSpecLayout then BFUtil.CopyDualSpecLayout(bar, fromSpec, toSpec); ButtonForge_FullUI_Refresh(); end end
local function BF_UI_ResetSelectedSpecLayoutNow() local bar=BF_UI_GetDualSpecBar(); if bar and BFUtil and BFUtil.ResetDualSpecLayout then BFUtil.ResetDualSpecLayout(bar); ButtonForge_FullUI_Refresh(); end end
local function BF_UI_ResetSelectedSpecLayout() local bar=BF_UI_GetDualSpecBar(); if not bar then BF_UI_Print("Select a bar first.",1,0.2,0.2); return; end; StaticPopup_Show("BUTTONFORGE_DUALSPEC_RESET_LAYOUT"); end
local function BF_UI_DualSpecStatusText()
    local enabled = BF_UI_DualSpecKeybindsEnabled();
    local spec1 = BF_UI_GetDualSpecKeybindProfile(1) or "<none>";
    local spec2 = BF_UI_GetDualSpecKeybindProfile(2) or "<none>";
    local diffButtons, diffLayouts = 0, 0;
    if Util and Util.ActiveBars then for i=1,#(Util.ActiveBars) do local save=Util.ActiveBars[i] and Util.ActiveBars[i].BarSave; if save and save.DualSpecButtonMode=="buttons" then diffButtons=diffButtons+1; end; if save and save.DualSpecLayoutMode=="layout" then diffLayouts=diffLayouts+1; end end end
    return "Current spec: |cffffffff"..BF_UI_GetCurrentSpecText().."|r   Keybind auto-load: "..(enabled and "|cff66ff66ON|r" or "|cffff6666OFF|r").."   Spec 1 keys: |cffffffff"..tostring(spec1).."|r   Spec 2 keys: |cffffffff"..tostring(spec2).."|r   Button bars: |cffffffff"..tostring(diffButtons).."|r   Layout bars: |cffffffff"..tostring(diffLayouts).."|r";
end
local function BF_UI_PrintSelectedDualSpecReport()
    local bar = BF_UI_GetDualSpecBar();
    local save = bar and bar.BarSave;
    if not save then BF_UI_Print("Select a bar first.",1,0.2,0.2); return; end
    BF_UI_Print("Dual Spec selected bar: "..tostring(save["Label"] or "<unnamed>"),0.7,1,0.2);
    BF_UI_Print("  Combined: "..BF_UI_DualSpecCombinedMode(save),0.85,0.85,0.85);
    BF_UI_Print("  Visibility: "..BF_UI_GetSpecBehaviorFromSave(save),0.85,0.85,0.85);
    BF_UI_Print("  Buttons: "..BF_UI_GetButtonContentBehaviorFromSave(save).." | Spec1 slots="..tostring(BF_UI_DualSpecButtonSlots(save,1)).." | Spec2 slots="..tostring(BF_UI_DualSpecButtonSlots(save,2)),0.85,0.85,0.85);
    BF_UI_Print("  Layout: "..BF_UI_GetLayoutBehaviorFromSave(save).." | Spec1="..BF_UI_DualSpecYesNo(BF_UI_DualSpecLayoutStored(save,1)).." | Spec2="..BF_UI_DualSpecYesNo(BF_UI_DualSpecLayoutStored(save,2)),0.85,0.85,0.85);
end

local function BF_UI_PrintDualSpecBarReport()
    local shared, spec1, spec2, hidden, db, dl = 0,0,0,0,0,0;
    local lines = {};
    if Util and Util.ActiveBars then
        for i=1,#(Util.ActiveBars) do
            local bar = Util.ActiveBars[i];
            local save = bar and bar.BarSave;
            if save then
                local b = BF_UI_GetSpecBehaviorFromSave(save);
                if b=="Show only in Spec 1" then spec1=spec1+1 elseif b=="Show only in Spec 2" then spec2=spec2+1 elseif b=="Hidden in both specs" then hidden=hidden+1 else shared=shared+1 end;
                if save.DualSpecButtonMode=="buttons" then db=db+1 end;
                if save.DualSpecLayoutMode=="layout" then dl=dl+1 end;
                if b ~= "Shared between specs" or save.DualSpecButtonMode == "buttons" or save.DualSpecLayoutMode == "layout" then
                    table.insert(lines, tostring(save["Label"] or ("#"..tostring(i))).." = "..BF_UI_DualSpecCombinedMode(save).." | "..b.." | buttons "..BF_UI_GetButtonContentBehaviorFromSave(save).." | layout "..BF_UI_GetLayoutBehaviorFromSave(save));
                end
            end
        end
    end
    BF_UI_Print("Dual Spec bars: shared "..shared..", spec1-only "..spec1..", spec2-only "..spec2..", hidden-both "..hidden..", different-buttons "..db..", different-layouts "..dl..".",0.7,1,0.2);
    if #lines == 0 then BF_UI_Print("No bars are using spec-specific visibility/buttons/layout right now.",0.85,0.85,0.85); return; end
    local maxLines = math.min(#lines, 12);
    for i=1,maxLines do BF_UI_Print(lines[i],0.85,0.85,0.85); end
    if #lines > maxLines then BF_UI_Print("...and "..tostring(#lines - maxLines).." more.",0.85,0.85,0.85); end
end

local function BF_UI_ClearAllSpecVisibilityNow()
    if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot change dual-spec visibility during combat.",1,0.2,0.2); return; end
    local changed = 0;
    if Util and Util.ActiveBars then
        for i=1,#(Util.ActiveBars) do
            local bar = Util.ActiveBars[i];
            if bar and bar.BarSave then
                if bar.BarSave.HSpec1 or bar.BarSave.HSpec2 then changed = changed + 1; end
                BF_UI_SetSpecBehaviorOnBar(bar, "Shared between specs");
            end
        end
    end
    BF_UI_Print("Dual Spec: made "..tostring(changed).." bar(s) visible in both specs. Button/layout snapshots were not deleted.",0.7,1,0.2);
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end

local function BF_UI_CreateLabel(parent, text, x, y, template, width)
    local f = parent:CreateFontString(nil, "OVERLAY", template or "GameFontNormal");
    f:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0);
    if width then f:SetWidth(width); f:SetJustifyH("LEFT"); end
    f:SetText(text or "");
    return f;
end

local function BF_UI_CreatePanel(parent, title, x, y, w, h)
    local panel = CreateFrame("Frame", nil, parent);
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0);
    panel:SetWidth(w or 300);
    panel:SetHeight(h or 120);
    panel:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 }
    });
    panel:SetBackdropColor(0.02, 0.02, 0.02, 0.42);
    panel:SetBackdropBorderColor(0.45, 0.45, 0.45, 0.85);
    if title and title ~= "" then
        local label = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal");
        label:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -8);
        label:SetText(title);
        panel.title = label;
    end
    return panel;
end

local function BF_UI_CreateButton(parent, text, width, x, y, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate");
    b:SetWidth(width or 100);
    b:SetHeight(22);
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0);
    b:SetText(text);
    b:SetScript("OnClick", onClick);
    return b;
end

local function BF_UI_ClampNumber(value, minValue, maxValue, defaultValue, integer)
    local n = tonumber(value);
    if not n then n = defaultValue; end
    if not n then return nil; end
    if n < minValue then n = minValue; end
    if n > maxValue then n = maxValue; end
    if integer then n = math.floor(n + 0.5); end
    return n;
end

local function BF_UI_FormatNumber(n)
    n = tonumber(n);
    if not n then return ""; end
    if math.floor(n) == n then return tostring(n); end
    return string.format("%.2f", n);
end

local function BF_UI_SetEditText(box, text, r, g, b)
    if not box then return; end
    -- Do not fight the user while they are typing. Refreshes can happen after
    -- dropdowns/buttons; focused edit boxes should keep their current input.
    if box:HasFocus() then return; end
    box:SetText(tostring(text or ""));
    box:SetTextColor(r or 1, g or 1, b or 1);
end

local function BF_UI_CreateEditBox(parent, width, x, y, numeric)
    editCounter = editCounter + 1;
    -- Do not use InputBoxTemplate here. Its left/middle/right textures render
    -- badly on our translucent standalone frame in WotLK and can cover only
    -- part of the field, making the boxes look half-painted/half-hidden.
    -- A plain EditBox with an explicit backdrop is much cleaner.
    local e = CreateFrame("EditBox", "ButtonForgeFullUIEditBox"..tostring(editCounter), parent);
    e:SetWidth(width or 80);
    e:SetHeight(22);
    e:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0);
    e:SetAutoFocus(false);
    e:SetFontObject(GameFontHighlightSmall);
    e:SetTextColor(1, 1, 1);
    e:SetTextInsets(7, 7, 2, 0);
    e:SetMultiLine(false);
    e.ButtonForgeNumeric = numeric and true or false;
    e:EnableMouse(true);
    e:SetFrameLevel((parent:GetFrameLevel() or 1) + 5);
    e:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    });
    e:SetBackdropColor(0, 0, 0, 0.92);
    e:SetBackdropBorderColor(0.45, 0.45, 0.45, 1);
    e:SetScript("OnEditFocusGained", function(self)
        self:SetBackdropBorderColor(1, 0.82, 0, 1);
        if self.ButtonForgeNumeric then self:HighlightText(0, 0);self:SetCursorPosition(0);else self:HighlightText();end
    end);
    e:SetScript("OnEditFocusLost", function(self)
        self:SetBackdropBorderColor(0.45, 0.45, 0.45, 1);
        self:HighlightText(0, 0);
    end);
    -- Do not SetNumeric(true): scale/alpha need decimals, and WotLK numeric boxes
    -- make some copy/paste/editing flows awkward. Values are clamped on Apply.
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus(); end);
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus(); end);
    return e;
end


local function BF_UI_CreateLargeEditBox(parent, name, width, height, x, y)
    local frame = CreateFrame("Frame", nil, parent);
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0);
    frame:SetWidth(width or 680);
    frame:SetHeight(height or 160);
    frame:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    });
    frame:SetBackdropColor(0, 0, 0, 0.92);
    frame:SetBackdropBorderColor(0.45, 0.45, 0.45, 1);

    local scroll = CreateFrame("ScrollFrame", name.."ScrollFrame", frame);
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -6);
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -6, 6);
    scroll:EnableMouseWheel(true);
    local edit = CreateFrame("EditBox", name, scroll);
    edit:SetMultiLine(true);
    edit:SetAutoFocus(false);
    edit:SetMaxLetters(0);
    edit:SetFontObject(ChatFontNormal);
    edit:SetTextColor(1, 1, 1);
    edit:SetWidth((width or 680) - 20);
    edit:SetHeight(1800);
    edit:SetTextInsets(2, 2, 2, 2);
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus(); end);
    edit:SetScript("OnEditFocusGained", function() frame:SetBackdropBorderColor(1, 0.82, 0, 1); end);
    edit:SetScript("OnEditFocusLost", function() frame:SetBackdropBorderColor(0.45, 0.45, 0.45, 1); end);
    scroll:SetScrollChild(edit);
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll() or 0;
        local maxScroll = self:GetVerticalScrollRange() or 0;
        local step = 48;
        if delta and delta < 0 then self:SetVerticalScroll(math.min(maxScroll, current + step)); else self:SetVerticalScroll(math.max(0, current - step)); end
    end);
    edit.Container = frame;
    edit.ScrollFrame = scroll;
    return edit;
end

local function BF_UI_CreateCheck(parent, text, x, y, onClick)
    cbCounter = cbCounter + 1;
    local cb = CreateFrame("CheckButton", "ButtonForgeFullUICheck"..cbCounter, parent, "UICheckButtonTemplate");
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0);
    local label = _G[cb:GetName().."Text"];
    if label then label:SetText(text or ""); label:SetTextColor(1, 0.82, 0); end
    cb:SetScript("OnClick", onClick);
    return cb;
end

local function BF_UI_CreateDropDown(parent, name, width, x, y, getItems, getSelected, setSelected)
    local drop = CreateFrame("Frame", name, parent, "UIDropDownMenuTemplate");
    drop.ButtonForgeDropDown = true;
    drop:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0);
    UIDropDownMenu_SetWidth(drop, width or 160);
    UIDropDownMenu_Initialize(drop, function(self, level)
        if not level then return; end
        local items = getItems and getItems() or {};
        if #items == 0 then
            local info = UIDropDownMenu_CreateInfo();
            info.text = "None";
            info.disabled = true;
            UIDropDownMenu_AddButton(info, level);
            return;
        end
        local selected = getSelected and getSelected() or nil;
        for i = 1, #items do
            local item = items[i];
            local info = UIDropDownMenu_CreateInfo();
            info.text = item;
            info.checked = (item == selected);
            info.func = function()
                local refreshAfterSelect = true;
                if setSelected then
                    local result = setSelected(item);
                    if result == false then refreshAfterSelect = false; end
                end
                UIDropDownMenu_SetText(drop, item);
                if refreshAfterSelect and ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
            end;
            UIDropDownMenu_AddButton(info, level);
        end
    end);
    local btn = _G and _G[name.."Button"];
    if btn and btn.HookScript then
        btn:HookScript("OnClick", function()
            -- The native click handler has finished populating/showing the
            -- list. Layer just this open menu once, without a timer.
            if ButtonForge_PolishDropDownLists then
                ButtonForge_PolishDropDownLists(nil, drop);
            end
        end);
    end
    return drop;
end

local BF_UI_OPTION_SCOPE_ROWS = {
    { Name = "Blizzard frame visibility", Category = "Blizzard Frames", Scope = "Global/account-wide", Detail = "Hide selected native bars/elements independently. Restore default visibility clears BF's hide selections. BF replacements have separate enable controls." },
    { Name = "BF Stance Bar", Category = "Blizzard Frames", Scope = "Global/account-wide", Detail = "BF-managed native stance/form controls, position, layout, tooltips and key labels. Separate from profile stance pages; existing game stance bindings remain intact." },
    { Name = "BF Micro Menu", Category = "Blizzard Frames", Scope = "Global/account-wide", Detail = "BF layout of native menu buttons. Keeps native actions, tooltips and availability; no Bartender dependency." },
    { Name = "BF XP Bar", Category = "Blizzard Frames", Scope = "Global/account-wide", Detail = "Move and scale the native XP bar and rested-XP tick without replacing their data, native text or tooltips." },
    { Name = "BF Reputation Bar", Category = "Blizzard Frames", Scope = "Global/account-wide", Detail = "Move and scale the native watched-faction bar, retaining its updates and availability." },
    { Name = "Option scope tooltip tags", Category = "General", Scope = "Global/account-wide", Detail = "Disabled by default. When enabled, existing option tooltips append a small scope line that says whether the option is global or saved with profiles/subprofiles." },
    { Name = "Option Scope Map navigator", Category = "General", Scope = "Global/account-wide", Detail = "A searchable helper window only. It does not change profiles, bars, or gameplay settings." },

    { Name = "ButtonForge Macro Library", Category = "Macros", Scope = "Global/account-wide", Detail = "Global BF macros are stored in ButtonForgeGlobalSettings and do not use Blizzard /macro slots." },
    { Name = "BF macro body", Category = "Macros", Scope = "Global/account-wide", Detail = "Stored in the ButtonForge macro library. Initial v1.70.001 limit is 1024 characters per BF macro body." },
    { Name = "BF macro assignment", Category = "Macros", Scope = "Per-bar profile data", Detail = "Assigning a BF macro to a ButtonForge button stores the button assignment in the bar/profile while the library entry remains global." },
    { Name = "Import Blizzard Macro", Category = "Macros", Scope = "Import-time option", Detail = "Copies a Blizzard /macro entry into the global ButtonForge macro library without consuming another Blizzard macro slot." },
    { Name = "Export BF macros", Category = "Macros", Scope = "Import/Export package", Detail = "Generates ButtonForge macro-library strings for one selected BF macro or all BF macros." },
    { Name = "BF macro folders", Category = "Macros", Scope = "Global/account-wide", Detail = "Folders organize the global ButtonForge macro library. They do not create Blizzard macro folders." },
    { Name = "BF macro icon picker", Category = "Macros", Scope = "Global/account-wide", Detail = "Selects a texture for the ButtonForge macro-library entry. The raw icon path is kept as a direct texture path option." },
    { Name = "Drag BF macro icon", Category = "Macros", Scope = "Per-bar profile data", Detail = "Dragging a BF macro icon onto a ButtonForge button assigns that global library macro to that saved bar button." },
    { Name = "Import SuperDuperMacro", Category = "Macros", Scope = "Import-time option", Detail = "Best-effort import from loaded SuperDuperMacro saved variables into ButtonForge's own macro library. External addon code is not reused." },
    { Name = "Import MacroBank", Category = "Macros", Scope = "Import-time option", Detail = "Best-effort import from loaded MacroBank saved variables into ButtonForge's own macro library. External addon code is not reused." },
    { Name = "Show Toolbar / Hide Toolbar", Category = "General", Scope = "Session/helper", Detail = "Shows or hides the original ButtonForge toolbar in the current UI session. Bar data is not changed." },
    { Name = "Lock / Unlock Buttons for all bars", Category = "General", Scope = "Per-bar profile data", Detail = "Applies the button-lock state to each existing bar. Saved in bar data and included in profiles/subprofiles." },
    { Name = "Show / Hide Empty for all bars", Category = "General", Scope = "Per-bar profile data", Detail = "Applies empty-button visibility to each existing bar. Saved in bar data and included in profiles/subprofiles." },
    { Name = "Macro Text On / Off for all bars", Category = "General", Scope = "Per-bar profile data", Detail = "Applies macro-name text visibility to each existing bar. Saved in bar data and included in profiles/subprofiles." },
    { Name = "Key Text On / Off for all bars", Category = "General", Scope = "Per-bar profile data", Detail = "Applies keybind-label visibility to each existing bar. Saved in bar data and included in profiles/subprofiles." },
    { Name = "Cast ButtonForge keybinds on key down", Category = "General", Scope = "Per-character ButtonForge save", Detail = "Stored in the live character ButtonForge saved data, not in the account-wide global settings table." },
    { Name = "CTRL+SHIFT drag edits locked buttons", Category = "General", Scope = "Per-character ButtonForge save", Detail = "Stored in the live character ButtonForge saved data. Profiles may preserve it only when the existing profile snapshot path includes that character save field." },
    { Name = "ESC closes ButtonForge GUI", Category = "General", Scope = "Global/account-wide", Detail = "Stored in ButtonForgeGlobalSettings. It is not a bar layout setting." },
    { Name = "Minimap button visibility", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Controls the account-wide ButtonForge minimap launcher state. It is not saved per profile/subprofile." },
    { Name = "Minimap button lock position", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Controls account-wide minimap drag locking. It is not saved per profile/subprofile." },
    { Name = "Minimap drag combo", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Controls which modifier/mouse combo drags the minimap icon. It is not saved per profile/subprofile." },
    { Name = "Minimap click assignments", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Controls account-wide click actions for the minimap icon. It is not saved per profile/subprofile." },
    { Name = "Minimap reset position/defaults", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Changes account-wide minimap settings only." },

    { Name = "Create from Current profile", Category = "Profiles", Scope = "Global profile storage", Detail = "Creates a full profile snapshot in ButtonForgeGlobalProfiles." },
    { Name = "Save Current profile", Category = "Profiles", Scope = "Global profile storage", Detail = "Overwrites the selected main profile snapshot. Existing SubProfiles are preserved." },
    { Name = "Load Selected profile", Category = "Profiles", Scope = "Applies profile snapshot", Detail = "Loads a saved main profile into the live ButtonForge setup. Not a mirror or live link." },
    { Name = "Load Template profile", Category = "Profiles", Scope = "Applies template snapshot", Detail = "Uses the existing template-load path and should not import a whole subprofile collection." },
    { Name = "Rename / Delete profile", Category = "Profiles", Scope = "Global profile storage", Detail = "Renames or deletes entries in ButtonForgeGlobalProfiles. Delete does not apply to live bars until a profile is loaded/saved." },
    { Name = "Copy to New Profile", Category = "Profiles", Scope = "Global profile storage", Detail = "Copies a full profile snapshot into a new main profile." },
    { Name = "Subprofile name", Category = "Profiles > Subprofiles", Scope = "Global profile storage", Detail = "Names an independent subprofile snapshot under the selected parent profile." },
    { Name = "Save as Subprofile", Category = "Profiles > Subprofiles", Scope = "Global profile storage", Detail = "Saves the current live setup as a full independent snapshot under the selected parent profile." },
    { Name = "Load Subprofile", Category = "Profiles > Subprofiles", Scope = "Applies subprofile snapshot", Detail = "Loads one saved subprofile into the live setup. It does not bind the parent and subprofile together." },
    { Name = "Load Subprofile as Template", Category = "Profiles > Subprofiles", Scope = "Applies template snapshot", Detail = "Loads only that selected subprofile through the existing template behavior." },
    { Name = "Rename / Delete Subprofile", Category = "Profiles > Subprofiles", Scope = "Global profile storage", Detail = "Changes only the selected subprofile under its parent. It does not delete the parent profile." },
    { Name = "Copy from subprofile", Category = "Profiles > Copy from subprofile", Scope = "Global profile storage", Detail = "Full-copy one independent subprofile snapshot into another destination subprofile. This is not a sync mode." },

    { Name = "Bar rows / columns", Category = "Bars", Scope = "Per-bar profile data", Detail = "Saved in each bar and included in profiles/subprofiles." },
    { Name = "Bar scale", Category = "Bars", Scope = "Per-bar profile data", Detail = "Saved in each bar and included in profiles/subprofiles." },
    { Name = "Button gap", Category = "Bars", Scope = "Per-bar profile data", Detail = "Saved in each bar and included in profiles/subprofiles." },
    { Name = "Bar alpha", Category = "Bars", Scope = "Per-bar profile data", Detail = "Saved in each bar and included in profiles/subprofiles." },
    { Name = "Exact bar position X/Y", Category = "Bars", Scope = "Per-bar profile data", Detail = "Saved in each bar and included in profiles/subprofiles." },
    { Name = "Bar tooltips", Category = "Bars", Scope = "Per-bar profile data", Detail = "Saved in each bar and included in profiles/subprofiles." },
    { Name = "Hide empty buttons", Category = "Bars", Scope = "Per-bar profile data", Detail = "Saved in each bar and included in profiles/subprofiles." },
    { Name = "Macro text", Category = "Bars", Scope = "Per-bar profile data", Detail = "Saved in each bar and included in profiles/subprofiles." },
    { Name = "Keybind text", Category = "Bars", Scope = "Per-bar profile data", Detail = "Saved in each bar and included in profiles/subprofiles." },
    { Name = "Visibility macro/state driver", Category = "Bars", Scope = "Per-bar profile data", Detail = "Saved in each bar and included in profiles/subprofiles. Combat lockdown rules still apply." },
    { Name = "Advanced visibility presets", Category = "Bars", Scope = "Per-bar profile data", Detail = "These write visibility/state-driver text into the selected bar, so the result is saved with that bar." },

    { Name = "Button text sizes", Category = "Text Style", Scope = "Profile/Subprofile visual snapshot", Detail = "Stored in ButtonForgeGlobalSettings.TextStyle and captured/restored by full profiles/subprofiles since v1.69.013." },
    { Name = "Text font preset", Category = "Text Style", Scope = "Profile/Subprofile visual snapshot", Detail = "Stored in ButtonForgeGlobalSettings.TextStyle and captured/restored by full profiles/subprofiles since v1.69.013." },
    { Name = "Number font preset", Category = "Text Style", Scope = "Profile/Subprofile visual snapshot", Detail = "Stored in ButtonForgeGlobalSettings.TextStyle and captured/restored by full profiles/subprofiles since v1.69.013." },
    { Name = "Sharper/pixel-snapped text positioning", Category = "Text Style", Scope = "Profile/Subprofile visual snapshot", Detail = "Stored in ButtonForgeGlobalSettings.TextStyle and captured/restored by full profiles/subprofiles since v1.69.013." },
    { Name = "Button text colors", Category = "Text Style", Scope = "Profile/Subprofile visual snapshot", Detail = "Stored in ButtonForgeGlobalSettings.TextStyle and captured/restored by full profiles/subprofiles since v1.69.013." },
    { Name = "Use cooldown range colors", Category = "Text Style", Scope = "Profile/Subprofile visual snapshot", Detail = "Stored in ButtonForgeGlobalSettings.TextStyle at runtime, but captured/restored by full profiles/subprofiles since v1.69.013." },
    { Name = "ButtonForge native cooldown numbers", Category = "General / Text Style", Scope = "Profile/Subprofile visual snapshot", Detail = "Stored in ButtonForgeGlobalSettings.CooldownText and captured/restored by full profiles/subprofiles since v1.69.013." },
    { Name = "OmniCC cooldown numbers", Category = "Integrations", Scope = "Profile/Subprofile visual snapshot", Detail = "Stored in ButtonForgeGlobalSettings.CooldownText and captured/restored by full profiles/subprofiles since v1.69.013." },
    { Name = "Hide DrDamage during cooldown text", Category = "Integrations", Scope = "Profile/Subprofile visual snapshot", Detail = "Stored in ButtonForgeGlobalSettings.CooldownText and captured/restored by full profiles/subprofiles since v1.69.013." },
    { Name = "OmniCC-like fallback style", Category = "Integrations", Scope = "Profile/Subprofile visual snapshot", Detail = "Stored in ButtonForgeGlobalSettings.CooldownText and captured/restored by full profiles/subprofiles since v1.69.013." },
    { Name = "Show DrDamage text on ButtonForge spell buttons", Category = "Integrations", Scope = "Profile/Subprofile visual snapshot", Detail = "Stored in ButtonForgeGlobalSettings.DrDamageIntegration and captured/restored by full profiles/subprofiles since v1.69.013." },

    { Name = "Stance pages / stance groups", Category = "Stances", Scope = "Per-bar profile data + global helper state", Detail = "The bars/pages themselves are saved in profiles/subprofiles. Group mode/lock helper state is stored in ButtonForgeGlobalSettings." },
    { Name = "Stance group lock", Category = "Stances", Scope = "Global/account-wide helper state", Detail = "Stored in ButtonForgeGlobalSettings.StanceGroupModeLocks so the UI remembers group editing behavior." },
    { Name = "Dual Spec bar visibility", Category = "Dual Spec", Scope = "Per-bar profile data", Detail = "Spec hide/show flags are stored on each bar and included in profiles/subprofiles." },
    { Name = "Dual Spec different buttons", Category = "Dual Spec", Scope = "Per-bar profile data", Detail = "Spec-specific button snapshots are stored on the bar and included in profiles/subprofiles." },
    { Name = "Dual Spec different layout", Category = "Dual Spec", Scope = "Per-bar profile data", Detail = "Spec-specific layout snapshots are stored on the bar and included in profiles/subprofiles." },
    { Name = "Dual Spec keybind auto-load", Category = "Dual Spec", Scope = "Global/account-wide keybind helper", Detail = "Stored in ButtonForgeGlobalSettings.DualSpecKeybindProfiles and affects how keybind profiles are selected." },

    { Name = "Import Blizzard / Bartender action bar", Category = "Tools", Scope = "Applies to live bars", Detail = "Creates or changes ButtonForge bars from Blizzard/Bartender action data. Resulting bars are saved if you save a profile/subprofile." },
    { Name = "Copy source bar position/size", Category = "Tools", Scope = "Import-time option", Detail = "Used only during the import operation. The copied geometry becomes normal per-bar profile data afterward." },
    { Name = "Center new copy", Category = "Tools", Scope = "Import-time option", Detail = "Used only during the import operation. The centered position becomes normal per-bar profile data afterward." },
    { Name = "ActionBarSaver import", Category = "Integrations", Scope = "Applies to live bars", Detail = "Imports external ABS data into ButtonForge bars. Resulting bars are saved if you save a profile/subprofile." },
    { Name = "KeyBindingsProfiler import", Category = "Integrations", Scope = "Applies live keybinds", Detail = "Applies external KBP bindings to ButtonForge buttons. WotLK keybind storage is separate from normal bar layout data." },
    { Name = "Import/Export package options", Category = "Import/Export", Scope = "Package-dependent", Detail = "Full exports can include broad data. Template-style operations should avoid importing unrelated subprofile collections." },
    { Name = "Repair restore points", Category = "Repair", Scope = "Global/account-wide safety storage", Detail = "Stored in ButtonForgeGlobalSettings.RestorePoints for recovery, not as part of a normal profile." },
    { Name = "Auto-backup risky actions", Category = "Repair", Scope = "Global/account-wide", Detail = "Stored in ButtonForgeGlobalSettings and controls safety backup behavior." },

    -- v1.69.019: broader catalog coverage for searchable scope map and hover-help.
    { Name = "Create from Current", Category = "Profiles", Scope = "Global profile storage", Detail = "Saves the current live ButtonForge setup as a normal main profile." },
    { Name = "Load Selected", Category = "Profiles", Scope = "Applies profile snapshot", Detail = "Loads the selected main profile into the live setup and clears the active subprofile marker." },
    { Name = "Load Template", Category = "Profiles", Scope = "Applies template snapshot", Detail = "Loads the selected profile using template behavior. Button contents are preserved where possible." },
    { Name = "Copy to New Profile", Category = "Profiles", Scope = "Global profile storage", Detail = "Creates an independent copy of the selected source main profile." },
    { Name = "Subprofile copy mode", Category = "Profiles > Copy from subprofile", Scope = "Global profile storage", Detail = "Controls whether the copy operation is full, layout/settings only, button contents only, keybinds only, or visibility only." },
    { Name = "Full copy", Category = "Profiles > Copy from subprofile", Scope = "Global profile storage", Detail = "Overwrites the destination subprofile with a complete independent copy of the source subprofile." },
    { Name = "Layout/settings only", Category = "Profiles > Copy from subprofile", Scope = "Global profile storage", Detail = "Copies bar shape/position/visibility/settings and profile visual settings while preserving destination button contents where possible." },
    { Name = "Button contents only", Category = "Profiles > Copy from subprofile", Scope = "Global profile storage", Detail = "Copies spell/item/macro/mount/button actions into matching destination bars while preserving destination layout and keybinds where possible." },
    { Name = "Keybinds only", Category = "Profiles > Copy from subprofile", Scope = "Global profile storage", Detail = "Copies only ButtonForge button keybinds into matching destination bars/buttons." },
    { Name = "Visibility only", Category = "Profiles > Copy from subprofile", Scope = "Global profile storage", Detail = "Copies bar visibility driver and hide/show state fields into matching destination bars." },
    { Name = "Selected subprofile export", Category = "Import/Export > Export string", Scope = "Package-dependent", Detail = "Exports only the selected subprofile snapshot. Full mode keeps its data; Template only strips button contents and avoids sibling subprofiles." },
    { Name = "Import as Subprofile", Category = "Import/Export > Import string", Scope = "Global profile storage", Detail = "Imports the pasted package as an independent subprofile under the selected destination parent profile." },
    { Name = "Import destination parent", Category = "Import/Export > Import string", Scope = "Global profile storage", Detail = "Chooses which main profile receives the imported subprofile." },
    { Name = "Active setup status", Category = "Profiles", Scope = "Session/helper", Detail = "Shows which main profile or subprofile was last loaded/saved on this character. It is informational only." },
    { Name = "Full GUI tabs", Category = "Window", Scope = "Session/helper", Detail = "General, Profiles, Macros, Transfer, Blizzard Frames, Bars, Stance Pages, Dual Spec, Tools, Integrations, Repair, Import/Export, Help, and Commands are standalone GUI pages. The selected tab itself is not gameplay data." },
    { Name = "GUI close button", Category = "Window", Scope = "Session/helper", Detail = "Closes only the standalone ButtonForge GUI window. It does not change saved bars or profiles." },
    { Name = "Dropdown menu layering", Category = "Window", Scope = "Session/helper", Detail = "Dropdown lists are raised above ButtonForge panels so menus do not open behind the GUI." },
    { Name = "Scroll panels", Category = "Window", Scope = "Session/helper", Detail = "Large tabs use scroll frames so controls stay inside the ButtonForge panel instead of overflowing." },

    { Name = "Show Toolbar", Category = "General", Scope = "Session/helper", Detail = "Shows the original ButtonForge toolbar for quick access. It does not change saved bar contents." },
    { Name = "Hide Toolbar", Category = "General", Scope = "Session/helper", Detail = "Hides the original ButtonForge toolbar for the current UI session." },
    { Name = "List Bars", Category = "General", Scope = "Session/helper", Detail = "Prints current ButtonForge bar names/details to chat. It is informational only." },
    { Name = "Slash Help", Category = "General", Scope = "Session/helper", Detail = "Prints ButtonForge slash command help. It is informational only." },
    { Name = "Lock Buttons for all bars", Category = "General > Apply to all bars", Scope = "Per-bar profile data", Detail = "Turns button locking on for every current ButtonForge bar. The result is stored per bar." },
    { Name = "Unlock Buttons for all bars", Category = "General > Apply to all bars", Scope = "Per-bar profile data", Detail = "Turns button locking off for every current ButtonForge bar. The result is stored per bar." },
    { Name = "Show Empty for all bars", Category = "General > Apply to all bars", Scope = "Per-bar profile data", Detail = "Shows empty ButtonForge slots for every current bar. The result is stored per bar." },
    { Name = "Hide Empty for all bars", Category = "General > Apply to all bars", Scope = "Per-bar profile data", Detail = "Hides empty ButtonForge slots for every current bar. The result is stored per bar." },
    { Name = "Macro Text On for all bars", Category = "General > Apply to all bars", Scope = "Per-bar profile data", Detail = "Shows macro-name text on every current bar. The result is stored per bar." },
    { Name = "Macro Text Off for all bars", Category = "General > Apply to all bars", Scope = "Per-bar profile data", Detail = "Hides macro-name text on every current bar. The result is stored per bar." },
    { Name = "Key Text On for all bars", Category = "General > Apply to all bars", Scope = "Per-bar profile data", Detail = "Shows keybind labels on every current bar. The result is stored per bar." },
    { Name = "Key Text Off for all bars", Category = "General > Apply to all bars", Scope = "Per-bar profile data", Detail = "Hides keybind labels on every current bar. The result is stored per bar." },

    { Name = "Show minimap button", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Shows or hides the ButtonForge minimap launcher for the account/UI, independent from profiles." },
    { Name = "Lock minimap button position", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Prevents dragging the minimap launcher. It is a global helper setting." },
    { Name = "Reset minimap position", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Restores the account-wide minimap launcher position." },
    { Name = "Reset minimap defaults", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Restores default minimap launcher visibility, click assignments, and drag behavior." },
    { Name = "Drag combo dropdown", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Selects the modifier/mouse combo required to drag the minimap launcher." },
    { Name = "Capture Drag combo", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Captures the exact mouse/modifier combo used on the Capture Drag button and stores it as the minimap drag combo." },
    { Name = "Assigned minimap click actions", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Maps mouse/modifier combos to minimap launcher actions such as toggle edit mode, open GUI, list bars, or slash help." },
    { Name = "Capture Combo", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Captures a mouse/modifier combo for assigning a minimap button action without using a giant dropdown." },
    { Name = "Add / Update minimap action", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Adds or updates one assigned minimap click combo/action pair." },
    { Name = "Remove minimap action", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "Removes the selected assigned minimap click combo/action pair." },
    { Name = "Minimap tooltip assigned actions", Category = "General > Minimap button", Scope = "Global/account-wide", Detail = "The minimap tooltip lists only the click combos that currently have assigned actions." },

    { Name = "Selected profile dropdown", Category = "Profiles", Scope = "Global profile storage", Detail = "Selects a main profile entry from ButtonForgeGlobalProfiles." },
    { Name = "Profile name editbox", Category = "Profiles", Scope = "Global profile storage", Detail = "Provides the destination/new name for profile create, copy, or rename actions." },
    { Name = "Create from Current", Category = "Profiles", Scope = "Global profile storage", Detail = "Creates a new main profile from the current live ButtonForge setup." },
    { Name = "Save Current", Category = "Profiles", Scope = "Global profile storage", Detail = "Overwrites the selected main profile from the current live setup while preserving its SubProfiles table." },
    { Name = "Load Selected", Category = "Profiles", Scope = "Applies profile snapshot", Detail = "Applies the selected full profile snapshot to the current live ButtonForge setup. It is blocked in combat." },
    { Name = "Load Template", Category = "Profiles", Scope = "Applies template snapshot", Detail = "Applies layout/settings through the template path while preserving existing destination button contents where possible." },
    { Name = "Rename Profile", Category = "Profiles", Scope = "Global profile storage", Detail = "Renames the selected main profile entry without applying it to live bars." },
    { Name = "Delete Profile", Category = "Profiles", Scope = "Global profile storage", Detail = "Deletes the selected main profile entry. It does not delete live bars unless you later load/save something else." },
    { Name = "Copy Profile", Category = "Profiles", Scope = "Global profile storage", Detail = "Copies one main profile snapshot into another main profile entry." },
    { Name = "Active profile display", Category = "Profiles", Scope = "Per-character helper state", Detail = "Shows which profile/subprofile was last loaded for the character. It is informational helper state, not a live link." },
    { Name = "Profile visual settings snapshot", Category = "Profiles", Scope = "Profile/Subprofile visual snapshot", Detail = "Full profile/subprofile saves capture TextStyle, CooldownText, and DrDamageIntegration visual settings." },

    { Name = "Parent profile selector", Category = "Profiles > Subprofiles", Scope = "Global profile storage", Detail = "Chooses which main profile owns the displayed subprofile list." },
    { Name = "Subprofile dropdown", Category = "Profiles > Subprofiles", Scope = "Global profile storage", Detail = "Shows only subprofiles stored under the selected parent profile." },
    { Name = "Subprofile name editbox", Category = "Profiles > Subprofiles", Scope = "Global profile storage", Detail = "Provides the new/destination name for save, rename, duplicate, or copy operations." },
    { Name = "Save as Subprofile", Category = "Profiles > Subprofiles", Scope = "Global profile storage", Detail = "Saves the current live setup as an independent snapshot/fork under the selected parent profile." },
    { Name = "Load Subprofile", Category = "Profiles > Subprofiles", Scope = "Applies subprofile snapshot", Detail = "Loads the selected independent subprofile snapshot. It does not mirror or sync with the parent." },
    { Name = "Load as Template", Category = "Profiles > Subprofiles", Scope = "Applies template snapshot", Detail = "Applies the selected subprofile through template behavior without importing sibling subprofiles." },
    { Name = "Rename Subprofile", Category = "Profiles > Subprofiles", Scope = "Global profile storage", Detail = "Renames only the selected subprofile and blocks duplicate names under the same parent." },
    { Name = "Delete Subprofile", Category = "Profiles > Subprofiles", Scope = "Global profile storage", Detail = "Deletes only the selected subprofile under its parent profile." },
    { Name = "Source profile selector", Category = "Profiles > Copy from subprofile", Scope = "Global profile storage", Detail = "Chooses the parent profile that contains the source subprofile." },
    { Name = "Source subprofile selector", Category = "Profiles > Copy from subprofile", Scope = "Global profile storage", Detail = "Chooses the source independent subprofile snapshot to copy." },
    { Name = "Copy From Selected Subprofile", Category = "Profiles > Copy from subprofile", Scope = "Global profile storage", Detail = "Full-copies one selected source subprofile into the destination parent/subprofile. This is overwrite, not sync." },
    { Name = "Promote subprofile to main profile", Category = "Profiles > Subprofiles", Scope = "Global profile storage", Detail = "Creates or overwrites a normal main profile from a selected subprofile if the control is present in this build." },

    { Name = "Transfer source profile", Category = "Transfer", Scope = "Global profile storage", Detail = "Chooses the saved profile to import a bar from." },
    { Name = "Transfer source bar", Category = "Transfer", Scope = "Global profile storage", Detail = "Chooses the bar inside the saved source profile." },
    { Name = "Transfer copy mode", Category = "Transfer", Scope = "Import/export operation", Detail = "Full bar copies buttons and layout. Template only copies shape/settings. + keybinds variants include ButtonForge keybinds when possible." },
    { Name = "Transfer destination bar name", Category = "Transfer", Scope = "Applies to live bars", Detail = "Names the destination bar in the current live ButtonForge layout." },
    { Name = "Import to Current", Category = "Transfer", Scope = "Applies to live bars", Detail = "Copies one saved profile bar into the current live layout using the chosen copy mode." },
    { Name = "Center imported copy", Category = "Transfer", Scope = "Import-time option", Detail = "Places the imported bar near screen center rather than its saved/source coordinates." },
    { Name = "Export current bar to saved profile", Category = "Transfer", Scope = "Global profile storage", Detail = "Copies a current live bar into a saved profile entry using the chosen copy mode." },

    { Name = "Selected bar dropdown", Category = "Bars", Scope = "Per-bar profile data", Detail = "Chooses the live ButtonForge bar edited by the Bars tab controls." },
    { Name = "Create bar", Category = "Bars", Scope = "Applies to live bars", Detail = "Creates a new ButtonForge bar outside combat. Save a profile/subprofile to preserve it." },
    { Name = "Rename bar", Category = "Bars", Scope = "Per-bar profile data", Detail = "Renames the selected live ButtonForge bar and updates saved bar data when profiles are saved." },
    { Name = "Destroy bar", Category = "Bars", Scope = "Applies to live bars", Detail = "Deletes the selected live ButtonForge bar. Use profiles/restore points as backups before destructive edits." },
    { Name = "Bar info", Category = "Bars", Scope = "Session/helper", Detail = "Prints technical information about the selected bar to chat." },
    { Name = "Apply Layout", Category = "Bars > Layout", Scope = "Per-bar profile data", Detail = "Applies rows, columns, scale, gap, and alpha to the selected bar." },
    { Name = "Rows", Category = "Bars > Layout", Scope = "Per-bar profile data", Detail = "Number of button rows on the selected ButtonForge bar." },
    { Name = "Columns", Category = "Bars > Layout", Scope = "Per-bar profile data", Detail = "Number of button columns on the selected ButtonForge bar." },
    { Name = "Scale", Category = "Bars > Layout", Scope = "Per-bar profile data", Detail = "Visual scale of the selected bar." },
    { Name = "Gap", Category = "Bars > Layout", Scope = "Per-bar profile data", Detail = "Pixel spacing between buttons on the selected bar." },
    { Name = "Alpha", Category = "Bars > Layout", Scope = "Per-bar profile data", Detail = "Opacity of the selected bar." },
    { Name = "Apply Position", Category = "Bars > Position", Scope = "Per-bar profile data", Detail = "Applies exact X/Y position fields to the selected bar." },
    { Name = "Center H", Category = "Bars > Position", Scope = "Per-bar profile data", Detail = "Centers the selected bar horizontally and stores the resulting position on the bar." },
    { Name = "Center V", Category = "Bars > Position", Scope = "Per-bar profile data", Detail = "Centers the selected bar vertically and stores the resulting position on the bar." },
    { Name = "Reset bar position", Category = "Bars > Position", Scope = "Per-bar profile data", Detail = "Moves the selected bar back to its default-ish saved ButtonForge position." },
    { Name = "Nudge X/Y", Category = "Bars > Position", Scope = "Per-bar profile data", Detail = "Moves the selected bar by 1 or 10 pixels and stores the resulting position." },
    { Name = "Tooltips", Category = "Bars > Options", Scope = "Per-bar profile data", Detail = "Enables or disables ButtonForge button hover tooltips for the selected bar." },
    { Name = "Buttons locked", Category = "Bars > Options", Scope = "Per-bar profile data", Detail = "Locks or unlocks button editing on the selected bar." },
    { Name = "Hide empty buttons", Category = "Bars > Options", Scope = "Per-bar profile data", Detail = "Checked means empty slots are hidden for the selected bar." },
    { Name = "Macro text", Category = "Bars > Options", Scope = "Per-bar profile data", Detail = "Shows or hides macro-name text on the selected bar." },
    { Name = "Keybind text", Category = "Bars > Options", Scope = "Per-bar profile data", Detail = "Shows or hides keybind labels on the selected bar." },
    { Name = "Hide in vehicle", Category = "Bars > Options", Scope = "Per-bar profile data", Detail = "Hides the selected bar while vehicle UI conditions are active." },
    { Name = "Hide Spec 1", Category = "Bars > Options", Scope = "Per-bar profile data", Detail = "Hides the selected bar while talent spec 1 is active." },
    { Name = "Hide Spec 2", Category = "Bars > Options", Scope = "Per-bar profile data", Detail = "Hides the selected bar while talent spec 2 is active." },

    { Name = "Keybind text size", Category = "Bars > Button Text Style", Scope = "Profile/Subprofile visual snapshot", Detail = "Visual text setting captured/restored by full profile/subprofile saves." },
    { Name = "Count text size", Category = "Bars > Button Text Style", Scope = "Profile/Subprofile visual snapshot", Detail = "Controls ButtonForge-owned stack/count text size." },
    { Name = "Macro name text size", Category = "Bars > Button Text Style", Scope = "Profile/Subprofile visual snapshot", Detail = "Controls ButtonForge-owned macro-name label size." },
    { Name = "Cooldown number size", Category = "Bars > Button Text Style", Scope = "Profile/Subprofile visual snapshot", Detail = "Controls ButtonForge native cooldown number size." },
    { Name = "Reset Text Defaults", Category = "Bars > Button Text Style", Scope = "Profile/Subprofile visual snapshot", Detail = "Restores default ButtonForge text font/size/position settings in the current visual settings snapshot." },
    { Name = "General text colors", Category = "Bars > Button Text Colors", Scope = "Profile/Subprofile visual snapshot", Detail = "Color buttons for keybind, count/stack, macro name, and cooldown text." },
    { Name = "Cooldown range color buttons", Category = "Bars > Button Text Colors", Scope = "Profile/Subprofile visual snapshot", Detail = "Color buttons for soon, under 1 minute, minutes, hours, and days cooldown ranges." },
    { Name = "Native cooldown text", Category = "Bars > Cooldown text", Scope = "Profile/Subprofile visual snapshot", Detail = "Controls ButtonForge native cooldown number rendering on BF buttons." },
    { Name = "Visibility editbox", Category = "Bars > Visibility macro", Scope = "Per-bar profile data", Detail = "Raw secure state-driver visibility text for the selected bar." },
    { Name = "Apply Visibility", Category = "Bars > Visibility macro", Scope = "Per-bar profile data", Detail = "Applies the raw visibility/state-driver text to the selected bar." },
    { Name = "Always hide preset", Category = "Bars > Visibility advanced presets", Scope = "Per-bar profile data", Detail = "Generates a visibility rule that hides the selected bar." },
    { Name = "Hide in combat preset", Category = "Bars > Visibility advanced presets", Scope = "Per-bar profile data", Detail = "Generates [combat] hide; show for the selected bar." },
    { Name = "Show only in combat preset", Category = "Bars > Visibility advanced presets", Scope = "Per-bar profile data", Detail = "Generates [combat] show; hide for the selected bar." },
    { Name = "Hide with pet preset", Category = "Bars > Visibility advanced presets", Scope = "Per-bar profile data", Detail = "Generates a pet-based hide rule for the selected bar." },
    { Name = "Show only with pet preset", Category = "Bars > Visibility advanced presets", Scope = "Per-bar profile data", Detail = "Generates a pet-based show-only rule for the selected bar." },
    { Name = "Hide when possessing preset", Category = "Bars > Visibility advanced presets", Scope = "Per-bar profile data", Detail = "Generates a possession/override hide rule for the selected bar." },
    { Name = "Hide with vehicle UI preset", Category = "Bars > Visibility advanced presets", Scope = "Per-bar profile data", Detail = "Generates a vehicle UI hide rule for the selected bar." },
    { Name = "Copy visibility from bar", Category = "Bars > Visibility advanced presets", Scope = "Per-bar profile data", Detail = "Copies another bar's visibility text into the selected bar visibility editbox." },
    { Name = "Copy to Box", Category = "Bars > Visibility advanced presets", Scope = "Session/helper", Detail = "Copies the selected source bar's visibility text into the editbox before applying." },
    { Name = "Apply Preset", Category = "Bars > Visibility advanced presets", Scope = "Per-bar profile data", Detail = "Writes the generated preset visibility text to the selected bar." },
    { Name = "Clear visibility preset", Category = "Bars > Visibility advanced presets", Scope = "Session/helper", Detail = "Clears the preset checkboxes/editbox in the GUI; apply/save determines actual bar data." },

    { Name = "Create/Update Stance Pages", Category = "Stances", Scope = "Per-bar profile data", Detail = "Creates linked overlay bars that show/hide by stance/form without changing secure actions in combat." },
    { Name = "Stance mode", Category = "Stances", Scope = "Per-bar profile data", Detail = "auto, druid, warrior, rogue, priest, deathknight, paladin, hunter, mage, warlock, shaman, or basic page templates." },
    { Name = "Base bar", Category = "Stances", Scope = "Per-bar profile data", Detail = "The selected bar used as the root for stance-page overlay creation." },
    { Name = "Stance group selector", Category = "Stances", Scope = "Per-bar profile data", Detail = "Selects an existing linked stance-page group." },
    { Name = "Stance page selector", Category = "Stances", Scope = "Per-bar profile data", Detail = "Selects one page inside the stance group for editing or force-showing." },
    { Name = "Force Show", Category = "Stances", Scope = "Session/helper", Detail = "Temporarily shows a hidden stance page for editing." },
    { Name = "Auto Form", Category = "Stances", Scope = "Per-bar profile data", Detail = "Restores live stance/form visibility behavior for the selected group." },
    { Name = "Align Pages", Category = "Stances", Scope = "Per-bar profile data", Detail = "Copies position/shape settings across pages in a stance group." },
    { Name = "List Pages", Category = "Stances", Scope = "Session/helper", Detail = "Prints stance group/page information to chat." },
    { Name = "Duplicate Group", Category = "Stances", Scope = "Applies to live bars", Detail = "Opens/uses the Tools duplicate flow for the selected stance group." },
    { Name = "Destroy Group", Category = "Stances", Scope = "Applies to live bars", Detail = "Deletes a linked stance group, not just one visible page." },
    { Name = "Lock Mode", Category = "Stances", Scope = "Global/account-wide helper state", Detail = "Locks stance group edit mode so normal dragging does not accidentally desync pages." },
    { Name = "Unlock Mode", Category = "Stances", Scope = "Global/account-wide helper state", Detail = "Unlocks stance group edit mode for page-specific editing." },
    { Name = "Alt-drag whole stance group", Category = "Stances", Scope = "Session/control behavior", Detail = "Holding Alt while starting a bar drag moves all linked stance pages together." },

    { Name = "Dual Spec status", Category = "Dual Spec", Scope = "Session/helper", Detail = "Shows detected spec status and helper state for dual-spec features." },
    { Name = "Apply Keys", Category = "Dual Spec", Scope = "Applies live keybinds", Detail = "Applies the configured ButtonForge keybind profile for the current spec." },
    { Name = "Apply Buttons", Category = "Dual Spec", Scope = "Applies to live bars", Detail = "Applies saved spec-specific button action snapshots for current spec." },
    { Name = "Apply Layout", Category = "Dual Spec", Scope = "Applies to live bars", Detail = "Applies saved spec-specific layout snapshots for current spec." },
    { Name = "Hide in Spec 1", Category = "Dual Spec", Scope = "Per-bar profile data", Detail = "Hides the selected bar while spec 1 is active." },
    { Name = "Hide in Spec 2", Category = "Dual Spec", Scope = "Per-bar profile data", Detail = "Hides the selected bar while spec 2 is active." },
    { Name = "Shared dual-spec behavior", Category = "Dual Spec", Scope = "Per-bar profile data", Detail = "Marks the selected bar as shared between specs." },
    { Name = "Only Spec 1", Category = "Dual Spec", Scope = "Per-bar profile data", Detail = "Convenience button that configures the selected bar to appear only in spec 1." },
    { Name = "Only Spec 2", Category = "Dual Spec", Scope = "Per-bar profile data", Detail = "Convenience button that configures the selected bar to appear only in spec 2." },
    { Name = "Copy Current buttons to Spec 1", Category = "Dual Spec > Spec-specific buttons", Scope = "Per-bar profile data", Detail = "Stores the current selected bar button actions as the spec 1 snapshot." },
    { Name = "Copy Current buttons to Spec 2", Category = "Dual Spec > Spec-specific buttons", Scope = "Per-bar profile data", Detail = "Stores the current selected bar button actions as the spec 2 snapshot." },
    { Name = "Spec 1 buttons to Spec 2", Category = "Dual Spec > Spec-specific buttons", Scope = "Per-bar profile data", Detail = "Copies spec 1 action snapshot into spec 2 for the selected bar." },
    { Name = "Spec 2 buttons to Spec 1", Category = "Dual Spec > Spec-specific buttons", Scope = "Per-bar profile data", Detail = "Copies spec 2 action snapshot into spec 1 for the selected bar." },
    { Name = "Reset to Shared Buttons", Category = "Dual Spec > Spec-specific buttons", Scope = "Per-bar profile data", Detail = "Clears spec-specific button action snapshots for the selected bar." },
    { Name = "Button Report", Category = "Dual Spec > Spec-specific buttons", Scope = "Session/helper", Detail = "Prints/report spec-specific button data for debugging." },
    { Name = "Copy Current layout to Spec 1", Category = "Dual Spec > Spec-specific layout", Scope = "Per-bar profile data", Detail = "Stores the selected bar's current layout as spec 1 layout snapshot." },
    { Name = "Copy Current layout to Spec 2", Category = "Dual Spec > Spec-specific layout", Scope = "Per-bar profile data", Detail = "Stores the selected bar's current layout as spec 2 layout snapshot." },
    { Name = "Spec 1 layout to Spec 2", Category = "Dual Spec > Spec-specific layout", Scope = "Per-bar profile data", Detail = "Copies spec 1 layout snapshot into spec 2 for the selected bar." },
    { Name = "Spec 2 layout to Spec 1", Category = "Dual Spec > Spec-specific layout", Scope = "Per-bar profile data", Detail = "Copies spec 2 layout snapshot into spec 1 for the selected bar." },
    { Name = "Reset to Shared Layout", Category = "Dual Spec > Spec-specific layout", Scope = "Per-bar profile data", Detail = "Clears spec-specific layout snapshots for the selected bar." },
    { Name = "Layout Report", Category = "Dual Spec > Spec-specific layout", Scope = "Session/helper", Detail = "Prints/report spec-specific layout data for debugging." },
    { Name = "Dual spec BF keybind profile", Category = "Dual Spec > BF keybinds", Scope = "Global/account-wide keybind helper", Detail = "Maps spec 1/spec 2 to ButtonForge keybind profile names." },
    { Name = "Save dual-spec keybind mapping", Category = "Dual Spec > BF keybinds", Scope = "Global/account-wide keybind helper", Detail = "Saves which ButtonForge keybind profile should load per spec." },
    { Name = "Make Visibility Shared", Category = "Dual Spec > Bulk tools", Scope = "Per-bar profile data", Detail = "Clears Hide Spec 1 / Hide Spec 2 from bars without deleting per-spec button/layout snapshots." },
    { Name = "Dual Spec Setup Report", Category = "Dual Spec > Bulk tools", Scope = "Session/helper", Detail = "Exports/prints dual-spec setup information for troubleshooting." },

    { Name = "Duplicate bar", Category = "Tools > Duplicate", Scope = "Applies to live bars", Detail = "Creates a copy of an existing ButtonForge bar using full or template-only copy mode." },
    { Name = "Duplicate stance group", Category = "Tools > Duplicate", Scope = "Applies to live bars", Detail = "Creates a new linked stance group from an existing group using full or template-only mode." },
    { Name = "Center new duplicate", Category = "Tools > Duplicate", Scope = "Import-time option", Detail = "Places a duplicated bar/group near screen center rather than on top of the source." },
    { Name = "Bar preset", Category = "Tools > Bar presets", Scope = "Applies to live bars", Detail = "Creates common starter bars or stance groups from preset choices." },
    { Name = "Import source: Raw Blizzard slots", Category = "Tools > Import Blizzard / Bartender action bar", Scope = "Import-time option", Detail = "Imports fixed action slot ranges from the Blizzard action bar system." },
    { Name = "Import source: Visible Bartender/Blizzard", Category = "Tools > Import Blizzard / Bartender action bar", Scope = "Import-time option", Detail = "Best-effort imports the currently visible action button actions from Bartender/Blizzard frames." },
    { Name = "Import keybinds", Category = "Tools > Import Blizzard / Bartender action bar", Scope = "Applies live keybinds", Detail = "Copies usable source keybinds into ButtonForge button keybinds where possible." },
    { Name = "Destination bar", Category = "Tools > Import Blizzard / Bartender action bar", Scope = "Applies to live bars", Detail = "Names the ButtonForge bar created/updated by the import." },
    { Name = "Import Action Bar", Category = "Tools > Import Blizzard / Bartender action bar", Scope = "Applies to live bars", Detail = "Runs the raw or visible action-bar import into ButtonForge." },
    { Name = "Copy source bar position/size", Category = "Tools > Import Blizzard / Bartender action bar", Scope = "Import-time option", Detail = "Best-effort copies source frame geometry: position, scale, rows/columns, and button gap." },
    { Name = "Center new copy", Category = "Tools > Import Blizzard / Bartender action bar", Scope = "Import-time option", Detail = "Centers a newly-created imported ButtonForge bar and is mutually exclusive with copying source geometry." },
    { Name = "Scan Conflicts", Category = "Tools > Keybind manager", Scope = "Session/helper", Detail = "Scans for ButtonForge keybind conflicts and reports them." },
    { Name = "Keybind Report", Category = "Tools > Keybind manager", Scope = "Session/helper", Detail = "Exports/prints ButtonForge keybind information for troubleshooting." },
    { Name = "Clear Unsafe", Category = "Tools > Keybind manager", Scope = "Applies live keybinds", Detail = "Clears unsafe/conflicting ButtonForge keybinds after confirmation." },
    { Name = "Export Setup Report", Category = "Tools > Keybind manager", Scope = "Global/account-wide report cache", Detail = "Stores a setup report in ButtonForgeGlobalSettings.LastSetupReport." },
    { Name = "Open Keybind GUI", Category = "Tools > Keybind manager", Scope = "Session/helper", Detail = "Opens the ButtonForge keybind manager window." },
    { Name = "Save BF Keys", Category = "Tools > Keybind manager", Scope = "Global/account-wide keybind helper", Detail = "Saves ButtonForge-only keybinds as a named keybind profile." },
    { Name = "Load BF Keys", Category = "Tools > Keybind manager", Scope = "Applies live keybinds", Detail = "Loads a saved ButtonForge keybind profile into the current keybinding state." },
    { Name = "Delete BF key profile", Category = "Tools > Keybind manager", Scope = "Global/account-wide keybind helper", Detail = "Deletes a saved ButtonForge keybind profile." },
    { Name = "Clear BF keybinds", Category = "Tools > Keybind manager", Scope = "Applies live keybinds", Detail = "Clears current ButtonForge-only keybinds." },

    { Name = "Detected addon status", Category = "Integrations", Scope = "Session/helper", Detail = "Shows whether supported external addons are currently loaded." },
    { Name = "DrDamage integration", Category = "Integrations > DrDamage", Scope = "Profile/Subprofile visual snapshot", Detail = "Controls whether ButtonForge spell buttons show DrDamage text when DrDamage is installed." },
    { Name = "OmniCC cooldown mode", Category = "Integrations > Cooldown Text", Scope = "Profile/Subprofile visual snapshot", Detail = "Lets OmniCC handle ButtonForge cooldown numbers instead of ButtonForge native cooldown text." },
    { Name = "Hide DrDamage while cooldown active", Category = "Integrations > Cooldown Text", Scope = "Profile/Subprofile visual snapshot", Detail = "Hides DrDamage text while ButtonForge cooldown number text is visible." },
    { Name = "OmniCC-like tiny fallback", Category = "Integrations > Cooldown Text", Scope = "Profile/Subprofile visual snapshot", Detail = "Uses a compact OmniCC-like style for ButtonForge's fallback cooldown text on tiny buttons." },
    { Name = "ActionBarSaver import text", Category = "Integrations > ActionBarSaver import", Scope = "Import-time option", Detail = "Pastes ActionBarSaver data for ButtonForge to import into BF bars." },
    { Name = "Import ABS", Category = "Integrations > ActionBarSaver import", Scope = "Applies to live bars", Detail = "Creates/updates ButtonForge bars from pasted ActionBarSaver data." },
    { Name = "KeyBindingsProfiler import text", Category = "Integrations > KeyBindingsProfiler", Scope = "Import-time option", Detail = "Pastes KeyBindingsProfiler data for ButtonForge keybind import." },
    { Name = "Import KBP", Category = "Integrations > KeyBindingsProfiler", Scope = "Applies live keybinds", Detail = "Applies pasted KeyBindingsProfiler bindings to ButtonForge buttons." },

    { Name = "Create Restore Point", Category = "Repair > Restore points", Scope = "Global/account-wide safety storage", Detail = "Stores a current ButtonForge safety snapshot for manual recovery." },
    { Name = "Restore Last", Category = "Repair > Restore points", Scope = "Applies to live bars", Detail = "Restores the most recent ButtonForge restore point." },
    { Name = "Repair All", Category = "Repair > Panic repair", Scope = "Applies to live bars", Detail = "Runs broad safety repair helpers and creates a restore point first." },
    { Name = "Scan Layout", Category = "Repair > Panic repair", Scope = "Session/helper", Detail = "Scans current bars for layout problems and reports them." },
    { Name = "Fix Button Layers", Category = "Repair > Panic repair", Scope = "Applies to live bars", Detail = "Repairs live button frame layering when icons/overlays appear wrong." },
    { Name = "Refresh Buttons", Category = "Repair > Panic repair", Scope = "Applies to live bars", Detail = "Rebuilds/refetches live button visuals from saved bar data." },
    { Name = "Clamp Values", Category = "Repair > Panic repair", Scope = "Applies to live bars", Detail = "Clamps invalid layout values such as scale, gap, rows, columns, or alpha." },
    { Name = "Repair Bonus Bars", Category = "Repair > Specific repairs", Scope = "Applies to live bars", Detail = "Repairs bonus-bar metadata and action slots used by ButtonForge bonus helpers." },
    { Name = "Repair Stance Groups", Category = "Repair > Specific repairs", Scope = "Applies to live bars", Detail = "Repairs linked stance group metadata, visibility drivers, and duplicate/off-mode pages." },
    { Name = "Clean Orphans", Category = "Repair > Specific repairs", Scope = "Applies to live bars", Detail = "Removes stance pages missing group/page metadata or duplicate pages inside one group." },
    { Name = "Reset Visibility", Category = "Repair > Specific repairs", Scope = "Per-bar profile data", Detail = "Resets broken visibility/state drivers to a safe visible state." },

    { Name = "Export type", Category = "Import/Export > Export string", Scope = "Package-dependent", Detail = "Chooses whether to export current layout, selected profile, selected bar, stance group, all profiles, or everything." },
    { Name = "Export mode", Category = "Import/Export > Export string", Scope = "Package-dependent", Detail = "Full exports include broad data. Template-only exports strip button contents where supported." },
    { Name = "Generate Export", Category = "Import/Export > Export string", Scope = "Package-dependent", Detail = "Creates a copy/paste export string from the selected source/mode." },
    { Name = "Clear Export", Category = "Import/Export > Export string", Scope = "Session/helper", Detail = "Clears only the export editbox text in the GUI." },
    { Name = "Import mode", Category = "Import/Export > Import string", Scope = "Import-time option", Detail = "Preview, import as profile, merge current, or replace current depending on the pasted package." },
    { Name = "Preview Import", Category = "Import/Export > Import string", Scope = "Session/helper", Detail = "Reads the pasted string and reports what it contains without applying it." },
    { Name = "Import as Profile", Category = "Import/Export > Import string", Scope = "Global profile storage", Detail = "Stores the pasted package as a saved profile when supported." },
    { Name = "Merge Current", Category = "Import/Export > Import string", Scope = "Applies to live bars", Detail = "Merges pasted bars/data into the current live setup after confirmation." },
    { Name = "Replace Current", Category = "Import/Export > Import string", Scope = "Applies to live bars", Detail = "Replaces the current live setup with pasted data after confirmation." },


    { Name = "Import as Subprofile", Category = "Import/Export > Import string", Scope = "Saved profile storage", Detail = "Stores the pasted package as an independent subprofile under the selected parent profile. It does not import sibling subprofiles unless the package explicitly contains profile collections." },
    { Name = "Import destination parent", Category = "Import/Export > Import string", Scope = "Import-time option", Detail = "Chooses which main profile receives an imported subprofile." },
    { Name = "Selected subprofile export", Category = "Import/Export > Export string", Scope = "Import/Export package", Detail = "Exports only the selected subprofile snapshot. Template-only export strips sibling subprofile collections." },
    { Name = "Subprofile copy mode", Category = "Profiles > Copy from subprofile", Scope = "Saved profile storage", Detail = "Controls how the selected source subprofile is copied into the selected destination subprofile." },
    { Name = "Full subprofile copy", Category = "Profiles > Copy from subprofile", Scope = "Saved profile storage", Detail = "Replaces destination subprofile with a full independent deep-copy of the source subprofile." },
    { Name = "Layout/settings only subprofile copy", Category = "Profiles > Copy from subprofile", Scope = "Saved profile storage", Detail = "Copies matched bar layout/settings while keeping destination button contents where possible." },
    { Name = "Button contents only subprofile copy", Category = "Profiles > Copy from subprofile", Scope = "Saved profile storage", Detail = "Copies action/button contents to matched destination bars while keeping layout where possible." },
    { Name = "Keybinds only subprofile copy", Category = "Profiles > Copy from subprofile", Scope = "Saved profile storage", Detail = "Copies keybind-related fields to matched destination bars/buttons." },
    { Name = "Visibility only subprofile copy", Category = "Profiles > Copy from subprofile", Scope = "Saved profile storage", Detail = "Copies visibility/state-driver fields to matched destination bars." },
    { Name = "Titan Panel launcher", Category = "General / Titan Panel", Scope = "Global/account-wide", Detail = "Optional launcher plugin. It appears in Titan Panel only when Titan can register ButtonForge as a plugin." },

    { Name = "Help page", Category = "Help", Scope = "Session/helper", Detail = "Shows explanations for the custom ButtonForge WotLK fork. It does not alter saved data." },
    { Name = "Commands page", Category = "Commands", Scope = "Session/helper", Detail = "Runs /bufo command text from inside the GUI." },
    { Name = "Run Command", Category = "Commands", Scope = "Applies command-dependent behavior", Detail = "Runs the typed ButtonForge command exactly like using /bufo in chat." },
    { Name = "Clear Command", Category = "Commands", Scope = "Session/helper", Detail = "Clears only the command input box." },
};


-- v1.69.020: consistent scope wording. Some options are physically stored in
-- ButtonForgeGlobalSettings but restored by profile/subprofile snapshots, so
-- they are not accurately described as purely global.
function BF_UI_NormalizeScopeLabel(scope)
    scope = tostring(scope or "Unknown");
    local lower = string.lower(scope);
    if string.find(lower, "profile/subprofile visual") then return "Profile/Subprofile snapshot"; end
    if string.find(lower, "per%-bar") or string.find(lower, "bar profile") then return "Per-bar / profile data"; end
    if string.find(lower, "global profile storage") then return "Saved profile storage"; end
    if string.find(lower, "global/account") then return "Global/account-wide"; end
    if string.find(lower, "applies subprofile") or string.find(lower, "applies profile") or string.find(lower, "applies template") or string.find(lower, "applies to live") or string.find(lower, "applies live") then return "Applies to live setup"; end
    if string.find(lower, "import") or string.find(lower, "package") then return "Import/Export package"; end
    if string.find(lower, "session") then return "Session/helper"; end
    return scope;
end

function BF_UI_ScopeDetailPrefix(scope)
    local norm = BF_UI_NormalizeScopeLabel(scope);
    if norm == "Profile/Subprofile snapshot" then return "Stored in runtime settings, but saved/restored by full profile and subprofile loads."; end
    if norm == "Per-bar / profile data" then return "Stored on bars and carried by profile/subprofile snapshots."; end
    if norm == "Saved profile storage" then return "Stored in ButtonForgeGlobalProfiles; does not auto-sync or mirror."; end
    if norm == "Global/account-wide" then return "Stored account-wide; not changed by profile/subprofile loads unless explicitly noted."; end
    if norm == "Applies to live setup" then return "This action changes the current live ButtonForge setup when you run it."; end
    if norm == "Import/Export package" then return "Used only while generating, previewing, or importing copy/paste packages."; end
    if norm == "Session/helper" then return "Helper/UI state only; usually not a saved layout setting."; end
    return nil;
end

local BF_UI_OPTION_SCOPE_BY_TITLE = nil;
local function BF_UI_BuildOptionScopeLookup()
    if BF_UI_OPTION_SCOPE_BY_TITLE then return BF_UI_OPTION_SCOPE_BY_TITLE; end
    BF_UI_OPTION_SCOPE_BY_TITLE = {};
    for i = 1, #BF_UI_OPTION_SCOPE_ROWS do
        local row = BF_UI_OPTION_SCOPE_ROWS[i];
        if row and row.Name then BF_UI_OPTION_SCOPE_BY_TITLE[string.lower(row.Name)] = row; end
    end
    -- Aliases for tooltip titles that are shorter/different than the navigator row names.
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Capture Drag")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Minimap drag combo")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Capture Combo")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Minimap click assignments")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("ESC closes ButtonForge GUI")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("ESC closes ButtonForge GUI")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Cooldown range colors")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Use cooldown range colors")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Use cooldown range colors")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Use cooldown range colors")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Text font preset")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Text font preset")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Number font preset")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Number font preset")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Sharper/pixel-snapped text positioning")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Sharper/pixel-snapped text positioning")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("ButtonForge native cooldown numbers")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("ButtonForge native cooldown numbers")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("OmniCC cooldown numbers")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("OmniCC cooldown numbers")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Hide DrDamage during cooldown text")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Hide DrDamage during cooldown text")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("OmniCC-like fallback style")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("OmniCC-like fallback style")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Subprofile name")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Subprofile name")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Load Subprofile")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Load Subprofile")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Load Subprofile as Template")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Load Subprofile as Template")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Copy from subprofile")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Copy from subprofile")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Copy From Selected Subprofile")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Copy from subprofile")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Import as Subprofile")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Import as Subprofile")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Subprofile copy mode")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Subprofile copy mode")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Keybind")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Button text colors")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Count / stack")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Button text colors")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Macro name")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Button text colors")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Cooldown")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Button text colors")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Soon")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Use cooldown range colors")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Under 1 min")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Use cooldown range colors")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Minutes")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Use cooldown range colors")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Hours")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Use cooldown range colors")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Days")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Use cooldown range colors")];
    BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Center imported copy")] = BF_UI_OPTION_SCOPE_BY_TITLE[string.lower("Center new copy")];
    return BF_UI_OPTION_SCOPE_BY_TITLE;
end

local function BF_UI_OptionScopeTagsEnabled()
    return ButtonForgeGlobalSettings and ButtonForgeGlobalSettings.ShowOptionScopeTags == true;
end

local function BF_UI_SetOptionScopeTagsEnabled(enabled)
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    ButtonForgeGlobalSettings.ShowOptionScopeTags = enabled and true or false;
end

local function BF_UI_GetOptionScopeForTitle(title)
    if not title then return nil; end
    local lookup = BF_UI_BuildOptionScopeLookup();
    return lookup[string.lower(tostring(title))];
end

local function BF_UI_CreateRedButton(parent, text, width, x, y, onClick)
    local b = CreateFrame("Button", nil, parent);
    b:SetWidth(width or 110);
    b:SetHeight(22);
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0);
    b:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 8, edgeSize = 9,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    });
    b:SetBackdropColor(0.42, 0.02, 0.02, 0.96);
    b:SetBackdropBorderColor(1, 0.16, 0.16, 1);
    local label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
    label:SetPoint("CENTER", b, "CENTER", 0, 1);
    label:SetText(text or "Open");
    label:SetTextColor(1, 0.92, 0.92, 1);
    b.Label = label;
    b:SetScript("OnEnter", function(self) self:SetBackdropColor(0.65, 0.04, 0.04, 1); end);
    b:SetScript("OnLeave", function(self) self:SetBackdropColor(0.42, 0.02, 0.02, 0.96); end);
    b:SetScript("OnClick", onClick);
    return b;
end

local function BF_UI_FilterOptionScopeRows(text)
    local q = string.lower(tostring(text or ""));
    local out = {};
    for i = 1, #BF_UI_OPTION_SCOPE_ROWS do
        local row = BF_UI_OPTION_SCOPE_ROWS[i];
        local hay = string.lower(tostring(row.Name or "").." "..tostring(row.Category or "").." "..tostring(row.Scope or "").." "..tostring(row.Detail or ""));
        if q == "" or string.find(hay, q, 1, true) then table.insert(out, row); end
    end
    return out;
end

local function BF_UI_RefreshOptionScopeNavigator()
    local nav = UI.optionScopeNavigator;
    if not nav or not nav.Content then return; end
    local query = nav.SearchBox and nav.SearchBox:GetText() or "";
    local rows = BF_UI_FilterOptionScopeRows(query);
    nav.RowFrames = nav.RowFrames or {};
    local rowWidth = tonumber(nav.RowWidth) or 652;
    local nameWidth = math.max(230, math.floor(rowWidth * 0.43));
    local scopeX = nameWidth + 18;
    local scopeWidth = math.max(180, rowWidth - scopeX - 10);
    local rowHeight = 86;
    local y = 0;
    for i = 1, #rows do
        local rowFrame = nav.RowFrames[i];
        if not rowFrame then
            rowFrame = CreateFrame("Frame", nil, nav.Content);
            if rowFrame.SetFrameLevel and nav.Content and nav.Content.GetFrameLevel then
                rowFrame:SetFrameLevel((nav.Content:GetFrameLevel() or 0) + 2);
            end
            rowFrame.bg = rowFrame:CreateTexture(nil, "BACKGROUND");
            rowFrame.bg:SetPoint("TOPLEFT", rowFrame, "TOPLEFT", 0, 0);
            rowFrame.bg:SetPoint("BOTTOMRIGHT", rowFrame, "BOTTOMRIGHT", 0, 0);
            rowFrame.name = rowFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal");
            rowFrame.name:SetJustifyH("LEFT");
            rowFrame.name:SetJustifyV("TOP");
            rowFrame.name:SetTextColor(1, 0.86, 0.05, 1);
            rowFrame.scope = rowFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight");
            rowFrame.scope:SetJustifyH("LEFT");
            rowFrame.scope:SetJustifyV("TOP");
            rowFrame.scope:SetTextColor(1, 0.58, 0.58, 1);
            rowFrame.detail = rowFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight");
            rowFrame.detail:SetJustifyH("LEFT");
            rowFrame.detail:SetJustifyV("TOP");
            rowFrame.detail:SetTextColor(0.92, 0.92, 0.92, 1);
            nav.RowFrames[i] = rowFrame;
        end
        local data = rows[i];
        rowFrame:ClearAllPoints();
        rowFrame:SetPoint("TOPLEFT", nav.Content, "TOPLEFT", 0, y);
        if rowFrame.SetFrameLevel and nav.Content and nav.Content.GetFrameLevel then
            rowFrame:SetFrameLevel((nav.Content:GetFrameLevel() or 0) + 2);
        end
        rowFrame:SetWidth(rowWidth);
        rowFrame:SetHeight(rowHeight - 4);
        rowFrame.name:ClearAllPoints();
        rowFrame.name:SetPoint("TOPLEFT", rowFrame, "TOPLEFT", 10, -8);
        rowFrame.name:SetWidth(nameWidth);
        rowFrame.name:SetHeight(22);
        rowFrame.scope:ClearAllPoints();
        rowFrame.scope:SetPoint("TOPLEFT", rowFrame, "TOPLEFT", scopeX, -8);
        rowFrame.scope:SetWidth(scopeWidth);
        rowFrame.scope:SetHeight(22);
        rowFrame.detail:ClearAllPoints();
        rowFrame.detail:SetPoint("TOPLEFT", rowFrame, "TOPLEFT", 10, -36);
        rowFrame.detail:SetWidth(rowWidth - 24);
        rowFrame.detail:SetHeight(44);
        rowFrame.name:SetText(tostring(data.Category or "").." | "..tostring(data.Name or ""));
        rowFrame.scope:SetText("Scope: "..BF_UI_NormalizeScopeLabel(data.Scope));
        rowFrame.detail:SetText(tostring(data.Detail or ""));
        if i - math.floor(i / 2) * 2 == 0 then
            rowFrame.bg:SetTexture(0.22, 0.16, 0.08, 0.92);
        else
            rowFrame.bg:SetTexture(0.10, 0.10, 0.10, 0.92);
        end
        rowFrame:Show();
        y = y - rowHeight;
    end
    for i = #rows + 1, #(nav.RowFrames) do
        if nav.RowFrames[i] then nav.RowFrames[i]:Hide(); end
    end
    if nav.NoResults then
        nav.NoResults:SetWidth(rowWidth - 20);
        if #rows == 0 then nav.NoResults:Show(); else nav.NoResults:Hide(); end
    end
    local h = math.max(404, (#rows * rowHeight) + 12);
    nav.Content:SetWidth(rowWidth);
    nav.Content:SetHeight(h);
    if nav.CountText then nav.CountText:SetText(tostring(#rows).." option/feature scope entr"..(#rows == 1 and "y" or "ies")); end
end

local function BF_UI_OpenOptionScopeNavigator()
    local function raiseScopeNavigator(frame)
        if not frame then return; end
        frame:SetFrameStrata("TOOLTIP");
        frame:SetFrameLevel(10000);
        if frame.SetToplevel then frame:SetToplevel(true); end
        if frame.Raise then frame:Raise(); end
    end
    local function addScopeEscFrame()
        if type(UISpecialFrames) ~= "table" then return; end
        for i = #UISpecialFrames, 1, -1 do
            if UISpecialFrames[i] == "ButtonForgeOptionScopeNavigator" then table.remove(UISpecialFrames, i); end
        end
        table.insert(UISpecialFrames, "ButtonForgeOptionScopeNavigator");
    end
    local function removeScopeEscFrame()
        if type(UISpecialFrames) ~= "table" then return; end
        for i = #UISpecialFrames, 1, -1 do
            if UISpecialFrames[i] == "ButtonForgeOptionScopeNavigator" then table.remove(UISpecialFrames, i); end
        end
    end
    local function layoutScopeNavigator(f)
        if not f then return; end
        local parentW = (UIParent and UIParent.GetWidth and UIParent:GetWidth()) or 1024;
        local parentH = (UIParent and UIParent.GetHeight and UIParent:GetHeight()) or 768;
        local w = math.floor(math.min(math.max(parentW * 0.58, 820), parentW - 80));
        local h = math.floor(math.min(math.max(parentH * 0.62, 560), parentH - 120));
        f:SetWidth(w);
        f:SetHeight(h);
        if f.Title then
            f.Title:ClearAllPoints();
            f.Title:SetPoint("TOP", f, "TOP", 0, -18);
            f.Title:SetWidth(w - 90);
            f.Title:SetJustifyH("CENTER");
        end
        if f.SearchLabel then
            f.SearchLabel:ClearAllPoints();
            f.SearchLabel:SetPoint("TOP", f, "TOP", 0, -58);
            f.SearchLabel:SetWidth(140);
            f.SearchLabel:SetJustifyH("CENTER");
        end
        if f.SearchBox and f.SearchBox.Container then
            f.SearchBox.Container:ClearAllPoints();
            f.SearchBox.Container:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -80);
            f.SearchBox.Container:SetWidth(w - 40);
            if f.SearchBox.ScrollFrame then f.SearchBox.ScrollFrame:SetWidth(w - 50); end
        end
        if f.CountText then
            f.CountText:ClearAllPoints();
            f.CountText:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -112);
            f.CountText:SetWidth(w - 40);
        end
        if f.InfoText then
            f.InfoText:ClearAllPoints();
            f.InfoText:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -132);
            f.InfoText:SetWidth(w - 40);
        end
        if f.ListHeader then
            f.ListHeader:ClearAllPoints();
            f.ListHeader:SetPoint("TOPLEFT", f, "TOPLEFT", 28, -152);
            f.ListHeader:SetWidth(w - 76);
        end
        local baseLevel = (f.GetFrameLevel and f:GetFrameLevel()) or 10000;
        if f.ListBg and f.ListBg.SetFrameLevel then
            f.ListBg:SetFrameLevel(baseLevel + 1);
        end
        if f.ScrollFrame then
            f.ScrollFrame:ClearAllPoints();
            f.ScrollFrame:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -176);
            f.ScrollFrame:SetWidth(w - 52);
            f.ScrollFrame:SetHeight(h - 206);
            if f.ScrollFrame.SetFrameLevel then f.ScrollFrame:SetFrameLevel(baseLevel + 20); end
        end
        if f.Content and f.Content.SetFrameLevel then
            f.Content:SetFrameLevel(baseLevel + 25);
        end
        if f.ListBg and f.ScrollFrame then
            f.ListBg:ClearAllPoints();
            f.ListBg:SetPoint("TOPLEFT", f.ScrollFrame, "TOPLEFT", -8, 8);
            f.ListBg:SetPoint("BOTTOMRIGHT", f.ScrollFrame, "BOTTOMRIGHT", 24, -8);
        end
        f.RowWidth = math.max(300, w - 70);
        if f.Content then f.Content:SetWidth(f.RowWidth); end
        BF_UI_RefreshOptionScopeNavigator();
    end

    if UI.optionScopeNavigator then
        UI.optionScopeNavigator:Show();
        addScopeEscFrame();
        raiseScopeNavigator(UI.optionScopeNavigator);
        layoutScopeNavigator(UI.optionScopeNavigator);
        return;
    end

    local anchor = UI.frame or UIParent;
    local f = CreateFrame("Frame", "ButtonForgeOptionScopeNavigator", UIParent);
    f:SetPoint("CENTER", anchor, "CENTER", 0, 0);
    raiseScopeNavigator(f);
    if f.SetClampedToScreen then f:SetClampedToScreen(true); end
    f:SetScript("OnShow", function(self) addScopeEscFrame(); raiseScopeNavigator(self); layoutScopeNavigator(self); end);
    f:SetScript("OnHide", function() removeScopeEscFrame(); end);
    f:SetScript("OnMouseDown", function(self) raiseScopeNavigator(self); end);
    f:EnableMouse(true);
    f:SetMovable(true);
    f:RegisterForDrag("LeftButton");
    f:SetScript("OnDragStart", function(self) self:StartMoving(); end);
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); end);
    f:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 4, right = 4, top = 4, bottom = 4 }
    });
    f:SetBackdropColor(0.025, 0.025, 0.025, 1);
    f:SetBackdropBorderColor(0.95, 0.12, 0.12, 1);

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge");
    title:SetText("ButtonForge Option Scope Map");
    title:SetTextColor(1, 0.26, 0.26, 1);
    f.Title = title;


    local searchLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall");
    searchLabel:SetText("Search");
    searchLabel:SetTextColor(1, 0.92, 0.10, 1);
    f.SearchLabel = searchLabel;

    local search = BF_UI_CreateEditBox(f, 680, 20, -80, false);
    f.SearchBox = search;
    search:SetScript("OnTextChanged", function() BF_UI_RefreshOptionScopeNavigator(); end);
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus(); f:Hide(); end);

    f.CountText = BF_UI_CreateLabel(f, "", 20, -112, "GameFontHighlightSmall", 640);
    f.CountText:SetTextColor(1, 1, 1, 1);
    f.InfoText = BF_UI_CreateLabel(f, "Scope labels: Global/account-wide, Per-bar/profile data, Profile/Subprofile snapshot, Applies live setup, Session/helper, or Import/Export package. Use ESC to close.", 20, -132, "GameFontHighlightSmall", 670);
    f.InfoText:SetTextColor(0.98, 0.98, 0.98, 1);

    local header = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall");
    header:SetText("Feature / option                                                Scope / storage behavior");
    header:SetTextColor(1, 0.82, 0.05, 1);
    header:SetPoint("TOPLEFT", f, "TOPLEFT", 28, -150);
    header:SetWidth(640);
    header:SetJustifyH("LEFT");
    f.ListHeader = header;

    local listBg = CreateFrame("Frame", nil, f);
    listBg:EnableMouse(false);
    if listBg.SetFrameLevel and f.GetFrameLevel then listBg:SetFrameLevel((f:GetFrameLevel() or 10000) + 1); end
    listBg:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    });
    listBg:SetBackdropColor(0.02, 0.02, 0.02, 0.88);
    listBg:SetBackdropBorderColor(0.45, 0.45, 0.45, 1);
    f.ListBg = listBg;

    local sf = CreateFrame("ScrollFrame", "ButtonForgeOptionScopeNavigatorScroll", f, "UIPanelScrollFrameTemplate");
    if sf.SetFrameLevel and f.GetFrameLevel then sf:SetFrameLevel((f:GetFrameLevel() or 10000) + 20); end
    sf:EnableMouseWheel(true);
    local content = CreateFrame("Frame", nil, sf);
    if content.SetFrameLevel and sf.GetFrameLevel then content:SetFrameLevel((sf:GetFrameLevel() or 10000) + 5); end
    content:SetWidth(652);
    content:SetHeight(404);
    sf:SetScrollChild(content);
    sf:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll() or 0;
        local maxScroll = self:GetVerticalScrollRange() or 0;
        local step = 48;
        if delta and delta < 0 then self:SetVerticalScroll(math.min(maxScroll, current + step)); else self:SetVerticalScroll(math.max(0, current - step)); end
    end);
    f.ScrollFrame = sf;
    f.Content = content;
    local noResults = content:CreateFontString(nil, "OVERLAY", "GameFontHighlight");
    noResults:SetPoint("TOPLEFT", content, "TOPLEFT", 10, -10);
    noResults:SetWidth(620);
    noResults:SetJustifyH("LEFT");
    noResults:SetTextColor(1, 0.82, 0.20, 1);
    noResults:SetText("No matching options/features found.");
    noResults:Hide();
    f.NoResults = noResults;
    UI.optionScopeNavigator = f;
    addScopeEscFrame();
    layoutScopeNavigator(f);
    f:Show();
end

local function BF_UI_Tooltip(frame, title, body)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
        GameTooltip:AddLine(title or "ButtonForge");
        if body then GameTooltip:AddLine(body, 1, 1, 1, true); end
        if BF_UI_OptionScopeTagsEnabled() then
            local row = BF_UI_GetOptionScopeForTitle(title);
            if row and row.Scope then
                GameTooltip:AddLine(" ");
                GameTooltip:AddLine("Scope: "..BF_UI_NormalizeScopeLabel(row.Scope), 1, 0.35, 0.35, true);
                local scopeDetail = BF_UI_ScopeDetailPrefix(row.Scope); if scopeDetail and row.Detail then scopeDetail = scopeDetail.." "..tostring(row.Detail); elseif row.Detail then scopeDetail = tostring(row.Detail); end if scopeDetail then GameTooltip:AddLine(tostring(scopeDetail), 0.8, 0.8, 0.8, true); end
            end
        end
        GameTooltip:Show();
        if GameTooltip.SetFrameStrata then GameTooltip:SetFrameStrata("TOOLTIP"); end
        if GameTooltip.SetFrameLevel then GameTooltip:SetFrameLevel(9500); end
    end);
    frame:SetScript("OnLeave", function() GameTooltip:Hide(); end);
end

function BF_UI_CatalogTooltip(frame, title, fallbackBody)
    if not frame or not title then return; end
    local row = BF_UI_GetOptionScopeForTitle(title);
    if row then
        BF_UI_Tooltip(frame, title, fallbackBody or row.Detail);
    elseif fallbackBody then
        BF_UI_Tooltip(frame, title, fallbackBody);
    end
end

local function BF_UI_CreateTextSizeControl(parent, label, settingName, x, y)
    -- One row: label, minus, value field, plus. Everything uses the same row top so
    -- the label, buttons, and boxed number read as one aligned control.
    local rowTop = y or 0;
    local labelFS = BF_UI_CreateLabel(parent, label, x, rowTop, "GameFontNormalSmall", 158);
    if labelFS and labelFS.SetHeight then labelFS:SetHeight(22); end
    if labelFS and labelFS.SetJustifyV then labelFS:SetJustifyV("MIDDLE"); end

    local minus = BF_UI_CreateButton(parent, "-", 24, x + 174, rowTop, function()
        if BFUtil and BFUtil.StepButtonTextStyleValue then BFUtil.StepButtonTextStyleValue(settingName, -1); end
        ButtonForge_FullUI_Refresh();
    end);

    local valueBox = CreateFrame("Frame", nil, parent);
    valueBox:SetWidth(48);
    valueBox:SetHeight(22);
    valueBox:SetPoint("LEFT", minus, "RIGHT", 8, 0);
    if valueBox.SetFrameLevel and parent.GetFrameLevel then valueBox:SetFrameLevel((parent:GetFrameLevel() or 0) + 5); end
    valueBox:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    });
    valueBox:SetBackdropColor(0, 0, 0, 0.96);
    valueBox:SetBackdropBorderColor(0.75, 0.75, 0.75, 1);
    local bg = valueBox:CreateTexture(nil, "BACKGROUND");
    bg:SetTexture(0, 0, 0, 0.82);
    bg:SetPoint("TOPLEFT", valueBox, "TOPLEFT", 3, -3);
    bg:SetPoint("BOTTOMRIGHT", valueBox, "BOTTOMRIGHT", -3, 3);

    local value = valueBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
    value:SetPoint("CENTER", valueBox, "CENTER", 0, 1);
    value:SetJustifyH("CENTER");
    value:SetJustifyV("MIDDLE");
    value:SetTextColor(1, 1, 1);

    local plus = BF_UI_CreateButton(parent, "+", 24, x + 284, rowTop, function()
        if BFUtil and BFUtil.StepButtonTextStyleValue then BFUtil.StepButtonTextStyleValue(settingName, 1); end
        ButtonForge_FullUI_Refresh();
    end);
    if plus and plus.ClearAllPoints and plus.SetPoint then
        plus:ClearAllPoints();
        plus:SetPoint("LEFT", valueBox, "RIGHT", 8, 0);
    end

    UI.textStyleValueLabels = UI.textStyleValueLabels or {};
    UI.textStyleValueLabels[settingName] = value;
    return value, minus, plus, valueBox;
end

local function BF_UI_ColorToHex(r, g, b)
    r = math.floor(((tonumber(r) or 0) * 255) + 0.5);
    g = math.floor(((tonumber(g) or 0) * 255) + 0.5);
    b = math.floor(((tonumber(b) or 0) * 255) + 0.5);
    if r < 0 then r = 0 elseif r > 255 then r = 255 end
    if g < 0 then g = 0 elseif g > 255 then g = 255 end
    if b < 0 then b = 0 elseif b > 255 then b = 255 end
    return string.format("%02X%02X%02X", r, g, b);
end

local function BF_UI_OpenTextColorPicker(settingName)
    if not (BFUtil and BFUtil.GetButtonTextColor and BFUtil.SetButtonTextColor and ColorPickerFrame) then return; end
    local r, g, b, a = BFUtil.GetButtonTextColor(settingName);
    r, g, b, a = tonumber(r) or 1, tonumber(g) or 1, tonumber(b) or 1, tonumber(a) or 1;
    local previous = { r = r, g = g, b = b, a = a };
    local function apply()
        local nr, ng, nb = ColorPickerFrame:GetColorRGB();
        local na = 1;
        if OpacitySliderFrame and OpacitySliderFrame.GetValue then na = 1 - (OpacitySliderFrame:GetValue() or 0); end
        BFUtil.SetButtonTextColor(settingName, nr, ng, nb, na, true);
        if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
    end
    ColorPickerFrame.func = apply;
    ColorPickerFrame.opacityFunc = apply;
    ColorPickerFrame.cancelFunc = function()
        BFUtil.SetButtonTextColor(settingName, previous.r, previous.g, previous.b, previous.a, true);
        if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
    end;
    ColorPickerFrame.hasOpacity = true;
    ColorPickerFrame.opacity = 1 - a;
    ColorPickerFrame.previousValues = previous;
    ColorPickerFrame:SetColorRGB(r, g, b);
    ColorPickerFrame:Hide();
    ColorPickerFrame:Show();
end

local function BF_UI_CreateTextColorButton(parent, label, settingName, x, y, tooltip, labelWidth)
    labelWidth = labelWidth or 98;
    local labelFS = BF_UI_CreateLabel(parent, label, x, y, "GameFontNormalSmall", labelWidth);
    if labelFS and labelFS.SetHeight then labelFS:SetHeight(22); end
    if labelFS and labelFS.SetJustifyV then labelFS:SetJustifyV("MIDDLE"); end
    local b = CreateFrame("Button", nil, parent);
    b:SetWidth(24);
    b:SetHeight(22);
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x + labelWidth + 14, y + 2);
    b:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    });
    b:SetBackdropColor(0, 0, 0, 0.9);
    b:SetBackdropBorderColor(0.75, 0.75, 0.75, 1);
    local swatch = b:CreateTexture(nil, "ARTWORK");
    swatch:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -4);
    swatch:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -4, 4);
    swatch:SetTexture(1, 1, 1, 1);
    b.Swatch = swatch;
    b.SettingName = settingName;
    b:SetScript("OnClick", function() BF_UI_OpenTextColorPicker(settingName); end);
    BF_UI_Tooltip(b, label, tooltip or "Click to choose this ButtonForge-owned text color.");
    UI.textColorSwatches = UI.textColorSwatches or {};
    UI.textColorSwatches[settingName] = b;
    return b;
end

local function BF_UI_CreateButtonTextColorSection(page, x, y, width)
    width = width or 660;
    local colorPanel = BF_UI_CreatePanel(page, "Button Text Colors", x or 0, y or 0, width, 404);
    local rowX, swatchLabelWidth = 12, 190;

    BF_UI_CreateLabel(colorPanel, "General text", 12, -32, "GameFontHighlightSmall");
    BF_UI_CreateTextColorButton(colorPanel, "Keybind", "KeybindColor", rowX, -58, "Color used by ButtonForge keybind labels.", swatchLabelWidth);
    BF_UI_CreateTextColorButton(colorPanel, "Count / stack", "CountColor", rowX, -86, "Color used by stack/count text on ButtonForge buttons.", swatchLabelWidth);
    BF_UI_CreateTextColorButton(colorPanel, "Macro name", "MacroColor", rowX, -114, "Color used by ButtonForge macro-name text.", swatchLabelWidth);
    BF_UI_CreateTextColorButton(colorPanel, "Cooldown", "CooldownColor", rowX, -142, "Default ButtonForge cooldown number color when range colors are off.", swatchLabelWidth);

    UI.cbCooldownRangeColors = BF_UI_CreateCheck(colorPanel, "Use cooldown range colors", 8, -178, function(self)
        if BFUtil and BFUtil.SetCooldownRangeColorsEnabled then BFUtil.SetCooldownRangeColorsEnabled(self:GetChecked()); end
        ButtonForge_FullUI_Refresh();
    end);
    BF_UI_Tooltip(UI.cbCooldownRangeColors, "Cooldown range colors", "When enabled, ButtonForge-owned cooldown numbers change color based on time remaining, similar to OmniCC. Normal OmniCC text still uses OmniCC settings.");

    BF_UI_CreateLabel(colorPanel, "Cooldown ranges", 12, -214, "GameFontHighlightSmall");
    BF_UI_CreateTextColorButton(colorPanel, "Soon", "CooldownSoonColor", rowX, -240, "Color for cooldowns that are almost finished.", swatchLabelWidth);
    BF_UI_CreateTextColorButton(colorPanel, "Under 1 min", "CooldownSecondsColor", rowX, -268, "Color for cooldowns under one minute.", swatchLabelWidth);
    BF_UI_CreateTextColorButton(colorPanel, "Minutes", "CooldownMinutesColor", rowX, -296, "Color for cooldowns shown in minutes.", swatchLabelWidth);
    BF_UI_CreateTextColorButton(colorPanel, "Hours", "CooldownHoursColor", rowX, -324, "Color for cooldowns shown in hours.", swatchLabelWidth);
    BF_UI_CreateTextColorButton(colorPanel, "Days", "CooldownDaysColor", rowX, -352, "Color for cooldowns shown in days.", swatchLabelWidth);

    BF_UI_CreateLabel(colorPanel, "These affect BF native numbers and BF tiny-button fallback. DrDamage and normal OmniCC text keep their own addon colors.", 12, -382, "GameFontDisableSmall", width - 32);
    return colorPanel;
end

local function BF_UI_GetTextFontPresetNames()
    if BFUtil and BFUtil.GetTextFontPresetNames then return BFUtil.GetTextFontPresetNames(); end
    return { "Legacy adaptive" };
end

local function BF_UI_GetNumberFontPresetNames()
    if BFUtil and BFUtil.GetNumberFontPresetNames then return BFUtil.GetNumberFontPresetNames(); end
    return { "Default numbers" };
end

local function BF_UI_CreateButtonTextStyleSection(page, x, y, width)
    width = width or 660;
    local textPanel = BF_UI_CreatePanel(page, "Button Text Style", x or 0, y or 0, width, 204);
    BF_UI_CreateTextSizeControl(textPanel, "Keybind text size", "KeybindSize", 12, -34);
    BF_UI_CreateTextSizeControl(textPanel, "Count / stack text size", "CountSize", 12, -66);
    BF_UI_CreateTextSizeControl(textPanel, "Macro name text size", "MacroSize", 336, -34);
    BF_UI_CreateTextSizeControl(textPanel, "Cooldown number size", "CooldownSize", 336, -66);

    local textFontLabel = BF_UI_CreateLabel(textPanel, "Text font", 52, -100, "GameFontNormalSmall", 220);
    if textFontLabel and textFontLabel.SetJustifyH then textFontLabel:SetJustifyH("CENTER"); end
    UI.textFontPresetDrop = BF_UI_CreateDropDown(textPanel, "ButtonForgeTextFontPresetDropDown", 178, 52, -116,
        BF_UI_GetTextFontPresetNames,
        function() return (BFUtil and BFUtil.GetTextFontPreset and BFUtil.GetTextFontPreset()) or "Legacy adaptive"; end,
        function(item) if BFUtil and BFUtil.SetTextFontPreset then BFUtil.SetTextFontPreset(item); end end);
    BF_UI_Tooltip(UI.textFontPresetDrop, "Text font preset", "Chooses the font used by ButtonForge-owned keybind and macro-name text. Legacy adaptive preserves the old small-bar keybind behavior.");

    local numberFontLabel = BF_UI_CreateLabel(textPanel, "Number font", 370, -100, "GameFontNormalSmall", 220);
    if numberFontLabel and numberFontLabel.SetJustifyH then numberFontLabel:SetJustifyH("CENTER"); end
    UI.numberFontPresetDrop = BF_UI_CreateDropDown(textPanel, "ButtonForgeNumberFontPresetDropDown", 178, 370, -116,
        BF_UI_GetNumberFontPresetNames,
        function() return (BFUtil and BFUtil.GetNumberFontPreset and BFUtil.GetNumberFontPreset()) or "Default numbers"; end,
        function(item) if BFUtil and BFUtil.SetNumberFontPreset then BFUtil.SetNumberFontPreset(item); end end);
    BF_UI_Tooltip(UI.numberFontPresetDrop, "Number font preset", "Chooses the font used by ButtonForge-owned count/stack text and native cooldown numbers. Normal OmniCC and DrDamage text keep their own addon settings.");

    UI.cbSharpTextPositioning = BF_UI_CreateCheck(textPanel, "Sharper/pixel-snapped text positioning", 8, -144, function(self)
        if BFUtil and BFUtil.SetSharpTextPositioningEnabled then BFUtil.SetSharpTextPositioningEnabled(self:GetChecked()); end
        ButtonForge_FullUI_Refresh();
    end);
    BF_UI_Tooltip(UI.cbSharpTextPositioning, "Sharper/pixel-snapped text positioning", "Re-anchors ButtonForge-owned keybind/count/macro labels on cleaner whole-pixel positions. This can make small text look crisper on scaled bars. It does not change DrDamage or normal OmniCC text.");
    BF_UI_CreateButton(textPanel, "Reset Text Defaults", 140, 336, -146, function()
        if BFUtil and BFUtil.ResetButtonTextStyle then BFUtil.ResetButtonTextStyle(); end
        ButtonForge_FullUI_Refresh();
    end);
    BF_UI_CreateLabel(textPanel, "Affects ButtonForge-owned bar labels only. DrDamage and normal OmniCC text keep their own addon settings.", 12, -178, "GameFontDisableSmall", width - 32);
    return textPanel;
end

local function BF_UI_CreateNativeCooldownTextSection(page, x, y, width)
    width = width or 660;
    local cdPanel = BF_UI_CreatePanel(page, "Cooldown text", x or 0, y or 0, width, 82);
    UI.cbBFCooldownTextGeneral = BF_UI_CreateCheck(cdPanel, "ButtonForge native cooldown numbers", 10, -30, function(self)
        if BFUtil and BFUtil.SetNativeCooldownTextEnabled then BFUtil.SetNativeCooldownTextEnabled(self:GetChecked()); end
        ButtonForge_FullUI_Refresh();
    end);
    BF_UI_Tooltip(UI.cbBFCooldownTextGeneral, "ButtonForge native cooldown numbers", "Native ButtonForge countdown text for BF buttons. Turning this on automatically turns off Integrations > OmniCC cooldown mode.");
    BF_UI_CreateLabel(cdPanel, "Native BF display option. Turning this on automatically turns off Integrations > OmniCC cooldown mode.", 38, -58, "GameFontDisableSmall", width - 56);
    return cdPanel;
end

local function BF_UI_ShowTab(tab)
    UI.tab = tab or UI.tab or "General";
    for name, page in pairs(UI.pages) do
        if name == UI.tab then page:Show(); else page:Hide(); end
    end
    for name, button in pairs(UI.tabs) do
        if name == UI.tab then button:Disable(); else button:Enable(); end
    end
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end

local function BF_UI_SaveProfileAs(name)
    BF_UI_EnsureGlobals();
    name = BF_UI_Trim(name);
    if name == "" then BF_UI_Print("Profile name is empty.", 1, 0.2, 0.2); return; end
    if Util and Util.SaveProfile then
        Util.SaveProfile(name);
        BF_UI_SetActiveProfile(name);
        if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
    end
end

local function BF_UI_LoadProfile(name, templateOnly)
    BF_UI_EnsureGlobals();
    name = BF_UI_Trim(name);
    if name == "" then BF_UI_Print("Select a profile first.", 1, 0.2, 0.2); return; end
    if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot load profiles during combat.", 1, 0.2, 0.2); return; end
    if not BF_UI_ProfileExists(name) then BF_UI_Print("Profile not found: "..name, 1, 0.2, 0.2); return; end
    if templateOnly and Util and Util.LoadProfileTemplate then
        Util.LoadProfileTemplate(name);
    elseif Util and Util.LoadProfile then
        Util.LoadProfile(name);
    end
    BF_UI_SetActiveProfile(name);
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end

local function BF_UI_RenameProfile(oldName, newName)
    BF_UI_EnsureGlobals();
    oldName = BF_UI_Trim(oldName);
    newName = BF_UI_Trim(newName);
    if oldName == "" or newName == "" then BF_UI_Print("Profile name is empty.", 1, 0.2, 0.2); return; end
    local oldKey = BF_UI_Key(oldName);
    local newKey = BF_UI_Key(newName);
    if not oldKey or not ButtonForgeGlobalProfiles[oldKey] then BF_UI_Print("Profile not found: "..oldName, 1, 0.2, 0.2); return; end
    if newKey ~= oldKey and ButtonForgeGlobalProfiles[newKey] then BF_UI_Print("Profile already exists: "..newName, 1, 0.2, 0.2); return; end
    local activeRaw = ButtonForgeGlobalSettings.ActiveProfileByChar[BF_UI_CharKey()];
    local p = ButtonForgeGlobalProfiles[oldKey];
    ButtonForgeGlobalProfiles[oldKey] = nil;
    p.Name = newName;
    p.Date = date("%c");
    ButtonForgeGlobalProfiles[newKey] = p;
    if activeRaw and BF_UI_Key(activeRaw) == oldKey then ButtonForgeGlobalSettings.ActiveProfileByChar[BF_UI_CharKey()] = newName; end
    UI.selectedProfile = newName;
    BF_UI_Print("Renamed profile "..oldName.." -> "..newName);
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end

local function BF_UI_DeleteProfile(name)
    BF_UI_EnsureGlobals();
    name = BF_UI_Trim(name);
    if name == "" then BF_UI_Print("Select a profile first.", 1, 0.2, 0.2); return; end
    if Util and Util.DeleteProfile then Util.DeleteProfile(name); else ButtonForgeGlobalProfiles[BF_UI_Key(name)] = nil; end
    local activeRaw = ButtonForgeGlobalSettings.ActiveProfileByChar[BF_UI_CharKey()];
    if activeRaw and BF_UI_Key(activeRaw) == BF_UI_Key(name) then ButtonForgeGlobalSettings.ActiveProfileByChar[BF_UI_CharKey()] = nil; end
    if UI.selectedProfile and BF_UI_Key(UI.selectedProfile) == BF_UI_Key(name) then UI.selectedProfile = nil; end
    if UI.copyProfile and BF_UI_Key(UI.copyProfile) == BF_UI_Key(name) then UI.copyProfile = nil; end
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end

local function BF_UI_DuplicateProfile(src, dst)
    BF_UI_EnsureGlobals();
    src = BF_UI_Trim(src);
    dst = BF_UI_Trim(dst);
    if src == "" then BF_UI_Print("Select a source profile first.", 1, 0.2, 0.2); return; end
    if dst == "" then BF_UI_Print("New profile name is empty.", 1, 0.2, 0.2); return; end
    local srcKey = BF_UI_Key(src);
    local dstKey = BF_UI_Key(dst);
    local srcProfile = srcKey and ButtonForgeGlobalProfiles[srcKey];
    if not srcProfile then BF_UI_Print("Profile not found: "..src, 1, 0.2, 0.2); return; end
    if ButtonForgeGlobalProfiles[dstKey] then BF_UI_Print("Profile already exists: "..dst, 1, 0.2, 0.2); return; end
    local copy = BF_UI_DeepCopy(srcProfile);
    copy.Name = dst;
    copy.Date = date("%c");
    copy.Char = UnitName("player");
    copy.Realm = GetRealmName();
    ButtonForgeGlobalProfiles[dstKey] = copy;
    UI.selectedProfile = dst;
    BF_UI_Print("Copied profile "..src.." -> "..dst);
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end

function BF_UI_GetSubProfileNameFromBox()
    local name = UI.subNameBox and BF_UI_Trim(UI.subNameBox:GetText()) or "";
    if name == "" then name = UI.selectedSubProfile or ""; end
    return BF_UI_Trim(name);
end

function BF_UI_SaveSubProfileNow(parentName, subName)
    parentName = BF_UI_Trim(parentName or UI.selectedProfile);
    subName = BF_UI_Trim(subName or "");
    if parentName == "" or not BF_UI_ProfileExists(parentName) then BF_UI_Print("Select a parent profile first.", 1, 0.2, 0.2); return false; end
    if subName == "" then BF_UI_Print("Subprofile name is empty.", 1, 0.2, 0.2); return false; end
    if Util and Util.SaveSubProfile and Util.SaveSubProfile(parentName, subName) then
        UI.selectedProfile = BF_UI_GetProfileDisplayName(parentName) or parentName;
        UI.selectedSubProfile = subName;
        if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
        return true;
    end
    return false;
end

function BF_UI_LoadSubProfileNow(parentName, subName, templateOnly)
    parentName = BF_UI_Trim(parentName or UI.selectedProfile);
    subName = BF_UI_Trim(subName or UI.selectedSubProfile);
    if parentName == "" or not BF_UI_ProfileExists(parentName) then BF_UI_Print("Select a parent profile first.", 1, 0.2, 0.2); return false; end
    if subName == "" or not BF_UI_SubProfileExists(parentName, subName) then BF_UI_Print("Select a subprofile first.", 1, 0.2, 0.2); return false; end
    if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot load profiles during combat.", 1, 0.2, 0.2); return false; end
    if Util and Util.LoadSubProfile and Util.LoadSubProfile(parentName, subName, templateOnly and true or false) then
        UI.selectedProfile = BF_UI_GetProfileDisplayName(parentName) or parentName;
        UI.selectedSubProfile = BF_UI_GetSubProfileDisplayName(parentName, subName) or subName;
        if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
        return true;
    end
    return false;
end

function BF_UI_DeleteSubProfileNow(parentName, subName)
    parentName = BF_UI_Trim(parentName or UI.selectedProfile);
    subName = BF_UI_Trim(subName or UI.selectedSubProfile);
    if parentName == "" or not BF_UI_ProfileExists(parentName) then BF_UI_Print("Select a parent profile first.", 1, 0.2, 0.2); return false; end
    if subName == "" or not BF_UI_SubProfileExists(parentName, subName) then BF_UI_Print("Select a subprofile first.", 1, 0.2, 0.2); return false; end
    if Util and Util.DeleteSubProfile and Util.DeleteSubProfile(parentName, subName) then
        UI.selectedSubProfile = nil;
        if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
        return true;
    end
    return false;
end

function BF_UI_RenameSubProfileNow(parentName, oldSubName, newSubName)
    parentName = BF_UI_Trim(parentName or UI.selectedProfile);
    oldSubName = BF_UI_Trim(oldSubName or UI.selectedSubProfile);
    newSubName = BF_UI_Trim(newSubName or "");
    if parentName == "" or not BF_UI_ProfileExists(parentName) then BF_UI_Print("Select a parent profile first.", 1, 0.2, 0.2); return false; end
    if oldSubName == "" or not BF_UI_SubProfileExists(parentName, oldSubName) then BF_UI_Print("Select a subprofile first.", 1, 0.2, 0.2); return false; end
    if newSubName == "" then BF_UI_Print("New subprofile name is empty.", 1, 0.2, 0.2); return false; end
    if BF_UI_Key(oldSubName) ~= BF_UI_Key(newSubName) and BF_UI_SubProfileExists(parentName, newSubName) then BF_UI_Print("Subprofile already exists under this parent: "..newSubName, 1, 0.2, 0.2); return false; end
    if Util and Util.RenameSubProfile and Util.RenameSubProfile(parentName, oldSubName, newSubName) then
        UI.selectedSubProfile = newSubName;
        if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
        return true;
    end
    return false;
end

function BF_UI_CopySubProfileNow(sourceParent, sourceSub, destParent, destSub, mode)
    sourceParent = BF_UI_Trim(sourceParent or "");
    sourceSub = BF_UI_Trim(sourceSub or "");
    destParent = BF_UI_Trim(destParent or UI.selectedProfile or "");
    destSub = BF_UI_Trim(destSub or "");
    if sourceParent == "" or not BF_UI_ProfileExists(sourceParent) then BF_UI_Print("Select a source profile first.", 1, 0.2, 0.2); return false; end
    if sourceSub == "" or not BF_UI_SubProfileExists(sourceParent, sourceSub) then BF_UI_Print("Select a source subprofile first.", 1, 0.2, 0.2); return false; end
    if destParent == "" or not BF_UI_ProfileExists(destParent) then BF_UI_Print("Select a destination parent profile first.", 1, 0.2, 0.2); return false; end
    if destSub == "" then BF_UI_Print("Destination subprofile name is empty.", 1, 0.2, 0.2); return false; end
    if Util and Util.CopySubProfile and Util.CopySubProfile(sourceParent, sourceSub, destParent, destSub, mode or "Full copy") then
        UI.selectedProfile = BF_UI_GetProfileDisplayName(destParent) or destParent;
        UI.selectedSubProfile = destSub;
        if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
        return true;
    end
    return false;
end

-- Keep the UI's active-profile label in sync when slash commands are used.
if Util and not Util.BFFullUIWrapped then
    Util.BFFullUIWrapped = true;
    if Util.SaveProfile then
        local oldSave = Util.SaveProfile;
        function Util.SaveProfile(profileName, ...)
            oldSave(profileName, ...);
            if BF_UI_ProfileExists(profileName) then BF_UI_SetActiveProfile(profileName); end
            if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
        end
    end
    if Util.LoadProfile then
        local oldLoad = Util.LoadProfile;
        function Util.LoadProfile(profileName, templateOnly, ...)
            local ok = (not InCombatLockdown or not InCombatLockdown()) and BF_UI_ProfileExists(profileName);
            oldLoad(profileName, templateOnly, ...);
            if ok then BF_UI_SetActiveProfile(profileName); end
            if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
        end
    end
    if Util.DeleteProfile then
        local oldDelete = Util.DeleteProfile;
        function Util.DeleteProfile(profileName, ...)
            BF_UI_EnsureGlobals();
            oldDelete(profileName, ...);
            if not BF_UI_ProfileExists(profileName) then
                local activeRaw = ButtonForgeGlobalSettings.ActiveProfileByChar[BF_UI_CharKey()];
                if activeRaw and BF_UI_Key(activeRaw) == BF_UI_Key(profileName) then ButtonForgeGlobalSettings.ActiveProfileByChar[BF_UI_CharKey()] = nil; end
                if UI.selectedProfile and BF_UI_Key(UI.selectedProfile) == BF_UI_Key(profileName) then UI.selectedProfile = nil; end
                if UI.copyProfile and BF_UI_Key(UI.copyProfile) == BF_UI_Key(profileName) then UI.copyProfile = nil; end
            end
            if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
        end
    end
end

local function BF_UI_RegisterPopups()
    if UI.popupsRegistered then return; end
    UI.popupsRegistered = true;

    StaticPopupDialogs["BUTTONFORGE_PROFILE_CREATE"] = {
        text = "Save current ButtonForge layout as:", button1 = "Save", button2 = "Cancel", hasEditBox = true,
        OnAccept = function(self) BF_UI_SaveProfileAs(self.editBox:GetText()); end,
        OnShow = function(self) self.editBox:SetText(""); self.editBox:SetFocus(); end,
        EditBoxOnEnterPressed = function(self) self:GetParent().button1:Click(); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_PROFILE_RENAME"] = {
        text = "Rename selected ButtonForge profile to:", button1 = "Rename", button2 = "Cancel", hasEditBox = true,
        OnAccept = function(self) BF_UI_RenameProfile(UI.selectedProfile, self.editBox:GetText()); end,
        OnShow = function(self) self.editBox:SetText(UI.selectedProfile or ""); self.editBox:HighlightText(); self.editBox:SetFocus(); end,
        EditBoxOnEnterPressed = function(self) self:GetParent().button1:Click(); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_PROFILE_SAVE_OVERWRITE"] = {
        text = "Overwrite this profile with your current ButtonForge layout?", button1 = "Overwrite", button2 = "Cancel",
        OnAccept = function() BF_UI_SaveProfileAs(UI.selectedProfile); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_PROFILE_LOAD_CONFIRM"] = {
        text = "Load this profile now? Your current unsaved layout will be replaced.", button1 = "Load", button2 = "Cancel",
        OnAccept = function() BF_UI_LoadProfile(UI.selectedProfile, false); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_PROFILE_LOAD_TEMPLATE_CONFIRM"] = {
        text = "Load this profile as a template now? Your current layout/settings will be replaced, but existing button contents are preserved where possible.", button1 = "Load Template", button2 = "Cancel",
        OnAccept = function() BF_UI_LoadProfile(UI.selectedProfile, true); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_PROFILE_DELETE_CONFIRM"] = {
        text = "Delete the selected ButtonForge profile?", button1 = "Delete", button2 = "Cancel",
        OnAccept = function() BF_UI_DeleteProfile(UI.selectedProfile); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_PROFILE_DUPLICATE"] = {
        text = "Copy source profile to new profile name:", button1 = "Copy", button2 = "Cancel", hasEditBox = true,
        OnAccept = function(self) BF_UI_DuplicateProfile(UI.copyProfile or UI.selectedProfile, self.editBox:GetText()); end,
        OnShow = function(self) self.editBox:SetText(""); self.editBox:SetFocus(); end,
        EditBoxOnEnterPressed = function(self) self:GetParent().button1:Click(); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };

    local function BF_UI_SetPopupText(self, text)
        local t = self and self.GetName and _G[self:GetName().."Text"];
        if t and t.SetText then t:SetText(text); end
    end
    StaticPopupDialogs["BUTTONFORGE_SUBPROFILE_SAVE_OVERWRITE"] = {
        text = "Overwrite selected subprofile?", button1 = "Overwrite", button2 = "Cancel",
        OnAccept = function() BF_UI_SaveSubProfileNow(UI.selectedProfile, BF_UI_GetSubProfileNameFromBox()); end,
        OnShow = function(self) BF_UI_SetPopupText(self, "Overwrite subprofile '"..tostring(BF_UI_GetSubProfileNameFromBox()).."' under profile '"..tostring(UI.selectedProfile or "").."'?"); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_SUBPROFILE_LOAD_CONFIRM"] = {
        text = "Load selected subprofile?", button1 = "Load", button2 = "Cancel",
        OnAccept = function() BF_UI_LoadSubProfileNow(UI.selectedProfile, UI.selectedSubProfile, false); end,
        OnShow = function(self) BF_UI_SetPopupText(self, "Load subprofile '"..tostring(UI.selectedSubProfile or "").."' from profile '"..tostring(UI.selectedProfile or "").."'? This will replace the current live ButtonForge setup."); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_SUBPROFILE_LOAD_TEMPLATE_CONFIRM"] = {
        text = "Load selected subprofile as template?", button1 = "Load Template", button2 = "Cancel",
        OnAccept = function() BF_UI_LoadSubProfileNow(UI.selectedProfile, UI.selectedSubProfile, true); end,
        OnShow = function(self) BF_UI_SetPopupText(self, "Load subprofile '"..tostring(UI.selectedSubProfile or "").."' from profile '"..tostring(UI.selectedProfile or "").."' as a template? Current layout/settings will be replaced, but existing button contents are preserved where possible."); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_SUBPROFILE_DELETE_CONFIRM"] = {
        text = "Delete selected subprofile?", button1 = "Delete", button2 = "Cancel",
        OnAccept = function() BF_UI_DeleteSubProfileNow(UI.selectedProfile, UI.selectedSubProfile); end,
        OnShow = function(self) BF_UI_SetPopupText(self, "Delete subprofile '"..tostring(UI.selectedSubProfile or "").."' under profile '"..tostring(UI.selectedProfile or "").."'? This cannot be undone unless you have a backup."); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_SUBPROFILE_RENAME_CONFIRM"] = {
        text = "Rename selected subprofile?", button1 = "Rename", button2 = "Cancel",
        OnAccept = function() BF_UI_RenameSubProfileNow(UI.selectedProfile, UI.selectedSubProfile, BF_UI_GetSubProfileNameFromBox()); end,
        OnShow = function(self) BF_UI_SetPopupText(self, "Rename subprofile '"..tostring(UI.selectedSubProfile or "").."' under profile '"..tostring(UI.selectedProfile or "").."' to '"..tostring(BF_UI_GetSubProfileNameFromBox()).."'?"); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_SUBPROFILE_COPY_CONFIRM"] = {
        text = "Copy selected subprofile?", button1 = "Copy", button2 = "Cancel",
        OnAccept = function() BF_UI_CopySubProfileNow(UI.pendingCopySourceProfile, UI.pendingCopySourceSubProfile, UI.pendingCopyDestProfile, UI.pendingCopyDestSubProfile, UI.pendingCopyMode); end,
        OnShow = function(self)
            BF_UI_SetPopupText(self, "Copy "..tostring(UI.pendingCopySourceProfile or "").." > "..tostring(UI.pendingCopySourceSubProfile or "").." into "..tostring(UI.pendingCopyDestProfile or "").." > "..tostring(UI.pendingCopyDestSubProfile or "").." using mode '"..tostring(UI.pendingCopyMode or "Full copy").."'? This may overwrite destination data depending on the mode.");
        end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };

    StaticPopupDialogs["BUTTONFORGE_BFMACRO_DELETE_CONFIRM"] = {
        text = "Delete selected ButtonForge macro? Assigned buttons keep their last saved macro text fallback until changed.", button1 = "Delete", button2 = "Cancel",
        OnAccept = function() BF_UI_DeleteSelectedBFMacro(); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_DUALSPEC_RESET_BUTTONS"] = {
        text = "Reset spec-specific button snapshots for the selected bar? Current live buttons stay as they are, but stored Spec 1 / Spec 2 button snapshots are deleted and the bar returns to Shared buttons.", button1 = "Reset Buttons", button2 = "Cancel",
        OnAccept = function() BF_UI_ResetSelectedSpecButtonsNow(); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_DUALSPEC_RESET_LAYOUT"] = {
        text = "Reset spec-specific layout snapshots for the selected bar? Current live layout stays as it is, but stored Spec 1 / Spec 2 layout snapshots are deleted and the bar returns to Shared layout.", button1 = "Reset Layout", button2 = "Cancel",
        OnAccept = function() BF_UI_ResetSelectedSpecLayoutNow(); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_DUALSPEC_VIS_SHARED"] = {
        text = "Make all ButtonForge bars visible in both specs? This only clears Hide Spec 1 / Hide Spec 2. It does not delete per-spec button or layout snapshots.", button1 = "Make Visible", button2 = "Cancel",
        OnAccept = function() BF_UI_ClearAllSpecVisibilityNow(); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_BAR_CREATE"] = {
        text = "Create new ButtonForge bar named:", button1 = "Create", button2 = "Cancel", hasEditBox = true,
        OnAccept = function(self) local name = BF_UI_Trim(self.editBox:GetText()); if name ~= "" then BF_UI_Exec("-createbar "..BF_UI_Quote(name)); UI.selectedBar = name; end end,
        OnShow = function(self) self.editBox:SetText("Extra"..tostring((Util and Util.ActiveBars and #(Util.ActiveBars) or 0) + 1)); self.editBox:HighlightText(); self.editBox:SetFocus(); end,
        EditBoxOnEnterPressed = function(self) self:GetParent().button1:Click(); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_BAR_RENAME"] = {
        text = "Rename selected ButtonForge bar to:", button1 = "Rename", button2 = "Cancel", hasEditBox = true,
        OnAccept = function(self) local name = BF_UI_Trim(self.editBox:GetText()); if name ~= "" and UI.selectedBar then BF_UI_Exec("-bar "..BF_UI_Quote(UI.selectedBar).." -rename "..BF_UI_Quote(name)); UI.selectedBar = name; end end,
        OnShow = function(self) self.editBox:SetText(UI.selectedBar or ""); self.editBox:HighlightText(); self.editBox:SetFocus(); end,
        EditBoxOnEnterPressed = function(self) self:GetParent().button1:Click(); end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
    StaticPopupDialogs["BUTTONFORGE_BAR_DESTROY"] = {
        text = "Destroy the selected ButtonForge bar?", button1 = "Destroy", button2 = "Cancel",
        OnAccept = function() if UI.selectedBar then BF_UI_Exec("-destroybar "..BF_UI_Quote(UI.selectedBar)); UI.selectedBar = nil; end end,
        timeout = 0, whileDead = true, hideOnEscape = true,
    };
end

local function BF_UI_IsTemplateMode()
    local currentMode = (UI.tab == "Tools" and UI.toolMode) or UI.transferMode or "Full bar";
    local mode = string.lower(tostring(currentMode));
    return mode == "template only" or mode == "template only + keybinds" or
           mode == "template" or mode == "layout only" or mode == "layout";
end

local function BF_UI_TransferIncludesKeybinds()
    local mode = string.lower(tostring(UI.transferMode or ""));
    return mode == "full bar + keybinds" or mode == "template only + keybinds";
end

local function BF_UI_TransferDestName(defaultName)
    local name = UI.transferDestBox and BF_UI_Trim(UI.transferDestBox:GetText()) or "";
    if name == "" then name = defaultName or ""; end
    return name;
end

local function BF_UI_ImportProfileBar()
    BF_UI_SelectTransferDefaults();
    if not UI.transferProfile or not BF_UI_ProfileExists(UI.transferProfile) then BF_UI_Print("Select a source profile first.", 1, 0.2, 0.2); return; end
    if not UI.transferProfileBar then BF_UI_Print("Select a source bar from that profile first.", 1, 0.2, 0.2); return; end
    if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot import bars during combat.", 1, 0.2, 0.2); return; end
    local dest = BF_UI_TransferDestName(UI.transferProfileBar);
    if Util and Util.ImportBarFromProfile then
        if Util.ImportBarFromProfile(UI.transferProfile, UI.transferProfileBar, dest, BF_UI_IsTemplateMode(), BF_UI_TransferIncludesKeybinds(), UI.transferCenterCopy and true or false) then
            UI.selectedBar = dest;
            UI.transferCurrentBar = dest;
            if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
        end
    else
        BF_UI_Print("Bar import helper is not loaded yet.", 1, 0.2, 0.2);
    end
end

local function BF_UI_ExportProfileBar()
    BF_UI_SelectTransferDefaults();
    if not UI.transferProfile or not BF_UI_ProfileExists(UI.transferProfile) then BF_UI_Print("Select a target profile first.", 1, 0.2, 0.2); return; end
    local src = UI.transferCurrentBar or UI.selectedBar;
    if not src or not BF_UI_FindBar(src) then BF_UI_Print("Select a current ButtonForge bar first.", 1, 0.2, 0.2); return; end
    local dest = BF_UI_TransferDestName(src);
    if Util and Util.ExportBarToProfile then
        if Util.ExportBarToProfile(UI.transferProfile, src, dest, BF_UI_IsTemplateMode(), BF_UI_TransferIncludesKeybinds()) then
            UI.transferProfileBar = dest;
            if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
        end
    else
        BF_UI_Print("Bar export helper is not loaded yet.", 1, 0.2, 0.2);
    end
end

local function BF_UI_BuildTransfer(page)
    BF_UI_CreateLabel(page, "Bar Import / Export", 0, 0, "GameFontNormalLarge");
    BF_UI_CreateLabel(page, "Copy one specific bar between saved profiles and your current layout.", 0, -24, "GameFontHighlightSmall", 650);

    local sourcePanel = BF_UI_CreatePanel(page, "Import from saved profile", 0, -58, 700, 150);
    BF_UI_CreateLabel(sourcePanel, "Source profile", 12, -30, "GameFontNormalSmall");
    UI.transferProfileDrop = BF_UI_CreateDropDown(sourcePanel, "ButtonForgeFullUITransferProfileDropDown", 190, -4, -48,
        BF_UI_GetProfileNames,
        function() BF_UI_SelectTransferDefaults(); return UI.transferProfile; end,
        function(item) UI.transferProfile = item; UI.transferProfileBar = nil; end);
    BF_UI_CreateLabel(sourcePanel, "Source bar", 230, -30, "GameFontNormalSmall");
    UI.transferProfileBarDrop = BF_UI_CreateDropDown(sourcePanel, "ButtonForgeFullUITransferProfileBarDropDown", 180, 214, -48,
        function() return BF_UI_GetProfileBarNames(UI.transferProfile); end,
        function() BF_UI_SelectTransferDefaults(); return UI.transferProfileBar; end,
        function(item) UI.transferProfileBar = item; if UI.transferDestBox and BF_UI_Trim(UI.transferDestBox:GetText()) == "" then BF_UI_SetEditText(UI.transferDestBox, item); end end);
    BF_UI_CreateLabel(sourcePanel, "Copy mode", 448, -30, "GameFontNormalSmall");
    UI.transferModeDrop = BF_UI_CreateDropDown(sourcePanel, "ButtonForgeFullUITransferModeDropDown", 210, 432, -48,
        function() return {"Full bar", "Full bar + keybinds", "Template only", "Template only + keybinds"}; end,
        function() return UI.transferMode or "Full bar"; end,
        function(item) UI.transferMode = item; end);
    BF_UI_CreateLabel(sourcePanel, "Destination bar name in current layout", 12, -90, "GameFontNormalSmall");
    UI.transferDestBox = BF_UI_CreateEditBox(sourcePanel, 260, 12, -108, false);
    BF_UI_CreateButton(sourcePanel, "Import to Current", 130, 292, -108, BF_UI_ImportProfileBar);
    UI.cbTransferCenterCopy = BF_UI_CreateCheck(sourcePanel, "Center imported copy", 438, -92, function(self) UI.transferCenterCopy = self:GetChecked() and true or false; end);
    BF_UI_Tooltip(UI.cbTransferCenterCopy, "Center imported copy", "Ignores the copied bar's saved/source position and places it near screen center. Use the + keybinds copy modes when you also want source keybinds.");

    local exportPanel = BF_UI_CreatePanel(page, "Export current bar to saved profile", 0, -226, 700, 120);
    BF_UI_CreateLabel(exportPanel, "Current bar", 12, -30, "GameFontNormalSmall");
    UI.transferCurrentBarDrop = BF_UI_CreateDropDown(exportPanel, "ButtonForgeFullUITransferCurrentBarDropDown", 190, -4, -48,
        BF_UI_GetBarNames,
        function() BF_UI_SelectTransferDefaults(); return UI.transferCurrentBar or UI.selectedBar; end,
        function(item) UI.transferCurrentBar = item; if UI.transferDestBox and BF_UI_Trim(UI.transferDestBox:GetText()) == "" then BF_UI_SetEditText(UI.transferDestBox, item); end end);
    BF_UI_CreateButton(exportPanel, "Export to Profile", 130, 230, -48, BF_UI_ExportProfileBar);
    BF_UI_CreateLabel(exportPanel, "Uses the same profile, destination name, and copy mode above. Target profile must already exist.", 12, -84, "GameFontDisableSmall", 650);

    UI.cbAutoBackupRisky = BF_UI_CreateCheck(page, "Auto-create restore point before transfer/import/duplicate", 0, -354, function(self) BF_UI_SetAutoBackupEnabled(self:GetChecked()); end);

    BF_UI_CreateLabel(page, "Slash equivalents:", 0, -390, "GameFontNormal");
    local t = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall");
    t:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -414);
    t:SetWidth(700);
    t:SetJustifyH("LEFT");
    t:SetText("/bufo -importbarfromprofile Balance -sourcebar Mount -destbar Mount -mode fullkeybinds\n"..
        "/bufo -importbarfromprofile Balance -sourcebar Mount -destbar MountTemplate -mode templatekeybinds\n"..
        "/bufo -exportbartoprofile Balance -sourcebar Extra1 -destbar Moonkin -mode full -keybinds on");
end

local function BF_UI_GetMinimapComboChoices()
    -- v1.70.011: show the full modifier/mouse list here too, matching Macro Manager quick combo dropdowns.
    if BFUtil and BFUtil.MinimapGetAllClickComboChoices then return BFUtil.MinimapGetAllClickComboChoices(); end
    if BFUtil and BFUtil.MinimapGetClickComboChoices then return BFUtil.MinimapGetClickComboChoices(); end
    return {"LeftButton", "RightButton", "MiddleButton", "Button4", "Button5", "SHIFT-LeftButton", "CTRL-LeftButton", "ALT-LeftButton", "CTRL-SHIFT-LeftButton", "CTRL-ALT-LeftButton", "SHIFT-ALT-LeftButton", "CTRL-SHIFT-ALT-LeftButton"};
end
local function BF_UI_GetMinimapDragComboChoices()
    local choices = BF_UI_GetMinimapComboChoices();
    local current = UI.minimapDragCombo or "LeftButton";
    for i = 1, #choices do if choices[i] == current then return choices; end end
    table.insert(choices, current);
    return choices;
end
local function BF_UI_ComboForMouseButton(button)
    if BFUtil and BFUtil.MinimapCaptureCombo then return BFUtil.MinimapCaptureCombo(button); end
    local combo = "";
    if IsControlKeyDown and IsControlKeyDown() then combo = combo.."CTRL-"; end
    if IsShiftKeyDown and IsShiftKeyDown() then combo = combo.."SHIFT-"; end
    if IsAltKeyDown and IsAltKeyDown() then combo = combo.."ALT-"; end
    return combo..tostring(button or "LeftButton");
end
local function BF_UI_GetMinimapActionChoices()
    if BFUtil and BFUtil.MinimapGetActionChoices then return BFUtil.MinimapGetActionChoices(); end
    return {"Toggle edit mode", "Open GUI", "Toggle GUI", "Open Macros tab", "Open Macro Manager", "Open Vehicle Probe", "Open Vehicle Cockpit"};
end
local function BF_UI_GetMinimapSummaryText()
    if BFUtil and BFUtil.MinimapGetAssignmentsText then return BFUtil.MinimapGetAssignmentsText(); end
    return "LeftButton: Toggle edit mode\nRightButton: Open GUI";
end
local function BF_UI_MinimapSetEnabled(v)
    if BFUtil and BFUtil.MinimapSetEnabled then BFUtil.MinimapSetEnabled(v); end
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end
local function BF_UI_MinimapSetLocked(v)
    if BFUtil and BFUtil.MinimapSetLocked then BFUtil.MinimapSetLocked(v); end
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end
local function BF_UI_MinimapSetAssignment()
    UI.minimapCombo = UI.minimapCombo or "LeftButton";
    UI.minimapAction = UI.minimapAction or "Toggle edit mode";
    if BFUtil and BFUtil.MinimapSetAssignment then BFUtil.MinimapSetAssignment(UI.minimapCombo, UI.minimapAction); end
    UI.minimapActionPending = false;
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end
local function BF_UI_MinimapCaptureAssignment(button)
    UI.minimapCombo = BF_UI_ComboForMouseButton(button);
    UI.minimapActionPending = false;
    if BFUtil and BFUtil.MinimapGetAssignment then UI.minimapAction = BFUtil.MinimapGetAssignment(UI.minimapCombo) or UI.minimapAction or "Toggle edit mode"; end
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end
local function BF_UI_MinimapSetDragCombo(combo)
    UI.minimapDragCombo = combo or UI.minimapDragCombo or "LeftButton";
    if BFUtil and BFUtil.MinimapSetDragCombo then BFUtil.MinimapSetDragCombo(UI.minimapDragCombo); end
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end
local function BF_UI_MinimapCaptureDragCombo(button)
    UI.minimapDragCombo = BF_UI_ComboForMouseButton(button);
    BF_UI_MinimapSetDragCombo(UI.minimapDragCombo);
end
local function BF_UI_MinimapRemoveAssignment()
    UI.minimapCombo = UI.minimapCombo or "LeftButton";
    UI.minimapActionPending = false;
    if BFUtil and BFUtil.MinimapRemoveAssignment then BFUtil.MinimapRemoveAssignment(UI.minimapCombo); end
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end
local function BF_UI_MinimapResetDefaults()
    if BFUtil and BFUtil.MinimapResetDefaults then BFUtil.MinimapResetDefaults(); end
    UI.minimapCombo = "LeftButton";
    UI.minimapAction = "Toggle edit mode";
    UI.minimapActionPending = false;
    UI.minimapDragCombo = "LeftButton";
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end
local function BF_UI_MinimapResetPosition()
    if BFUtil and BFUtil.MinimapResetPosition then BFUtil.MinimapResetPosition(); end
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end

local function BF_UI_BuildGeneral(page)
    BF_UI_CreateLabel(page, "General", 0, 0, "GameFontNormalLarge");
    BF_UI_CreateLabel(page, "Fast access to the original toolbar plus account-wide helper actions.", 0, -24, "GameFontHighlightSmall", 520);

    BF_UI_CreateLabel(page, "Toolbar and diagnostics", 0, -54, "GameFontNormal");
    BF_UI_CreateButton(page, "Show Toolbar", 112, 0, -78, function() if BFConfigureLayer then BFConfigureLayer:Show(); end end);
    BF_UI_CreateButton(page, "Hide Toolbar", 112, 120, -78, function() if BFConfigureLayer then BFConfigureLayer:Hide(); end end);
    BF_UI_CreateButton(page, "List Bars", 90, 240, -78, function() BF_UI_Exec("-list"); end);
    BF_UI_CreateButton(page, "Slash Help", 90, 338, -78, function() BF_UI_Exec("-help"); end);
    local vehicleProbeBtn = BF_UI_CreateButton(page, "Vehicle Probe", 124, 436, -78, function()
        if ButtonForge_OpenVehiclePossessProbe then ButtonForge_OpenVehiclePossessProbe(); else BF_UI_Print("Vehicle / Possess Probe is not loaded yet.", 1, 0.2, 0.2); end
    end);
    BF_UI_Tooltip(vehicleProbeBtn, "Vehicle / Possess Probe", "Opens the safe probe-only scanner for vehicle, possess, bonus-bar, and boss cockpit resources. It reads live client state and does not hide or replace Blizzard vehicle art.");
    local vehicleCockpitBtn = BF_UI_CreateButton(page, "Vehicle Cockpit", 124, 568, -78, function()
        if ButtonForge_OpenVehicleCockpitPreview then ButtonForge_OpenVehicleCockpitPreview(); elseif ButtonForge_OpenVehiclePossessProbe then ButtonForge_OpenVehiclePossessProbe(); else BF_UI_Print("Vehicle Cockpit preview is not loaded yet.", 1, 0.2, 0.2); end
    end);
    BF_UI_Tooltip(vehicleCockpitBtn, "Vehicle Cockpit Preview", "Opens a lightweight display-only vehicle cockpit preview. It shows vehicle name, HP, optional resource, exit status, and action-source counts without replacing Blizzard/Bartender UI.");

    local resourcePanel = BF_UI_CreatePanel(page, "Vehicle Resource Widget", 0, -118, 760, 184);
    BF_UI_CreateLabel(resourcePanel, "Read-only HP/resource display. It never creates action bars, binds keys, changes BonusBarA, or hides Blizzard/Bartender UI.", 12, -32, "GameFontHighlightSmall", 720);

    local vehicleResourceStatusLine = BF_UI_CreateLabel(resourcePanel, "", 12, -54, "GameFontDisableSmall", 728);
    local vehicleResourceLockBtn, vehicleResourceVehiclesBtn, vehicleResourceControlsBtn, vehicleResourceAutoHideBtn, vehicleResourceOpacityBtn, vehicleResourceFooterBtn;
    local function BF_UI_RefreshVehicleResourceSection()
        local info = nil;
        if ButtonForge_VehicleResourceWidgetInfo then info = ButtonForge_VehicleResourceWidgetInfo(); end
        if info then
            local preview = info.preview and "Preview" or "No preview";
            local visible = info.visible and "Visible" or "Hidden";
            local locked = info.locked and "Locked" or "Unlocked";
            local v = info.showVehicles and "V:on" or "V:off";
            local c = info.showControls and "C:on" or "C:off";
            local ah = info.autoHide and "AH:on" or "AH:off";
            local scalePct = math.floor(((tonumber(info.scale) or 1) * 100) + 0.5).."%";
            local opacity = tostring(info.opacityLabel or "Normal");
            local footer = info.footerVisible and "Footer:on" or "Footer:off";
            vehicleResourceStatusLine:SetText("Status: "..tostring(info.mode or "full").." | "..visible.." | "..locked.." | "..preview.." | "..tostring(info.state or "inactive").." | "..v.." "..c.." "..ah.." | Scale "..scalePct.." | "..opacity.." | "..footer);
            if vehicleResourceLockBtn then vehicleResourceLockBtn:SetText(info.locked and "Unlock Widget" or "Lock Widget"); end
            if vehicleResourceVehiclesBtn then vehicleResourceVehiclesBtn:SetText(info.showVehicles and "Vehicles: On" or "Vehicles: Off"); end
            if vehicleResourceControlsBtn then vehicleResourceControlsBtn:SetText(info.showControls and "Controls: On" or "Controls: Off"); end
            if vehicleResourceAutoHideBtn then vehicleResourceAutoHideBtn:SetText(info.autoHide and "Auto-hide: On" or "Auto-hide: Off"); end
            if vehicleResourceOpacityBtn then vehicleResourceOpacityBtn:SetText("Opacity: "..opacity); end
            if vehicleResourceFooterBtn then vehicleResourceFooterBtn:SetText(info.footerVisible and "Footer: On" or "Footer: Off"); end
        else
            vehicleResourceStatusLine:SetText("Vehicle Resource widget module is not loaded.");
            if vehicleResourceLockBtn then vehicleResourceLockBtn:SetText("Lock Widget"); end
            if vehicleResourceVehiclesBtn then vehicleResourceVehiclesBtn:SetText("Vehicles: On"); end
            if vehicleResourceControlsBtn then vehicleResourceControlsBtn:SetText("Controls: On"); end
            if vehicleResourceAutoHideBtn then vehicleResourceAutoHideBtn:SetText("Auto-hide: On"); end
            if vehicleResourceOpacityBtn then vehicleResourceOpacityBtn:SetText("Opacity: Normal"); end
            if vehicleResourceFooterBtn then vehicleResourceFooterBtn:SetText("Footer: On"); end
        end
    end

    BF_UI_CreateLabel(resourcePanel, "Preview", 12, -84, "GameFontNormalSmall");
    local vehicleResourceBtn = BF_UI_CreateButton(resourcePanel, "Show", 78, 82, -78, function()
        if ButtonForge_OpenVehicleResourceWidget then ButtonForge_OpenVehicleResourceWidget(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceBtn, "Show Resource Preview", "Shows the read-only vehicle/control resource widget preview. Inactive preview uses a clean sample instead of debug n/a text.");
    local vehicleResourceHideBtn = BF_UI_CreateButton(resourcePanel, "Hide", 78, 166, -78, function()
        if ButtonForge_HideVehicleResourceWidget then ButtonForge_HideVehicleResourceWidget(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceHideBtn, "Hide Resource Preview", "Leaves preview mode. The widget will still appear automatically when a real vehicle/control state is detected if enabled.");

    BF_UI_CreateLabel(resourcePanel, "Mode", 286, -84, "GameFontNormalSmall");
    local vehicleResourceCompactBtn = BF_UI_CreateButton(resourcePanel, "Compact", 82, 334, -78, function()
        if ButtonForge_VehicleResourceWidgetCompact then ButtonForge_VehicleResourceWidgetCompact(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceCompactBtn, "Compact Vehicle Resource", "Switches the read-only widget to compact mode.");
    local vehicleResourceFullBtn = BF_UI_CreateButton(resourcePanel, "Full", 66, 422, -78, function()
        if ButtonForge_VehicleResourceWidgetFull then ButtonForge_VehicleResourceWidgetFull(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceFullBtn, "Full Vehicle Resource", "Switches the read-only widget to full mode.");

    BF_UI_CreateLabel(resourcePanel, "Scale", 510, -84, "GameFontNormalSmall");
    local vehicleResourceSmallerBtn = BF_UI_CreateButton(resourcePanel, "-", 40, 560, -78, function()
        if ButtonForge_VehicleResourceWidgetScaleDown then ButtonForge_VehicleResourceWidgetScaleDown(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceSmallerBtn, "Smaller Resource Widget", "Reduces the read-only resource widget scale by 10%. Does not affect bars or keybinds.");
    local vehicleResourceResetScaleBtn = BF_UI_CreateButton(resourcePanel, "100%", 56, 606, -78, function()
        if ButtonForge_VehicleResourceWidgetResetScale then ButtonForge_VehicleResourceWidgetResetScale(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceResetScaleBtn, "Reset Resource Widget Scale", "Sets the read-only resource widget scale back to 100% without moving it.");
    local vehicleResourceBiggerBtn = BF_UI_CreateButton(resourcePanel, "+", 40, 668, -78, function()
        if ButtonForge_VehicleResourceWidgetScaleUp then ButtonForge_VehicleResourceWidgetScaleUp(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceBiggerBtn, "Bigger Resource Widget", "Increases the read-only resource widget scale by 10%. Does not affect bars or keybinds.");

    BF_UI_CreateLabel(resourcePanel, "Widget", 12, -118, "GameFontNormalSmall");
    vehicleResourceLockBtn = BF_UI_CreateButton(resourcePanel, "Lock Widget", 116, 82, -112, function()
        if ButtonForge_VehicleResourceWidgetToggleLock then ButtonForge_VehicleResourceWidgetToggleLock(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceLockBtn, "Lock or Unlock Resource Widget", "State-aware button. When unlocked, the read-only vehicle resource widget can be dragged; when locked, it stays in place and its border is dimmed.");
    local vehicleResourceResetBtn = BF_UI_CreateButton(resourcePanel, "Reset Position", 112, 206, -112, function()
        if ButtonForge_VehicleResourceWidgetReset then ButtonForge_VehicleResourceWidgetReset(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceResetBtn, "Reset Widget Position", "Moves the read-only vehicle resource widget back to its default position without changing scale.");
    local vehicleResourceStatusBtn = BF_UI_CreateButton(resourcePanel, "Print Status", 98, 326, -112, function()
        if ButtonForge_VehicleResourceWidgetStatus then ButtonForge_VehicleResourceWidgetStatus(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceStatusBtn, "Vehicle Resource Status", "Prints enabled, preview, visible, locked, mode, scale, opacity, position, and current vehicle/control detection state.");

    BF_UI_CreateLabel(resourcePanel, "Look", 454, -118, "GameFontNormalSmall");
    vehicleResourceOpacityBtn = BF_UI_CreateButton(resourcePanel, "Opacity: Normal", 120, 502, -112, function()
        if ButtonForge_VehicleResourceWidgetCycleOpacity then ButtonForge_VehicleResourceWidgetCycleOpacity(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceOpacityBtn, "Resource Widget Opacity", "Cycles the widget background opacity: Normal -> High -> Low. Text and bars stay readable.");
    vehicleResourceFooterBtn = BF_UI_CreateButton(resourcePanel, "Footer: On", 96, 632, -112, function()
        if ButtonForge_VehicleResourceWidgetToggleFooter then ButtonForge_VehicleResourceWidgetToggleFooter(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceFooterBtn, "Footer Visibility", "Toggles the small state/footer line in full mode. Compact mode always hides the footer.");

    BF_UI_CreateLabel(resourcePanel, "Behavior", 12, -150, "GameFontNormalSmall");
    vehicleResourceVehiclesBtn = BF_UI_CreateButton(resourcePanel, "Vehicles: On", 112, 82, -144, function()
        if ButtonForge_VehicleResourceWidgetToggleVehicles then ButtonForge_VehicleResourceWidgetToggleVehicles(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceVehiclesBtn, "Show in Vehicles", "When enabled, the read-only widget appears automatically for real vehicle states. Does not touch action buttons or keybinds.");
    vehicleResourceControlsBtn = BF_UI_CreateButton(resourcePanel, "Controls: On", 112, 202, -144, function()
        if ButtonForge_VehicleResourceWidgetToggleControls then ButtonForge_VehicleResourceWidgetToggleControls(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceControlsBtn, "Show in Control States", "When enabled, the read-only widget appears for known control states such as Eyes of the Beast and Mind Control.");
    vehicleResourceAutoHideBtn = BF_UI_CreateButton(resourcePanel, "Auto-hide: On", 124, 322, -144, function()
        if ButtonForge_VehicleResourceWidgetToggleAutoHide then ButtonForge_VehicleResourceWidgetToggleAutoHide(); else BF_UI_Print("Vehicle Resource widget is not loaded yet.", 1, 0.2, 0.2); end
        BF_UI_RefreshVehicleResourceSection();
    end);
    BF_UI_Tooltip(vehicleResourceAutoHideBtn, "Auto-hide After Vehicle/Control", "When enabled, the widget hides automatically after the active vehicle/control state ends. If disabled, the last active resource display stays visible until hidden manually.");
    BF_UI_RefreshVehicleResourceSection();

    BF_UI_CreateLabel(page, "Apply to all bars:", 0, -350, "GameFontNormal");
    BF_UI_CreateButton(page, "Lock Buttons", 104, 0, -376, function()
        local names = BF_UI_GetBarNames(); for i = 1, #names do BF_UI_Exec("-bar "..BF_UI_Quote(names[i]).." -lockbuttons on"); end
    end);
    BF_UI_CreateButton(page, "Unlock Buttons", 112, 112, -376, function()
        local names = BF_UI_GetBarNames(); for i = 1, #names do BF_UI_Exec("-bar "..BF_UI_Quote(names[i]).." -lockbuttons off"); end
    end);
    BF_UI_CreateButton(page, "Show Empty", 100, 232, -376, function()
        local names = BF_UI_GetBarNames(); for i = 1, #names do BF_UI_Exec("-bar "..BF_UI_Quote(names[i]).." -emptybuttons on"); end
    end);
    BF_UI_CreateButton(page, "Hide Empty", 100, 340, -376, function()
        local names = BF_UI_GetBarNames(); for i = 1, #names do BF_UI_Exec("-bar "..BF_UI_Quote(names[i]).." -emptybuttons off"); end
    end);

    BF_UI_CreateButton(page, "Macro Text On", 112, 0, -406, function()
        local names = BF_UI_GetBarNames(); for i = 1, #names do BF_UI_Exec("-bar "..BF_UI_Quote(names[i]).." -macrotext on"); end
    end);
    BF_UI_CreateButton(page, "Macro Text Off", 112, 120, -406, function()
        local names = BF_UI_GetBarNames(); for i = 1, #names do BF_UI_Exec("-bar "..BF_UI_Quote(names[i]).." -macrotext off"); end
    end);
    BF_UI_CreateButton(page, "Key Text On", 100, 240, -406, function()
        local names = BF_UI_GetBarNames(); for i = 1, #names do BF_UI_Exec("-bar "..BF_UI_Quote(names[i]).." -keybindtext on"); end
    end);
    BF_UI_CreateButton(page, "Key Text Off", 100, 348, -406, function()
        local names = BF_UI_GetBarNames(); for i = 1, #names do BF_UI_Exec("-bar "..BF_UI_Quote(names[i]).." -keybindtext off"); end
    end);

    UI.cbCastOnKeyDown = BF_UI_CreateCheck(page, "Cast ButtonForge keybinds on key down", 0, -422, function(self)
        if BFUtil and BFUtil.SetCastOnKeyDown then BFUtil.SetCastOnKeyDown(self:GetChecked()); end
        ButtonForge_FullUI_Refresh();
    end);
    BF_UI_CreateLabel(page, "ButtonForge-only Snowfall-style activation. Blizzard/Bartender bars are untouched.", 28, -446, "GameFontDisableSmall", 560);

    UI.cbCtrlShiftLockedDragEdit = BF_UI_CreateCheck(page, "CTRL+SHIFT drag edits locked buttons", 0, -472, function(self)
        if BFUtil and BFUtil.SetCtrlShiftLockedDragEdit then BFUtil.SetCtrlShiftLockedDragEdit(self:GetChecked()); end
        ButtonForge_FullUI_Refresh();
    end);
    BF_UI_CreateLabel(page, "Locked bars stay in place. Hold CTRL+SHIFT to move, replace, or clear button contents outside combat.", 28, -496, "GameFontDisableSmall", 560);

    UI.cbEscClosesGUI = BF_UI_CreateCheck(page, "ESC closes ButtonForge GUI", 0, -526, function(self)
        BF_UI_SetEscapeClosesGUIEnabled(self:GetChecked());
        ButtonForge_FullUI_Refresh();
    end);
    BF_UI_Tooltip(UI.cbEscClosesGUI, "ESC closes ButtonForge GUI", "Off by default. When enabled, pressing ESC closes the standalone ButtonForge options window like a normal Blizzard popup.");
    BF_UI_CreateLabel(page, "Off by default. Adds the standalone ButtonForge window to the normal ESC-close stack.", 28, -550, "GameFontDisableSmall", 560);

    UI.cbOptionScopeTags = BF_UI_CreateCheck(page, "Show option scope tags in existing tooltips", 0, -576, function(self)
        BF_UI_SetOptionScopeTagsEnabled(self:GetChecked());
        ButtonForge_FullUI_Refresh();
    end);
    BF_UI_Tooltip(UI.cbOptionScopeTags, "Option scope tooltip tags", "Disabled by default. When enabled, existing ButtonForge option tooltips add a red Scope line showing whether the option is global/account-wide, saved in profiles/subprofiles, or per-bar. It does not create new hover tooltips on controls that did not already have one.");
    local scopeMapBtn = BF_UI_CreateRedButton(page, "Scope Map", 112, 462, -574, BF_UI_OpenOptionScopeNavigator);
    BF_UI_Tooltip(scopeMapBtn, "Option Scope Map navigator", "Opens a searchable helper window that lists ButtonForge options and whether each one is global, per-bar, profile/subprofile-saved, or only an import/session helper.");
    BF_UI_CreateLabel(page, "Tooltip tags are informational only. The red Scope Map opens a searchable navigator for all cataloged options.", 28, -600, "GameFontDisableSmall", 680);

    local mmPanel = BF_UI_CreatePanel(page, "Minimap button", 0, -646, 760, 396);
    UI.cbMinimapButtonShown = BF_UI_CreateCheck(mmPanel, "Show minimap button", 12, -30, function(self) BF_UI_MinimapSetEnabled(self:GetChecked()); end);
    UI.cbMinimapButtonLocked = BF_UI_CreateCheck(mmPanel, "Lock minimap button position", 220, -30, function(self) BF_UI_MinimapSetLocked(self:GetChecked()); end);
    BF_UI_CreateButton(mmPanel, "Reset Position", 112, 500, -28, BF_UI_MinimapResetPosition);
    BF_UI_CreateButton(mmPanel, "Reset Defaults", 112, 620, -28, BF_UI_MinimapResetDefaults);

    BF_UI_CreateLabel(mmPanel, "Drag combo", 12, -78, "GameFontNormalSmall");
    UI.minimapDragComboDrop = BF_UI_CreateDropDown(mmPanel, "ButtonForgeFullUIMinimapDragComboDropDown", 190, 0, -96,
        BF_UI_GetMinimapDragComboChoices,
        function() return UI.minimapDragCombo or "LeftButton"; end,
        function(item) BF_UI_MinimapSetDragCombo(item); end);
    local captureDrag = BF_UI_CreateButton(mmPanel, "Capture Drag", 116, 236, -96, function(self, button) BF_UI_MinimapCaptureDragCombo(button); end);
    captureDrag:RegisterForClicks("AnyUp");
    BF_UI_Tooltip(captureDrag, "Capture Drag", "Click this button with the exact mouse/modifier combo you want to use for moving the minimap icon. Example: hold CTRL and left-click this button to set CTRL+Left Click as the drag combo. This is not a save button; the click itself is the captured combo.");
    BF_UI_CreateLabel(mmPanel, "Locked still disables dragging completely.", 378, -100, "GameFontDisableSmall", 340);

    BF_UI_CreateLabel(mmPanel, "Click combo", 12, -132, "GameFontNormalSmall");
    UI.minimapComboDrop = BF_UI_CreateDropDown(mmPanel, "ButtonForgeFullUIMinimapComboDropDown", 190, 0, -150,
        BF_UI_GetMinimapComboChoices,
        function() return UI.minimapCombo or "LeftButton"; end,
        function(item) UI.minimapCombo = item; UI.minimapActionPending = false; if BFUtil and BFUtil.MinimapGetAssignment then UI.minimapAction = BFUtil.MinimapGetAssignment(item) or UI.minimapAction or "Toggle edit mode"; end; ButtonForge_FullUI_Refresh(); end);
    local captureCombo = BF_UI_CreateButton(mmPanel, "Capture Combo", 122, 236, -150, function(self, button) BF_UI_MinimapCaptureAssignment(button); end);
    captureCombo:RegisterForClicks("AnyUp");
    BF_UI_Tooltip(captureCombo, "Capture Combo", "Click this button with the exact mouse/modifier combo you want to assign an action to. Example: ALT+Middle Click this button, then choose an action and press Add / Update. This is not a save button; the click itself selects the combo.");
    BF_UI_CreateLabel(mmPanel, "Action", 386, -132, "GameFontNormalSmall");
    UI.minimapActionDrop = BF_UI_CreateDropDown(mmPanel, "ButtonForgeFullUIMinimapActionDropDown", 156, 374, -150,
        BF_UI_GetMinimapActionChoices,
        function() return UI.minimapAction or "Toggle edit mode"; end,
        function(item) UI.minimapAction = item; UI.minimapActionPending = true; return false; end);
    BF_UI_CreateButton(mmPanel, "Add / Update", 92, 590, -150, BF_UI_MinimapSetAssignment);
    BF_UI_CreateButton(mmPanel, "Remove", 64, 688, -150, BF_UI_MinimapRemoveAssignment);

    local assignedPanel = BF_UI_CreatePanel(mmPanel, "Assigned click actions shown in tooltip", 12, -196, 628, 116);
    UI.minimapAssignmentsText = BF_UI_CreateLabel(assignedPanel, "", 12, -32, "GameFontHighlightSmall", 590);
    BF_UI_CreateLabel(mmPanel, "Defaults: Left Click toggles edit mode; Right Click opens the GUI. Capture buttons accept modified mouse clicks, such as CTRL+Left Click or ALT+Middle Click.", 12, -372, "GameFontDisableSmall", 720);
    BF_UI_CreateLabel(mmPanel, "The tooltip only lists assigned combos. Actions that affect bars still respect combat lockdown.", 12, -356, "GameFontDisableSmall", 720);

    BF_UI_CreateLabel(page, "Tip: use the Bars tab for bar layout, text style, cooldown text, lock, empty-button, and visibility settings.", 0, -1014, "GameFontDisableSmall", 640);

    local missingPanel = BF_UI_CreatePanel(page, "Missing action tooltips", 0, -1060, 760, 130);
    BF_UI_CreateLabel(missingPanel, "Show saved details when an assigned action is unavailable. The bar's Tooltips option must be enabled.", 12, -26, "GameFontDisableSmall", 724);
    UI.missingTooltipChecks = {};
    local categories = {
        {"spells", "Player spells"}, {"petAbilities", "Pet abilities"}, {"mounts", "Mounts"},
        {"items", "Items"}, {"macros", "Macros"}, {"equipmentSets", "Equipment sets"},
        {"companions", "Companion pets"},
    };
    for i, entry in ipairs(categories) do
        local category, label = entry[1], entry[2];
        local x, y = 12 + ((i - 1) % 3) * 244, -48 - math.floor((i - 1) / 3) * 25;
        UI.missingTooltipChecks[category] = BF_UI_CreateCheck(missingPanel, label, x, y, function(self)
            local _, settings = BF_UI_EnsureGlobals();
            if type(settings.MissingActionTooltips) ~= "table" then settings.MissingActionTooltips = {}; end
            settings.MissingActionTooltips[category] = self:GetChecked() and true or false;
        end);
    end
end

local function BF_UI_GetCompatABSProfiles()
    if BFUtil and BFUtil.GetActionBarSaverProfileNames then return BFUtil.GetActionBarSaverProfileNames(); end
    return {};
end

local function BF_UI_GetCompatKBPProfiles()
    if BFUtil and BFUtil.GetKeyBindingsProfilerProfileNames then return BFUtil.GetKeyBindingsProfilerProfileNames(); end
    return {};
end

local function BF_UI_GetCompatABSBarChoices()
    if BFUtil and BFUtil.GetActionBarSaverBarChoices then return BFUtil.GetActionBarSaverBarChoices(); end
    return { "Action Bar 1 (1-12)", "All standard bars" };
end

local function BF_UI_SelectCompatibilityDefaults()
    local absProfiles = BF_UI_GetCompatABSProfiles();
    if (not UI.compatABSProfile or UI.compatABSProfile == "") and absProfiles[1] then UI.compatABSProfile = absProfiles[1]; end
    local kbpProfiles = BF_UI_GetCompatKBPProfiles();
    if (not UI.compatKBPProfile or UI.compatKBPProfile == "") and kbpProfiles[1] then UI.compatKBPProfile = kbpProfiles[1]; end
    if not UI.compatABSBar then UI.compatABSBar = "Action Bar 1 (1-12)"; end
    if not UI.compatKBPSourceBar then UI.compatKBPSourceBar = UI.compatABSBar or "Action Bar 1 (1-12)"; end
    BF_UI_SelectFirstBarIfNeeded();
end

local function BF_UI_CompatibilityStatusText()
    local dd = (DrDamage and type(DrDamage.CheckAction) == "function") and "loaded" or "not loaded";
    local occ = (BFUtil and BFUtil.IsOmniCCAvailable and BFUtil.IsOmniCCAvailable()) and "loaded" or "not loaded";
    local abs = (BFUtil and BFUtil.IsActionBarSaverAvailable and BFUtil.IsActionBarSaverAvailable()) and "loaded / DB found" or "not loaded";
    local kbp = (BFUtil and BFUtil.IsKeyBindingsProfilerAvailable and BFUtil.IsKeyBindingsProfilerAvailable()) and "loaded / DB found" or "not loaded";
    return "DrDamage: "..dd.."\nOmniCC: "..occ.."\nActionBarSaver: "..abs.."\nKeyBindingsProfiler: "..kbp;
end

local function BF_UI_ImportABSCompatibility()
    BF_UI_SelectCompatibilityDefaults();
    local dest = UI.compatDestBox and BF_UI_Trim(UI.compatDestBox:GetText()) or "";
    if BFUtil and BFUtil.ImportActionBarSaverProfileToButtonForge then
        BFUtil.ImportActionBarSaverProfileToButtonForge(UI.compatABSProfile, UI.compatABSBar, dest, UI.compatUseKBPKeys and true or false, UI.compatKBPProfile, UI.compatCenterABS and true or false);
        ButtonForge_FullUI_Refresh();
    end
end

local function BF_UI_ApplyKBPCompatibility()
    BF_UI_SelectCompatibilityDefaults();
    BF_UI_SelectFirstBarIfNeeded();
    if BFUtil and BFUtil.ApplyKeyBindingsProfilerProfileToButtonForgeBar then
        BFUtil.ApplyKeyBindingsProfilerProfileToButtonForgeBar(UI.compatKBPProfile, UI.compatKBPSourceBar or UI.compatABSBar, UI.selectedBar);
        ButtonForge_FullUI_Refresh();
    end
end

local function BF_UI_BuildCompatibility(page)
    BF_UI_CreateLabel(page, "Integrations", 0, 0, "GameFontNormalLarge");
    BF_UI_CreateLabel(page, "Optional integrations for external addons. ButtonForge reads them; it does not modify their files.", 0, -24, "GameFontHighlightSmall", 700);

    local statusPanel = BF_UI_CreatePanel(page, "Detected addons", 0, -58, 700, 108);
    UI.compatStatusText = BF_UI_CreateLabel(statusPanel, "", 12, -28, "GameFontHighlightSmall", 360);
    BF_UI_CreateButton(statusPanel, "Refresh", 90, 420, -30, function() ButtonForge_FullUI_Refresh(); end);
    BF_UI_CreateButton(statusPanel, "Print Status", 100, 520, -30, function() if BFUtil and BFUtil.PrintCompatibilityStatus then BFUtil.PrintCompatibilityStatus(); end end);

    local ddPanel = BF_UI_CreatePanel(page, "DrDamage", 0, -182, 700, 92);
    UI.cbDrDamageText = BF_UI_CreateCheck(ddPanel, "Show DrDamage text on ButtonForge spell buttons", 10, -30, function(self)
        if BFUtil and BFUtil.SetDrDamageIntegrationEnabled then BFUtil.SetDrDamageIntegrationEnabled(self:GetChecked()); end
        ButtonForge_FullUI_Refresh();
    end);
    BF_UI_CreateLabel(ddPanel, "Requires DrDamage. BF sends spell buttons to DrDamage; DrDamage owns calculations/font settings.", 38, -58, "GameFontDisableSmall", 620);

    local cdPanel = BF_UI_CreatePanel(page, "Cooldown Text", 0, -290, 700, 128);
    UI.cbOmniCCCooldownText = BF_UI_CreateCheck(cdPanel, "Let OmniCC handle ButtonForge cooldown numbers", 10, -30, function(self)
        if BFUtil and BFUtil.SetOmniCCCooldownTextEnabled then BFUtil.SetOmniCCCooldownTextEnabled(self:GetChecked()); end
        ButtonForge_FullUI_Refresh();
    end);
    BF_UI_Tooltip(UI.cbOmniCCCooldownText, "OmniCC cooldown numbers", "External OmniCC owns normal-sized BF cooldown numbers. If OmniCC would hide text on a tiny BF button, ButtonForge may draw fallback text for that tiny button only. Turning this on automatically turns off Bars > BF native cooldown numbers.");
    UI.cbHideDrDamageCooldownText = BF_UI_CreateCheck(cdPanel, "Hide DrDamage text while cooldown number is active", 10, -58, function(self)
        if BFUtil and BFUtil.SetHideDrDamageDuringCooldownTextEnabled then BFUtil.SetHideDrDamageDuringCooldownTextEnabled(self:GetChecked()); end
        ButtonForge_FullUI_Refresh();
    end);
    BF_UI_Tooltip(UI.cbHideDrDamageCooldownText, "Hide DrDamage during cooldown text", "When a ButtonForge or OmniCC cooldown number is active on a BF button, temporarily hides DrDamage text on that same button to prevent overlap.");
    UI.cbOmniCCFallbackStyle = BF_UI_CreateCheck(cdPanel, "OmniCC-like style for BF tiny-button fallback", 10, -86, function(self)
        if BFUtil and BFUtil.SetOmniCCFallbackStyleEnabled then BFUtil.SetOmniCCFallbackStyleEnabled(self:GetChecked()); end
        ButtonForge_FullUI_Refresh();
    end);
    BF_UI_Tooltip(UI.cbOmniCCFallbackStyle, "OmniCC-like fallback style", "Only affects ButtonForge's fallback countdown text on tiny buttons while OmniCC mode is enabled. If OmniCC is loaded, BF follows OmniCC font, color, scale, and time-format settings. If OmniCC is missing, BF uses OmniCC 3.0.4 default styling.");

    local absPanel = BF_UI_CreatePanel(page, "ActionBarSaver import", 0, -452, 700, 178);
    BF_UI_CreateLabel(absPanel, "ABS profile", 12, -30, "GameFontNormalSmall");
    UI.compatABSDrop = BF_UI_CreateDropDown(absPanel, "ButtonForgeCompatABSDropDown", 220, -4, -48,
        BF_UI_GetCompatABSProfiles,
        function() BF_UI_SelectCompatibilityDefaults(); return UI.compatABSProfile; end,
        function(item) UI.compatABSProfile = item; end);
    BF_UI_CreateLabel(absPanel, "Source bar", 260, -30, "GameFontNormalSmall");
    UI.compatABSBarDrop = BF_UI_CreateDropDown(absPanel, "ButtonForgeCompatABSBarDropDown", 190, 244, -48,
        BF_UI_GetCompatABSBarChoices,
        function() BF_UI_SelectCompatibilityDefaults(); return UI.compatABSBar; end,
        function(item) UI.compatABSBar = item; end);
    BF_UI_CreateLabel(absPanel, "Destination BF bar / prefix", 482, -30, "GameFontNormalSmall");
    UI.compatDestBox = BF_UI_CreateEditBox(absPanel, 170, 482, -48, false);

    UI.cbCompatUseKBP = BF_UI_CreateCheck(absPanel, "Apply KBP keys while importing", 10, -92, function(self) UI.compatUseKBPKeys = self:GetChecked() and true or false; end);
    UI.cbCompatCenterABS = BF_UI_CreateCheck(absPanel, "Center new imported bar(s)", 260, -92, function(self) UI.compatCenterABS = self:GetChecked() and true or false; end);
    BF_UI_CreateButton(absPanel, "Import ABS", 110, 482, -92, BF_UI_ImportABSCompatibility);
    BF_UI_CreateLabel(absPanel, "Single-bar import keeps an existing destination bar's layout. All standard bars uses the destination text as a prefix.", 12, -132, "GameFontDisableSmall", 650);

    local kbpPanel = BF_UI_CreatePanel(page, "KeyBindingsProfiler", 0, -664, 700, 186);
    BF_UI_CreateLabel(kbpPanel, "KBP profile", 12, -30, "GameFontNormalSmall");
    UI.compatKBPDrop = BF_UI_CreateDropDown(kbpPanel, "ButtonForgeCompatKBPDropDown", 220, -4, -48,
        BF_UI_GetCompatKBPProfiles,
        function() BF_UI_SelectCompatibilityDefaults(); return UI.compatKBPProfile; end,
        function(item) UI.compatKBPProfile = item; end);
    BF_UI_CreateLabel(kbpPanel, "Source bar", 260, -30, "GameFontNormalSmall");
    UI.compatKBPSourceBarDrop = BF_UI_CreateDropDown(kbpPanel, "ButtonForgeCompatKBPSourceBarDropDown", 190, 244, -48,
        BF_UI_GetCompatABSBarChoices,
        function() BF_UI_SelectCompatibilityDefaults(); return UI.compatKBPSourceBar or UI.compatABSBar or "Action Bar 1 (1-12)"; end,
        function(item) UI.compatKBPSourceBar = item; end);
    BF_UI_CreateLabel(kbpPanel, "Destination BF bar", 482, -30, "GameFontNormalSmall");
    UI.compatKBPDestBarDrop = BF_UI_CreateDropDown(kbpPanel, "ButtonForgeCompatKBPDestBarDropDown", 170, 466, -48,
        BF_UI_GetBarNames,
        function() BF_UI_SelectFirstBarIfNeeded(); return UI.selectedBar; end,
        function(item) UI.selectedBar = item; UI.dualSpecBar = item; end);
    BF_UI_CreateButton(kbpPanel, "Apply Keys to Destination BF Bar", 220, 12, -94, BF_UI_ApplyKBPCompatibility);
    BF_UI_CreateLabel(kbpPanel, "Source bar chooses the Blizzard bar inside the KBP profile. Destination BF bar is synced with the Bars tab selector.", 248, -98, "GameFontDisableSmall", 420);
    BF_UI_CreateLabel(kbpPanel, "This sets keybinds only; it does not change spells, items, macros, layout, or button contents.", 12, -138, "GameFontDisableSmall", 650);
end

local function BF_UI_BuildProfiles(page)
    BF_UI_CreateLabel(page, "Profiles", 0, 0, "GameFontNormalLarge");
    BF_UI_CreateLabel(page, "Selected profile:", 0, -30, "GameFontNormal");
    UI.profileDrop = BF_UI_CreateDropDown(page, "ButtonForgeFullUIProfileDropDown", 220, -16, -50,
        BF_UI_GetProfileNames,
        function() BF_UI_SelectFirstProfileIfNeeded(); return UI.selectedProfile; end,
        function(item) UI.selectedProfile = item; UI.selectedSubProfile = nil; ButtonForge_FullUI_Refresh(); end);

    local createProfileBtn = BF_UI_CreateButton(page, "Create from Current", 128, 0, -92, function() StaticPopup_Show("BUTTONFORGE_PROFILE_CREATE"); end);
    BF_UI_CatalogTooltip(createProfileBtn, "Create from Current");
    local saveProfileBtn = BF_UI_CreateButton(page, "Save Current", 100, 136, -92, function()
        if not UI.selectedProfile or not BF_UI_ProfileExists(UI.selectedProfile) then StaticPopup_Show("BUTTONFORGE_PROFILE_CREATE"); else StaticPopup_Show("BUTTONFORGE_PROFILE_SAVE_OVERWRITE"); end
    end);
    BF_UI_CatalogTooltip(saveProfileBtn, "Save Current profile");
    local loadProfileBtn = BF_UI_CreateButton(page, "Load Selected", 104, 244, -92, function()
        if not UI.selectedProfile or not BF_UI_ProfileExists(UI.selectedProfile) then BF_UI_Print("Select a profile first.", 1, 0.2, 0.2); return; end
        if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot load profiles during combat.", 1, 0.2, 0.2); return; end
        StaticPopup_Show("BUTTONFORGE_PROFILE_LOAD_CONFIRM");
    end);
    BF_UI_CatalogTooltip(loadProfileBtn, "Load Selected");
    local loadProfileTemplateBtn = BF_UI_CreateButton(page, "Load Template", 104, 356, -92, function()
        if not UI.selectedProfile or not BF_UI_ProfileExists(UI.selectedProfile) then BF_UI_Print("Select a profile first.", 1, 0.2, 0.2); return; end
        if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot load profiles during combat.", 1, 0.2, 0.2); return; end
        StaticPopup_Show("BUTTONFORGE_PROFILE_LOAD_TEMPLATE_CONFIRM");
    end);
    BF_UI_CatalogTooltip(loadProfileTemplateBtn, "Load Template");

    local renameProfileBtn = BF_UI_CreateButton(page, "Rename", 76, 0, -122, function()
        if not UI.selectedProfile or not BF_UI_ProfileExists(UI.selectedProfile) then BF_UI_Print("Select a profile first.", 1, 0.2, 0.2); return; end
        StaticPopup_Show("BUTTONFORGE_PROFILE_RENAME");
    end);
    BF_UI_CatalogTooltip(renameProfileBtn, "Rename profile");
    local deleteProfileBtn = BF_UI_CreateButton(page, "Delete", 76, 84, -122, function()
        if not UI.selectedProfile or not BF_UI_ProfileExists(UI.selectedProfile) then BF_UI_Print("Select a profile first.", 1, 0.2, 0.2); return; end
        StaticPopup_Show("BUTTONFORGE_PROFILE_DELETE_CONFIRM");
    end);
    BF_UI_CatalogTooltip(deleteProfileBtn, "Delete profile");
    local listProfileBtn = BF_UI_CreateButton(page, "List Profiles", 100, 168, -122, function() BF_UI_Exec("-listprofiles"); end);
    BF_UI_CatalogTooltip(listProfileBtn, "List Profiles", "Prints saved profile names to chat.");

    BF_UI_CreateLabel(page, "Copy from profile:", 0, -166, "GameFontNormal");
    UI.copyDrop = BF_UI_CreateDropDown(page, "ButtonForgeFullUICopyProfileDropDown", 220, -16, -186,
        BF_UI_GetProfileNames,
        function() return UI.copyProfile; end,
        function(item) UI.copyProfile = item; end);
    local copyToNewProfileBtn = BF_UI_CreateButton(page, "Copy to New Profile", 140, 0, -228, function()
        if not UI.copyProfile and UI.selectedProfile then UI.copyProfile = UI.selectedProfile; end
        if not UI.copyProfile or not BF_UI_ProfileExists(UI.copyProfile) then BF_UI_Print("Select a source profile first.", 1, 0.2, 0.2); return; end
        StaticPopup_Show("BUTTONFORGE_PROFILE_DUPLICATE");
    end);
    BF_UI_CatalogTooltip(copyToNewProfileBtn, "Copy to New Profile");

    UI.activeText = BF_UI_CreateLabel(page, "", 0, -270, "GameFontHighlightSmall", 640);
    UI.detailText = BF_UI_CreateLabel(page, "", 0, -292, "GameFontDisableSmall", 640);
    BF_UI_CreateLabel(page, "Profiles include bars, buttons, gap, text settings, alpha, visibility, and stance-page overlay bars. Load/save outside combat.", 0, -322, "GameFontDisableSmall", 680);

    local subPanel = BF_UI_CreatePanel(page, "Subprofiles", 0, -362, 700, 252);
    UI.subParentText = BF_UI_CreateLabel(subPanel, "Parent profile: ", 12, -30, "GameFontHighlightSmall", 660);
    BF_UI_CreateLabel(subPanel, "Subprofile", 12, -62, "GameFontNormalSmall");
    UI.subProfileDrop = BF_UI_CreateDropDown(subPanel, "ButtonForgeFullUISubProfileDropDown", 220, -4, -82,
        function() return BF_UI_GetSubProfileNames(UI.selectedProfile); end,
        function() BF_UI_SelectFirstSubProfileIfNeeded(); return UI.selectedSubProfile; end,
        function(item) UI.selectedSubProfile = item; BF_UI_SetEditText(UI.subNameBox, item or ""); end);
    BF_UI_CreateLabel(subPanel, "Subprofile name", 272, -62, "GameFontNormalSmall");
    UI.subNameBox = BF_UI_CreateEditBox(subPanel, 210, 272, -82, false);
    local saveSubBtn = BF_UI_CreateButton(subPanel, "Save as Subprofile", 138, 12, -124, function()
        local parent = UI.selectedProfile;
        local name = BF_UI_GetSubProfileNameFromBox();
        if not parent or not BF_UI_ProfileExists(parent) then BF_UI_Print("Select a parent profile first.", 1, 0.2, 0.2); return; end
        if name == "" then BF_UI_Print("Subprofile name is empty.", 1, 0.2, 0.2); return; end
        if BF_UI_SubProfileExists(parent, name) then StaticPopup_Show("BUTTONFORGE_SUBPROFILE_SAVE_OVERWRITE"); else BF_UI_SaveSubProfileNow(parent, name); end
    end);
    BF_UI_CatalogTooltip(saveSubBtn, "Save as Subprofile");
    BF_UI_Tooltip(UI.subNameBox, "Subprofile name", "Subprofiles are independent snapshots/forks under the selected parent profile. They are not mirrors and do not auto-sync.");
    local loadSub = BF_UI_CreateButton(subPanel, "Load Subprofile", 118, 160, -124, function()
        if not UI.selectedSubProfile or not BF_UI_SubProfileExists(UI.selectedProfile, UI.selectedSubProfile) then BF_UI_Print("Select a subprofile first.", 1, 0.2, 0.2); return; end
        if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot load profiles during combat.", 1, 0.2, 0.2); return; end
        StaticPopup_Show("BUTTONFORGE_SUBPROFILE_LOAD_CONFIRM");
    end);
    BF_UI_Tooltip(loadSub, "Load Subprofile", "Applies this saved subprofile snapshot to the live ButtonForge setup. It does not link it to the parent profile.");
    local loadTemplate = BF_UI_CreateButton(subPanel, "Load as Template", 124, 288, -124, function()
        if not UI.selectedSubProfile or not BF_UI_SubProfileExists(UI.selectedProfile, UI.selectedSubProfile) then BF_UI_Print("Select a subprofile first.", 1, 0.2, 0.2); return; end
        if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot load profiles during combat.", 1, 0.2, 0.2); return; end
        StaticPopup_Show("BUTTONFORGE_SUBPROFILE_LOAD_TEMPLATE_CONFIRM");
    end);
    BF_UI_Tooltip(loadTemplate, "Load Subprofile as Template", "Loads layout/settings from the subprofile using the existing template behavior. Sibling subprofiles are not imported or synced.");
    local renameSubBtn = BF_UI_CreateButton(subPanel, "Rename Subprofile", 132, 12, -162, function()
        local name = BF_UI_GetSubProfileNameFromBox();
        if not UI.selectedSubProfile or not BF_UI_SubProfileExists(UI.selectedProfile, UI.selectedSubProfile) then BF_UI_Print("Select a subprofile first.", 1, 0.2, 0.2); return; end
        if name == "" then BF_UI_Print("New subprofile name is empty.", 1, 0.2, 0.2); return; end
        if BF_UI_Key(name) == BF_UI_Key(UI.selectedSubProfile) then BF_UI_Print("Subprofile already has that name.", 1, 0.5, 0.2); return; end
        if BF_UI_SubProfileExists(UI.selectedProfile, name) then BF_UI_Print("Subprofile already exists under this parent: "..name, 1, 0.2, 0.2); return; end
        StaticPopup_Show("BUTTONFORGE_SUBPROFILE_RENAME_CONFIRM");
    end);
    BF_UI_CatalogTooltip(renameSubBtn, "Rename Subprofile");
    local deleteSubBtn = BF_UI_CreateButton(subPanel, "Delete Subprofile", 126, 154, -162, function()
        if not UI.selectedSubProfile or not BF_UI_SubProfileExists(UI.selectedProfile, UI.selectedSubProfile) then BF_UI_Print("Select a subprofile first.", 1, 0.2, 0.2); return; end
        StaticPopup_Show("BUTTONFORGE_SUBPROFILE_DELETE_CONFIRM");
    end);
    BF_UI_CatalogTooltip(deleteSubBtn, "Delete Subprofile");
    UI.subDetailText = BF_UI_CreateLabel(subPanel, "", 12, -202, "GameFontDisableSmall", 660);
    UI.activeSetupDetailText = BF_UI_CreateLabel(subPanel, "", 12, -226, "GameFontHighlightSmall", 660);

    local copySubPanel = BF_UI_CreatePanel(page, "Copy from subprofile", 0, -632, 700, 224);
    BF_UI_CreateLabel(copySubPanel, "Source profile", 12, -32, "GameFontNormalSmall");
    UI.subCopyProfileDrop = BF_UI_CreateDropDown(copySubPanel, "ButtonForgeFullUISubCopyProfileDropDown", 220, -4, -52,
        BF_UI_GetProfileNames,
        function() if not UI.subCopyProfile or not BF_UI_ProfileExists(UI.subCopyProfile) then UI.subCopyProfile = UI.selectedProfile; end; return UI.subCopyProfile; end,
        function(item) UI.subCopyProfile = item; UI.subCopySubProfile = nil; ButtonForge_FullUI_Refresh(); end);
    BF_UI_CreateLabel(copySubPanel, "Source subprofile", 272, -32, "GameFontNormalSmall");
    UI.subCopySubDrop = BF_UI_CreateDropDown(copySubPanel, "ButtonForgeFullUISubCopySubDropDown", 220, 256, -52,
        function() return BF_UI_GetSubProfileNames(UI.subCopyProfile or UI.selectedProfile); end,
        function() BF_UI_SelectFirstCopySubProfileIfNeeded(); return UI.subCopySubProfile; end,
        function(item) UI.subCopySubProfile = item; end);
    BF_UI_CreateLabel(copySubPanel, "Copy mode", 12, -96, "GameFontNormalSmall");
    UI.subCopyModeDrop = BF_UI_CreateDropDown(copySubPanel, "ButtonForgeFullUISubCopyModeDropDown", 190, -4, -116,
        BF_UI_GetSubProfileCopyModes,
        function() return BF_UI_SelectSubProfileCopyModeIfNeeded(); end,
        function(item) UI.subCopyMode = item; ButtonForge_FullUI_Refresh(); end);
    BF_UI_CatalogTooltip(UI.subCopyModeDrop, "Subprofile copy mode");
    UI.subCopyDestText = BF_UI_CreateLabel(copySubPanel, "Destination: ", 220, -104, "GameFontHighlightSmall", 460);
    local copyBtn = BF_UI_CreateButton(copySubPanel, "Copy From Selected Subprofile", 220, 12, -156, function()
        BF_UI_SelectFirstCopySubProfileIfNeeded();
        local srcProfile = UI.subCopyProfile;
        local srcSub = UI.subCopySubProfile;
        local dstProfile = UI.selectedProfile;
        local dstSub = BF_UI_GetSubProfileNameFromBox();
        if dstSub == "" then dstSub = UI.selectedSubProfile or ""; end
        if not srcProfile or not BF_UI_ProfileExists(srcProfile) then BF_UI_Print("Select a source profile first.", 1, 0.2, 0.2); return; end
        if not srcSub or not BF_UI_SubProfileExists(srcProfile, srcSub) then BF_UI_Print("Select a source subprofile first.", 1, 0.2, 0.2); return; end
        if not dstProfile or not BF_UI_ProfileExists(dstProfile) then BF_UI_Print("Select a destination parent profile first.", 1, 0.2, 0.2); return; end
        if dstSub == "" then BF_UI_Print("Destination subprofile name is empty. Select one or type a name in Subprofile name.", 1, 0.2, 0.2); return; end
        UI.pendingCopySourceProfile = srcProfile;
        UI.pendingCopySourceSubProfile = srcSub;
        UI.pendingCopyDestProfile = dstProfile;
        UI.pendingCopyDestSubProfile = dstSub;
        UI.pendingCopyMode = BF_UI_SelectSubProfileCopyModeIfNeeded();
        if UI.pendingCopyMode ~= "Full copy" and not BF_UI_SubProfileExists(dstProfile, dstSub) then
            BF_UI_Print("Partial subprofile copy modes require an existing destination subprofile. Use Full copy first or select an existing destination.", 1, 0.35, 0.2);
            return;
        end
        StaticPopup_Show("BUTTONFORGE_SUBPROFILE_COPY_CONFIRM");
    end);
    BF_UI_Tooltip(copyBtn, "Copy from subprofile", "Copies one independent subprofile snapshot into the selected destination. Mode controls whether this is full, layout/settings only, button contents only, keybinds only, or visibility only. This is not a mirror or sync mode.");
    BF_UI_CreateLabel(copySubPanel, "No hidden sync: future edits to source or destination stay independent. Partial modes match bars by label, then index.", 250, -160, "GameFontDisableSmall", 420);
end


function BF_UI_BFMacroInCombatBlocked()
    if InCombatLockdown and InCombatLockdown() then
        BF_UI_Print("Cannot edit or assign ButtonForge macros during combat.", 1, 0.2, 0.2);
        return true;
    end
    return false;
end

function BF_UI_GetBFMacroFolderNames()
    if Util and Util.GetBFMacroFolderNames then return Util.GetBFMacroFolderNames(); end
    return { "All folders", "Unfiled" };
end

function BF_UI_SelectFirstBFMacroFolderIfNeeded()
    local names = BF_UI_GetBFMacroFolderNames();
    local current = UI.bfMacroFolder or "All folders";
    for i=1,#names do if names[i] == current then UI.bfMacroFolder = current; return; end end
    UI.bfMacroFolder = "All folders";
end

function BF_UI_BFMacroFolderForSave()
    local folder = UI.bfMacroFolder or "All folders";
    if folder == "All folders" or folder == "Unfiled" or folder == "" then return nil; end
    return folder;
end

function BF_UI_GetBFMacroNamesFiltered()
    BF_UI_SelectFirstBFMacroFolderIfNeeded();
    if Util and Util.GetBFMacroNames then return Util.GetBFMacroNames(UI.bfMacroSearch or "", UI.bfMacroFolder or "All folders"); end
    return {};
end

function BF_UI_SelectFirstBFMacroIfNeeded()
    if Util and Util.GetBFMacro and UI.selectedBFMacro and Util.GetBFMacro(UI.selectedBFMacro) then return; end
    local names = BF_UI_GetBFMacroNamesFiltered();
    UI.selectedBFMacro = names[1];
end

function BF_UI_GetBlizzardMacroNamesForUI()
    if Util and Util.GetBlizzardMacroNames then return Util.GetBlizzardMacroNames(); end
    return {};
end

function BF_UI_UpdateBFMacroIconPreview()
    local icon = (UI.bfMacroIconBox and UI.bfMacroIconBox:GetText()) or UI.bfMacroSelectedIcon or "Interface\\Icons\\INV_Misc_Note_06";
    UI.bfMacroSelectedIcon = icon;
    if UI.bfMacroIconPreview and UI.bfMacroIconPreview.Icon then UI.bfMacroIconPreview.Icon:SetTexture(icon); end
end

function BF_UI_SetBFMacroIcon(icon)
    icon = icon or "Interface\\Icons\\INV_Misc_Note_06";
    UI.bfMacroSelectedIcon = icon;
    BF_UI_SetEditText(UI.bfMacroIconBox, icon);
    BF_UI_UpdateBFMacroIconPreview();
end

function BF_UI_UpdateBFMacroIconPicker()
    if not UI.BFMacroIconPickerFrame or not UI.BFMacroIconPickerButtons then return; end
    local total = (GetNumMacroIcons and GetNumMacroIcons()) or 0;
    local perPage = #UI.BFMacroIconPickerButtons;
    local maxPage = math.max(1, math.ceil(total / perPage));
    UI.BFMacroIconPickerPage = UI.BFMacroIconPickerPage or 1;
    if UI.BFMacroIconPickerPage < 1 then UI.BFMacroIconPickerPage = 1; end
    if UI.BFMacroIconPickerPage > maxPage then UI.BFMacroIconPickerPage = maxPage; end
    local startIndex = (UI.BFMacroIconPickerPage - 1) * perPage + 1;
    for i=1,perPage do
        local btn = UI.BFMacroIconPickerButtons[i];
        local idx = startIndex + i - 1;
        btn.IconIndex = idx;
        local tex = (GetMacroIconInfo and idx <= total) and GetMacroIconInfo(idx) or nil;
        if tex then btn.Icon:SetTexture(tex); btn:Show(); else btn:Hide(); end
    end
    if UI.BFMacroIconPickerFrame.PageText then UI.BFMacroIconPickerFrame.PageText:SetText("Page "..tostring(UI.BFMacroIconPickerPage).." / "..tostring(maxPage)); end
end

function BF_UI_OpenBFMacroIconPicker()
    if not UI.BFMacroIconPickerFrame then
        local f = CreateFrame("Frame", "ButtonForgeBFMacroIconPicker", UIParent);
        f:SetWidth(386); f:SetHeight(330); f:SetPoint("CENTER"); f:SetFrameStrata("TOOLTIP"); f:SetFrameLevel(1200); f:SetToplevel(true); f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton"); f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing);
        f:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 24, insets = {left=8,right=8,top=8,bottom=8} });
        f:SetBackdropColor(0.02,0.02,0.02,0.96); f:SetBackdropBorderColor(0.75,0.15,0.15,1);
        local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); title:SetPoint("TOP", f, "TOP", 0, -18); title:SetText("Choose BF Macro Icon");
        local close = CreateFrame("Button", nil, f, "UIPanelButtonTemplate"); close:SetWidth(54); close:SetHeight(20); close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -18, -16); close:SetText("Close"); close:SetScript("OnClick", function() f:Hide(); end);
        UI.BFMacroIconPickerButtons = {};
        local x0, y0, size, gap = 28, -54, 32, 8;
        for row=1,5 do
            for col=1,8 do
                local b = CreateFrame("Button", nil, f);
                b:SetWidth(size); b:SetHeight(size); b:SetPoint("TOPLEFT", f, "TOPLEFT", x0 + (col-1)*(size+gap), y0 - (row-1)*(size+gap));
                b.Icon = b:CreateTexture(nil, "ARTWORK"); b.Icon:SetAllPoints(b);
                b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square");
                b:SetScript("OnClick", function(self)
                    local tex = self.IconIndex and GetMacroIconInfo and GetMacroIconInfo(self.IconIndex);
                    if tex then BF_UI_SetBFMacroIcon(tex); end
                    f:Hide();
                end);
                table.insert(UI.BFMacroIconPickerButtons, b);
            end
        end
        local prev = BF_UI_CreateButton(f, "Prev", 70, 32, -278, function() UI.BFMacroIconPickerPage = (UI.BFMacroIconPickerPage or 1) - 1; BF_UI_UpdateBFMacroIconPicker(); end);
        local next = BF_UI_CreateButton(f, "Next", 70, 284, -278, function() UI.BFMacroIconPickerPage = (UI.BFMacroIconPickerPage or 1) + 1; BF_UI_UpdateBFMacroIconPicker(); end);
        f.PageText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.PageText:SetPoint("TOP", f, "TOP", 0, -283);
        UI.BFMacroIconPickerFrame = f;
    end
    UI.BFMacroIconPickerFrame:Show();
    UI.BFMacroIconPickerFrame:Raise();
    BF_UI_UpdateBFMacroIconPicker();
end

function BF_UI_NewBFMacroFolder()
    if not Util or not Util.CreateBFMacroFolder then return; end
    local name = BF_UI_Trim(UI.bfMacroFolderNameBox and UI.bfMacroFolderNameBox:GetText() or "");
    local ok, folder = Util.CreateBFMacroFolder(name);
    if ok then UI.bfMacroFolder = folder; UI.selectedBFMacro = nil; ButtonForge_FullUI_Refresh(); end
end

function BF_UI_RenameBFMacroFolder()
    if not Util or not Util.RenameBFMacroFolder then return; end
    local old = UI.bfMacroFolder;
    local name = BF_UI_Trim(UI.bfMacroFolderNameBox and UI.bfMacroFolderNameBox:GetText() or "");
    if old == "All folders" or old == "Unfiled" then BF_UI_Print("Select a real folder before renaming.", 1, 0.2, 0.2); return; end
    local ok, folder = Util.RenameBFMacroFolder(old, name);
    if ok then UI.bfMacroFolder = folder; UI.selectedBFMacro = nil; ButtonForge_FullUI_Refresh(); end
end

function BF_UI_DeleteBFMacroFolder()
    if not Util or not Util.DeleteBFMacroFolder then return; end
    local old = UI.bfMacroFolder;
    if old == "All folders" or old == "Unfiled" then BF_UI_Print("Built-in folder filters cannot be deleted.", 1, 0.2, 0.2); return; end
    if Util.DeleteBFMacroFolder(old) then UI.bfMacroFolder = "All folders"; UI.selectedBFMacro = nil; ButtonForge_FullUI_Refresh(); end
end

function BF_UI_DragSelectedBFMacro()
    if BF_UI_BFMacroInCombatBlocked() then return; end
    local macroName = UI.selectedBFMacro or BF_UI_BFMacroCurrentName();
    if Util and Util.PickupBFMacro then Util.PickupBFMacro(macroName); else BF_UI_Print("BF macro drag helper is not loaded.", 1, 0.2, 0.2); end
end

function BF_UI_SetLargeEditText(box, text)
    if not box then return; end
    if box.HasFocus and box:HasFocus() then return; end
    box:SetText(tostring(text or ""));
end

function BF_UI_UpdateBFMacroCharCount()
    if not UI.bfMacroCountText then return; end
    local body = UI.bfMacroBodyBox and UI.bfMacroBodyBox:GetText() or "";
    local nameMax, bodyMax, softCap = 64, 1024, 500;
    if Util and Util.GetBFMacroLimits then nameMax, bodyMax, softCap = Util.GetBFMacroLimits(); end
    local count = string.len(tostring(body or ""));
    local total = (Util and Util.GetBFMacroCount and Util.GetBFMacroCount()) or 0;
    local color = count > bodyMax and "|cffff4040" or "|cff80ff80";
    UI.bfMacroCountText:SetText(color..tostring(count).." / "..tostring(bodyMax).." chars|r   |cffaaaaaaLibrary: "..tostring(total).." / soft "..tostring(softCap).."|r");
end

function BF_UI_LoadBFMacroFields(force)
    if not Util or not Util.GetBFMacro then return; end
    BF_UI_SelectFirstBFMacroIfNeeded();
    local entry = UI.selectedBFMacro and Util.GetBFMacro(UI.selectedBFMacro) or nil;
    if entry then
        if force or (UI.bfMacroNameBox and not UI.bfMacroNameBox:HasFocus()) then BF_UI_SetEditText(UI.bfMacroNameBox, entry.Name or UI.selectedBFMacro); end
        if force or (UI.bfMacroIconBox and not UI.bfMacroIconBox:HasFocus()) then BF_UI_SetEditText(UI.bfMacroIconBox, entry.Icon or "Interface\\Icons\\INV_Misc_Note_06"); end
        if force or (UI.bfMacroBodyBox and not UI.bfMacroBodyBox:HasFocus()) then BF_UI_SetLargeEditText(UI.bfMacroBodyBox, entry.Body or ""); end
    else
        if force then
            BF_UI_SetEditText(UI.bfMacroNameBox, "");
            BF_UI_SetEditText(UI.bfMacroIconBox, "Interface\\Icons\\INV_Misc_Note_06");
            BF_UI_SetLargeEditText(UI.bfMacroBodyBox, "");
        end
    end
    BF_UI_UpdateBFMacroCharCount();
    BF_UI_UpdateBFMacroIconPreview();
end

function BF_UI_BFMacroCurrentName()
    return BF_UI_Trim(UI.bfMacroNameBox and UI.bfMacroNameBox:GetText() or UI.selectedBFMacro or "");
end

function BF_UI_SaveBFMacroFromUI()
    if BF_UI_BFMacroInCombatBlocked() then return; end
    if not Util or not Util.SaveBFMacro then BF_UI_Print("ButtonForge Macro Library helper is not loaded.", 1, 0.2, 0.2); return; end
    local oldName = UI.selectedBFMacro;
    local name = BF_UI_BFMacroCurrentName();
    local body = UI.bfMacroBodyBox and UI.bfMacroBodyBox:GetText() or "";
    local icon = UI.bfMacroIconBox and UI.bfMacroIconBox:GetText() or "Interface\\Icons\\INV_Misc_Note_06";
    if name == "" then BF_UI_Print("Macro name is empty.", 1, 0.2, 0.2); return; end
    if oldName and BF_UI_Key(oldName) ~= BF_UI_Key(name) and Util.GetBFMacro and Util.GetBFMacro(name) then
        BF_UI_Print("A BF macro with that name already exists.", 1, 0.2, 0.2); return;
    end
    if oldName and BF_UI_Key(oldName) ~= BF_UI_Key(name) and Util.RenameBFMacro then
        if not Util.RenameBFMacro(oldName, name) then return; end
    end
    if Util.SaveBFMacro(name, body, icon, BF_UI_BFMacroFolderForSave()) then
        UI.selectedBFMacro = name;
        ButtonForge_FullUI_Refresh();
    end
end

function BF_UI_NewBFMacro()
    if BF_UI_BFMacroInCombatBlocked() then return; end
    local base = "New BF Macro";
    local i = 1;
    local name = base;
    if Util and Util.GetBFMacro then
        while Util.GetBFMacro(name) do i = i + 1; name = base.." "..tostring(i); end
    end
    UI.selectedBFMacro = nil;
    BF_UI_SetEditText(UI.bfMacroNameBox, name);
    BF_UI_SetBFMacroIcon("Interface\\Icons\\INV_Misc_Note_06");
    BF_UI_SetLargeEditText(UI.bfMacroBodyBox, "/cast ");
    BF_UI_UpdateBFMacroCharCount();
end

function BF_UI_DeleteSelectedBFMacro()
    if BF_UI_BFMacroInCombatBlocked() then return; end
    if Util and Util.DeleteBFMacro and UI.selectedBFMacro then
        Util.DeleteBFMacro(UI.selectedBFMacro);
        UI.selectedBFMacro = nil;
        BF_UI_LoadBFMacroFields(true);
        ButtonForge_FullUI_Refresh();
    end
end

function BF_UI_DuplicateSelectedBFMacro()
    if BF_UI_BFMacroInCombatBlocked() then return; end
    if Util and Util.DuplicateBFMacro and UI.selectedBFMacro then
        local ok, newName = Util.DuplicateBFMacro(UI.selectedBFMacro);
        if ok and newName then UI.selectedBFMacro = newName; BF_UI_LoadBFMacroFields(true); ButtonForge_FullUI_Refresh(); end
    else
        BF_UI_Print("Select a BF macro first.", 1, 0.2, 0.2);
    end
end

function BF_UI_ExportSelectedBFMacro()
    if not Util or not Util.ExportBFMacro then BF_UI_Print("ButtonForge Macro Library export helper is not loaded.", 1, 0.2, 0.2); return; end
    local name = UI.selectedBFMacro or BF_UI_BFMacroCurrentName();
    local text, summary = Util.ExportBFMacro(name);
    if text and UI.bfMacroExportBox then UI.bfMacroExportBox:SetText(text); UI.bfMacroExportBox:HighlightText(); end
    if UI.bfMacroExportStatus then UI.bfMacroExportStatus:SetText(summary or "Exported selected BF macro."); end
end

function BF_UI_ExportAllBFMacros()
    if not Util or not Util.ExportAllBFMacros then BF_UI_Print("ButtonForge Macro Library export helper is not loaded.", 1, 0.2, 0.2); return; end
    local text, summary = Util.ExportAllBFMacros();
    if text and UI.bfMacroExportBox then UI.bfMacroExportBox:SetText(text); UI.bfMacroExportBox:HighlightText(); end
    if UI.bfMacroExportStatus then UI.bfMacroExportStatus:SetText(summary or "Exported all BF macros."); end
end

function BF_UI_ImportBFMacroStringFromUI(previewOnly)
    if previewOnly then
        if Util and Util.PreviewBFMacroString then
            local summary, err = Util.PreviewBFMacroString(UI.bfMacroImportBox and UI.bfMacroImportBox:GetText() or "");
            if UI.bfMacroExportStatus then UI.bfMacroExportStatus:SetText(summary or ("Preview failed: "..tostring(err or "unknown"))); end
        end
        return;
    end
    if BF_UI_BFMacroInCombatBlocked() then return; end
    if Util and Util.ImportBFMacroString then
        local ok = Util.ImportBFMacroString(UI.bfMacroImportBox and UI.bfMacroImportBox:GetText() or "");
        if ok then UI.selectedBFMacro = nil; ButtonForge_FullUI_Refresh(); end
    end
end


function BF_UI_MMComboFor(button)
    local combo = "";
    if IsControlKeyDown and IsControlKeyDown() then combo = combo.."CTRL-"; end
    if IsShiftKeyDown and IsShiftKeyDown() then combo = combo.."SHIFT-"; end
    if IsAltKeyDown and IsAltKeyDown() then combo = combo.."ALT-"; end
    return combo..tostring(button or "LeftButton");
end

function BF_UI_GetBFMMCombo(key, fallback)
    if BFUtil and BFUtil.BFMMGetActionCombo then return BFUtil.BFMMGetActionCombo(key); end
    return fallback or "LeftButton";
end

function BF_UI_SetBFMMCombo(key, combo)
    if BFUtil and BFUtil.BFMMSetActionCombo then BFUtil.BFMMSetActionCombo(key, combo); end
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end

function BF_UI_CaptureBFMMCombo(key, button)
    local combo = BF_UI_MMComboFor(button);
    BF_UI_SetBFMMCombo(key, combo);
end

function BF_UI_GetBFMMConfirmMacroDelete()
    if BFUtil and BFUtil.BFMMGetConfirmDeleteMacro then return BFUtil.BFMMGetConfirmDeleteMacro(); end
    return true;
end

function BF_UI_SetBFMMConfirmMacroDelete(value)
    if BFUtil and BFUtil.BFMMSetConfirmDeleteMacro then BFUtil.BFMMSetConfirmDeleteMacro(value and true or false); end
end

function BF_UI_GetBFMMConfirmFolderDelete()
    if BFUtil and BFUtil.BFMMGetConfirmDeleteFolder then return BFUtil.BFMMGetConfirmDeleteFolder(); end
    return true;
end

function BF_UI_SetBFMMConfirmFolderDelete(value)
    if BFUtil and BFUtil.BFMMSetConfirmDeleteFolder then BFUtil.BFMMSetConfirmDeleteFolder(value and true or false); end
end

function BF_UI_CreateBFMMCaptureRow(parent, label, key, fallback, x, y)
    -- Alignment note:
    -- UIPanelButtonTemplate and UIDropDownMenuTemplate render their visible text
    -- lower than a FontString placed at the same TOPLEFT y.  These offsets keep
    -- the visible control centers on the same row as the label/current text.
    local buttonYOffset = 8;
    local dropYOffset = 9;
    local quickYOffset = 2;

    BF_UI_CreateLabel(parent, label, x, y, "GameFontNormalSmall", 186);
    local comboDrop;
    local currentLabel = BF_UI_CreateLabel(parent, "Current: "..tostring(BF_UI_GetBFMMCombo(key, fallback)), x + 190, y, "GameFontHighlightSmall", 184);
    local function refreshCurrent()
        local combo = BF_UI_GetBFMMCombo(key, fallback);
        if currentLabel then currentLabel:SetText("Current: "..tostring(combo)); end
        if comboDrop and UIDropDownMenu_SetText then UIDropDownMenu_SetText(comboDrop, combo); end
    end
    local cap = BF_UI_CreateButton(parent, "Capture", 92, x + 392, y + buttonYOffset, function(self, button)
        BF_UI_CaptureBFMMCombo(key, button);
        refreshCurrent();
    end);
    cap:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp", "Button4Up", "Button5Up");
    BF_UI_Tooltip(cap, "Capture "..label, "Click this button with the exact mouse/modifier combo you want. Example: hold CTRL and right-click Capture to save CTRL-RightButton. This is not a save button; the click itself is captured.");
    local def = BF_UI_CreateButton(parent, "Default", 78, x + 492, y + buttonYOffset, function()
        BF_UI_SetBFMMCombo(key, fallback);
        refreshCurrent();
    end);
    BF_UI_Tooltip(def, "Reset "..label, "Restores this Macro Manager input action to its default combo: "..tostring(fallback)..".");
    BF_UI_CreateLabel(parent, "Quick", x + 590, y + quickYOffset, "GameFontDisableSmall", 44);
    local dropName = "ButtonForgeBFMMQuickCombo"..tostring(key);
    comboDrop = BF_UI_CreateDropDown(parent, dropName, 142, x + 632, y + dropYOffset,
        function()
            if BFUtil and BFUtil.BFMMGetComboChoices then return BFUtil.BFMMGetComboChoices(); end
            return {"LeftButton", "RightButton", "MiddleButton", "SHIFT-LeftButton", "CTRL-LeftButton", "ALT-LeftButton"};
        end,
        function() return BF_UI_GetBFMMCombo(key, fallback); end,
        function(item)
            BF_UI_SetBFMMCombo(key, item);
            refreshCurrent();
        end
    );
    refreshCurrent();
end

function BF_UI_BuildMacros(page)
    BF_UI_CreateLabel(page, "ButtonForge Macro Library", 0, 0, "GameFontNormalLarge");
    BF_UI_CreateLabel(page, "Global BF macros are stored by ButtonForge, not Blizzard /macro. Use the Macro Manager for the complete workflow.", 0, -24, "GameFontHighlightSmall", 720);

    local launchPanel = BF_UI_CreatePanel(page, "Macro Manager", 0, -58, 760, 162);
    BF_UI_CreateLabel(launchPanel, "The standalone manager contains folders, searchable macro rows, right-click actions, icon picker, raw macros-cache paste import, export/import strings, and undo/redo for imports.", 12, -34, "GameFontHighlightSmall", 720);
    local openMgr = BF_UI_CreateButton(launchPanel, "Open Macro Manager", 176, 12, -80, function()
        if ButtonForge_OpenBFMacroManager then ButtonForge_OpenBFMacroManager(); else BF_UI_Print("Macro Manager has not loaded yet.", 1, 0.2, 0.2); end
    end);
    BF_UI_Tooltip(openMgr, "Open Macro Manager", "Opens the advanced standalone ButtonForge Macro Manager. This is the primary workflow for ButtonForge macros.");
    local undoBtn = BF_UI_CreateButton(launchPanel, "Undo Change", 112, 204, -80, function()
        if BF_UI_BFMacroInCombatBlocked() then return; end
        if Util and Util.UndoBFMacroLibraryImport then Util.UndoBFMacroLibraryImport(); ButtonForge_FullUI_Refresh(); end
    end);
    BF_UI_Tooltip(undoBtn, "Undo macro-library change", "Can undo: Blizzard macro imports, SuperDuperMacro imports, MacroBank imports, raw macros-cache.txt paste imports, ButtonForge macro-string imports, and Delete All macros while that history entry is still available.");
    local redoBtn = BF_UI_CreateButton(launchPanel, "Redo", 72, 328, -80, function()
        if BF_UI_BFMacroInCombatBlocked() then return; end
        if Util and Util.RedoBFMacroLibraryImport then Util.RedoBFMacroLibraryImport(); ButtonForge_FullUI_Refresh(); end
    end);
    BF_UI_Tooltip(redoBtn, "Redo macro-library change", "Can redo the most recently undone macro-library change from the same history: imports and Delete All macros while still available.");
    local behaviorPanel = BF_UI_CreatePanel(page, "Macro Manager input behavior", 0, -244, 900, 300);
    BF_UI_CreateLabel(behaviorPanel, "Capture mouse/modifier combos for the standalone Macro Manager. These settings are global/account-wide.", 12, -34, "GameFontHighlightSmall", 720);
    BF_UI_CreateLabel(behaviorPanel, "Use Capture like the minimap button capture: click the Capture button with the combo you want to store.", 12, -54, "GameFontDisableSmall", 720);
    BF_UI_CreateBFMMCaptureRow(behaviorPanel, "Folder collapse/expand", "FolderToggleCombo", "CTRL-LeftButton", 12, -90);
    BF_UI_CreateBFMMCaptureRow(behaviorPanel, "Move macro to folder", "FolderMoveCombo", "RightButton", 12, -132);
    BF_UI_CreateBFMMCaptureRow(behaviorPanel, "Macro row menu", "MacroMenuCombo", "RightButton", 12, -174);
    BF_UI_CreateBFMMCaptureRow(behaviorPanel, "Pick up macro", "MacroPickupCombo", "MiddleButton", 12, -216);
    local resetInputs = BF_UI_CreateButton(behaviorPanel, "Reset All Input Defaults", 170, 12, -258, function()
        if BFUtil and BFUtil.BFMMResetActionCombos then BFUtil.BFMMResetActionCombos(); end
        if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
    end);
    BF_UI_Tooltip(resetInputs, "Reset Macro Manager inputs", "Restores all Macro Manager mouse/modifier actions to their default combos.");
    UI.cbBFMMConfirmMacroDelete = BF_UI_CreateCheck(behaviorPanel, "Confirm before deleting macros", 220, -258, function(self) BF_UI_SetBFMMConfirmMacroDelete(self:GetChecked()); end);
    UI.cbBFMMConfirmMacroDelete:SetChecked(BF_UI_GetBFMMConfirmMacroDelete());
    BF_UI_Tooltip(UI.cbBFMMConfirmMacroDelete, "Confirm macro deletion", "Enabled by default. When off, the Macro Manager macro Delete button deletes the selected BF macro immediately.");
    UI.cbBFMMConfirmFolderDelete = BF_UI_CreateCheck(behaviorPanel, "Confirm before deleting folders", 470, -258, function(self) BF_UI_SetBFMMConfirmFolderDelete(self:GetChecked()); end);
    UI.cbBFMMConfirmFolderDelete:SetChecked(BF_UI_GetBFMMConfirmFolderDelete());
    BF_UI_Tooltip(UI.cbBFMMConfirmFolderDelete, "Confirm folder deletion", "Enabled by default. When off, the Macro Manager folder Delete button deletes the selected folder tree immediately and moves its macros to Unfiled.");

    local importPanel = BF_UI_CreatePanel(page, "Quick imports", 0, -590, 760, 190);
    BF_UI_CreateLabel(importPanel, "These quick buttons import directly. For preview, folders, raw macros-cache.txt paste, icon work, or export strings, open the Macro Manager.", 12, -34, "GameFontHighlightSmall", 720);
    local importBlizz = BF_UI_CreateButton(importPanel, "Import All Blizzard", 146, 12, -76, function()
        if BF_UI_BFMacroInCombatBlocked() then return; end
        local fn = function() if Util and Util.ImportAllBlizzardMacrosToBFMacros then Util.ImportAllBlizzardMacrosToBFMacros(); ButtonForge_FullUI_Refresh(); end end
        if ButtonForge_BFMacroConfirmAction then ButtonForge_BFMacroConfirmAction("Import all Blizzard /macro entries into the global ButtonForge macro library?", fn); else fn(); end
    end);
    BF_UI_Tooltip(importBlizz, "Import all Blizzard macros", "Copies all visible Blizzard /macro entries into ButtonForge's global macro library. Does not consume new Blizzard macro slots.");
    local importSDM = BF_UI_CreateButton(importPanel, "Import SuperDuperMacro", 176, 174, -76, function()
        if BF_UI_BFMacroInCombatBlocked() then return; end
        local fn = function() if Util and Util.ImportSuperDuperMacroToBFMacros then Util.ImportSuperDuperMacroToBFMacros(); ButtonForge_FullUI_Refresh(); end end
        if ButtonForge_BFMacroConfirmAction then ButtonForge_BFMacroConfirmAction("Import loaded SuperDuperMacro saved data into the global ButtonForge macro library?", fn); else fn(); end
    end);
    BF_UI_Tooltip(importSDM, "Import SuperDuperMacro", "Best-effort import from the loaded sdm_macros saved table. ButtonForge does not reuse SDM code.");
    local importMB = BF_UI_CreateButton(importPanel, "Import MacroBank", 136, 366, -76, function()
        if BF_UI_BFMacroInCombatBlocked() then return; end
        local fn = function() if Util and Util.ImportMacroBankToBFMacros then Util.ImportMacroBankToBFMacros(); ButtonForge_FullUI_Refresh(); end end
        if ButtonForge_BFMacroConfirmAction then ButtonForge_BFMacroConfirmAction("Import loaded MacroBank saved data into the global ButtonForge macro library?", fn); else fn(); end
    end);
    BF_UI_Tooltip(importMB, "Import MacroBank", "Best-effort import from loaded MacroBankDB categories. ButtonForge does not reuse MacroBank code.");
    local openRaw = BF_UI_CreateButton(importPanel, "Raw Cache Paste", 134, 518, -76, function()
        if ButtonForge_OpenBFMacroManager then ButtonForge_OpenBFMacroManager(); else BF_UI_Print("Macro Manager has not loaded yet.", 1, 0.2, 0.2); end
    end);
    BF_UI_Tooltip(openRaw, "Raw macros-cache.txt paste", "Opens the Macro Manager. Paste MACRO ... END blocks in the Raw macros-cache.txt paste panel, then Preview Cache or Import Cache.");
    BF_UI_CreateLabel(importPanel, "Raw cache import accepts blocks like: MACRO 31 \"Decursive\" INV_Misc_QuestionMark ... END. #sdm marker lines are ignored.", 12, -116, "GameFontDisableSmall", 720);
    BF_UI_CreateLabel(importPanel, "If you accidentally import twice, use Undo Import before doing more macro-library work.", 12, -142, "GameFontDisableSmall", 720);

    local notePanel = BF_UI_CreatePanel(page, "Notes", 0, -806, 760, 134);
    BF_UI_CreateLabel(notePanel, "ButtonForge macros do not appear in Blizzard /macro. They run only through ButtonForge secure buttons/keybinds and still obey normal WoW combat and hardware-input rules.", 12, -34, "GameFontHighlightSmall", 720);
    BF_UI_CreateLabel(notePanel, "Folders are ButtonForge-only organization. Right-click/move workflows live in the Macro Manager so the main tab stays uncluttered.", 12, -70, "GameFontDisableSmall", 720);
    BF_UI_CreateLabel(notePanel, "Planned later: custom tab ordering and deeper macro-library polish after the v1.70 base stabilizes.", 12, -96, "GameFontDisableSmall", 720);
end

local function BF_UI_ApplyBarFields()
    local bar = BF_UI_GetSelectedBar();
    if not bar then BF_UI_Print("Select a bar first.", 1, 0.2, 0.2); return; end
    local name = BF_UI_BarLabel(bar);
    local rows = BF_UI_ClampNumber(UI.rowsBox:GetText(), 1, 40, nil, true);
    local cols = BF_UI_ClampNumber(UI.colsBox:GetText(), 1, 40, nil, true);
    local scale = BF_UI_ClampNumber(UI.scaleBox:GetText(), 0.2, 3, nil, false);
    local gap = BF_UI_ClampNumber(UI.gapBox:GetText(), 0, 64, nil, true);
    local alpha = BF_UI_ClampNumber(UI.alphaBox:GetText(), 0, 1, nil, false);

    if rows and cols then BF_UI_Exec("-bar "..BF_UI_Quote(name).." -rows "..tostring(rows).." -cols "..tostring(cols)); end
    if scale then BF_UI_Exec("-bar "..BF_UI_Quote(name).." -scale "..tostring(scale)); end
    if gap then BF_UI_Exec("-bar "..BF_UI_Quote(name).." -gap "..tostring(gap)); end
    if alpha then BF_UI_Exec("-bar "..BF_UI_Quote(name).." -alpha "..tostring(alpha)); end

    BF_UI_SetEditText(UI.rowsBox, BF_UI_FormatNumber(rows or ""));
    BF_UI_SetEditText(UI.colsBox, BF_UI_FormatNumber(cols or ""));
    BF_UI_SetEditText(UI.scaleBox, BF_UI_FormatNumber(scale or ""));
    BF_UI_SetEditText(UI.gapBox, BF_UI_FormatNumber(gap or ""));
    BF_UI_SetEditText(UI.alphaBox, BF_UI_FormatNumber(alpha or ""));
end

local function BF_UI_GetFramePositionForBar(bar)
    if not bar or not bar.ControlFrame then return nil, nil; end
    return bar.ControlFrame:GetLeft(), bar.ControlFrame:GetTop();
end

local function BF_UI_ApplyBarPositionFields()
    local bar = BF_UI_GetSelectedBar();
    if not bar then BF_UI_Print("Select a bar first.", 1, 0.2, 0.2); return; end
    if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot reposition bars during combat.", 1, 0.2, 0.2); return; end

    local currentLeft, currentTop = BF_UI_GetFramePositionForBar(bar);
    local left = BF_UI_ClampNumber(UI.posXBox and UI.posXBox:GetText() or currentLeft, -10000, 10000, currentLeft or 0, false);
    local top = BF_UI_ClampNumber(UI.posYBox and UI.posYBox:GetText() or currentTop, -10000, 10000, currentTop or 0, false);

    if bar.SetPosition then
        bar:SetPosition(left, top);
        if BFUtil and BFUtil.RefreshStanceGroupDragLinks then BFUtil.RefreshStanceGroupDragLinks(); end
        BF_UI_SetEditText(UI.posXBox, BF_UI_FormatNumber(left));
        BF_UI_SetEditText(UI.posYBox, BF_UI_FormatNumber(top));
        BF_UI_Print("Positioned "..tostring(BF_UI_BarLabel(bar)).." at X="..BF_UI_FormatNumber(left)..", Y="..BF_UI_FormatNumber(top)..".");
    end
end

local function BF_UI_NudgeBar(dx, dy)
    local bar = BF_UI_GetSelectedBar();
    if not bar then BF_UI_Print("Select a bar first.", 1, 0.2, 0.2); return; end
    if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot reposition bars during combat.", 1, 0.2, 0.2); return; end
    local left, top = BF_UI_GetFramePositionForBar(bar);
    left = tonumber(left or (bar.BarSave and bar.BarSave.Left) or 0) or 0;
    top = tonumber(top or (bar.BarSave and bar.BarSave.Top) or 0) or 0;
    if bar.SetPosition then
        bar:SetPosition(left + dx, top + dy);
        BF_UI_SetEditText(UI.posXBox, BF_UI_FormatNumber(left + dx));
        BF_UI_SetEditText(UI.posYBox, BF_UI_FormatNumber(top + dy));
    end
end

local function BF_UI_CenterBar(horizontal, vertical)
    local bar = BF_UI_GetSelectedBar();
    if not bar then BF_UI_Print("Select a bar first.", 1, 0.2, 0.2); return; end
    if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot reposition bars during combat.", 1, 0.2, 0.2); return; end

    local left, top = BF_UI_GetFramePositionForBar(bar);
    left = tonumber(left or (bar.BarSave and bar.BarSave.Left) or 0) or 0;
    top = tonumber(top or (bar.BarSave and bar.BarSave.Top) or 0) or 0;

    local frame = bar.ControlFrame;
    local uiw = UIParent and UIParent:GetWidth() or 0;
    local uih = UIParent and UIParent:GetHeight() or 0;
    local fw = frame and frame:GetWidth() or 0;
    local fh = frame and frame:GetHeight() or 0;

    if horizontal then left = math.floor(((uiw - fw) / 2) + 0.5); end
    if vertical then top = math.floor(((uih + fh) / 2) + 0.5); end

    if bar.SetPosition then
        bar:SetPosition(left, top);
        BF_UI_SetEditText(UI.posXBox, BF_UI_FormatNumber(left));
        BF_UI_SetEditText(UI.posYBox, BF_UI_FormatNumber(top));
    end
end

local function BF_UI_ResetBarPosition()
    local bar = BF_UI_GetSelectedBar();
    if not bar then BF_UI_Print("Select a bar first.", 1, 0.2, 0.2); return; end
    if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot reposition bars during combat.", 1, 0.2, 0.2); return; end
    local top = (UIParent and UIParent:GetHeight() or 768) - 120;
    if bar.SetPosition then
        bar:SetPosition(120, top);
        BF_UI_SetEditText(UI.posXBox, BF_UI_FormatNumber(120));
        BF_UI_SetEditText(UI.posYBox, BF_UI_FormatNumber(top));
    end
end

local function BF_UI_ApplyBarToggle(flag, checked)
    local bar = BF_UI_GetSelectedBar();
    if not bar then BF_UI_Print("Select a bar first.", 1, 0.2, 0.2); return; end
    BF_UI_Exec("-bar "..BF_UI_Quote(BF_UI_BarLabel(bar)).." "..flag.." "..(checked and "on" or "off"));
end

local function BF_UI_GetAdvancedVisibilityDriver()
    if UI.cbVisAlwaysHide and UI.cbVisAlwaysHide:GetChecked() then
        return "hide";
    end

    local parts = {};
    if UI.cbVisHideCombat and UI.cbVisHideCombat:GetChecked() then
        table.insert(parts, "[combat] hide");
    elseif UI.cbVisShowCombat and UI.cbVisShowCombat:GetChecked() then
        table.insert(parts, "[combat] show");
        table.insert(parts, "hide");
        return table.concat(parts, "; ");
    end

    if UI.cbVisHidePet and UI.cbVisHidePet:GetChecked() then
        table.insert(parts, "[pet] hide");
    elseif UI.cbVisShowPet and UI.cbVisShowPet:GetChecked() then
        table.insert(parts, "[pet] show");
        table.insert(parts, "hide");
        return table.concat(parts, "; ");
    end

    if UI.cbVisHidePossess and UI.cbVisHidePossess:GetChecked() then
        table.insert(parts, "[possessbar] hide");
    end
    if UI.cbVisHideVehicleUI and UI.cbVisHideVehicleUI:GetChecked() then
        table.insert(parts, "[vehicleui] hide");
    end

    table.insert(parts, "show");
    return table.concat(parts, "; ");
end

local function BF_UI_UpdateVisibilityPresetBox()
    if not UI.visBox then return; end
    local bar = BF_UI_GetSelectedBar();
    if bar and BF_UI_IsStanceManagedBar(bar) then return; end
    UI.visBox:SetText(BF_UI_GetAdvancedVisibilityDriver());
    UI.visBox:SetTextColor(1, 1, 1);
end

local function BF_UI_ClearAdvancedVisibilityChecks()
    local list = {
        UI.cbVisAlwaysHide, UI.cbVisHideCombat, UI.cbVisShowCombat,
        UI.cbVisHidePet, UI.cbVisShowPet, UI.cbVisHidePossess, UI.cbVisHideVehicleUI
    };
    for i = 1, #list do if list[i] then list[i]:SetChecked(false); end end
end

local function BF_UI_SetVisibilityChecksFromDriver(driver)
    if not UI.cbVisAlwaysHide then return; end
    driver = BF_UI_Trim(driver or "");
    BF_UI_ClearAdvancedVisibilityChecks();
    if driver == "" or string.lower(driver) == "show" then return; end
    if string.lower(driver) == "hide" then UI.cbVisAlwaysHide:SetChecked(true); return; end
    if string.find(driver, "%[combat%]%s*hide") then UI.cbVisHideCombat:SetChecked(true); end
    if string.find(driver, "%[combat%]%s*show") and string.find(driver, ";%s*hide") then UI.cbVisShowCombat:SetChecked(true); end
    if string.find(driver, "%[pet%]%s*hide") then UI.cbVisHidePet:SetChecked(true); end
    if string.find(driver, "%[pet%]%s*show") and string.find(driver, ";%s*hide") then UI.cbVisShowPet:SetChecked(true); end
    if string.find(driver, "%[possessbar%]%s*hide") then UI.cbVisHidePossess:SetChecked(true); end
    if string.find(driver, "%[vehicleui%]%s*hide") then UI.cbVisHideVehicleUI:SetChecked(true); end
end

local function BF_UI_ApplyVisibilityFromBox()
    local bar = BF_UI_GetSelectedBar();
    if not bar then return; end
    if BF_UI_IsStanceManagedBar(bar) then
        BF_UI_Print("This bar is managed by Stance Pages. Use the Stance tab, not raw visibility, for this bar.", 1, 0.82, 0);
        return;
    end
    BF_UI_Exec("-bar "..BF_UI_Quote(BF_UI_BarLabel(bar)).." -vismacro "..BF_UI_Quote(UI.visBox and UI.visBox:GetText() or ""));
end

local function BF_UI_CopyVisibilityFromBar()
    local bar = BF_UI_GetSelectedBar();
    local source = UI.visCopySourceBar;
    if not bar then BF_UI_Print("Select a destination bar first.", 1, 0.2, 0.2); return; end
    if BF_UI_IsStanceManagedBar(bar) then BF_UI_Print("Destination is stance-managed. Use the Stance tab for this bar.", 1, 0.82, 0); return; end
    if not source or source == "" then BF_UI_Print("Select a source bar first.", 1, 0.2, 0.2); return; end
    local sourceBar = BF_UI_FindBar(source);
    if not sourceBar or not sourceBar.BarSave then BF_UI_Print("Source bar not found: "..tostring(source), 1, 0.2, 0.2); return; end
    local driver = tostring(sourceBar.BarSave["VDriver"] or "");
    if UI.visBox then UI.visBox:SetText(driver); UI.visBox:SetTextColor(1, 1, 1); end
    BF_UI_SetVisibilityChecksFromDriver(driver);
    BF_UI_Print("Copied visibility from "..BF_UI_BarLabel(sourceBar)..". Click Apply Visibility to use it.");
end



-- v1.59.000: standalone ButtonForge keybind browser/editor.
-- This is intentionally BF-only: it edits ButtonForge button KeyBinding fields
-- through Button:SetKeyBind and never snapshots or rewrites the global WoW
-- keybinding table.
local BFKeybindGUI = {
    rows = {},
    data = {},
    selected = nil,
};

local function BF_UI_ButtonActionText(save)
    if type(save) ~= "table" then return "<empty>"; end
    local mode = save["Mode"];
    if not mode or mode == "" then return "<empty>"; end
    if mode == "spell" then
        return save["SpellNameRank"] or save["SpellName"] or (save["SpellId"] and ("Spell #"..tostring(save["SpellId"]))) or "Spell";
    elseif mode == "item" then
        return save["ItemName"] or (save["ItemId"] and ("Item #"..tostring(save["ItemId"]))) or "Item";
    elseif mode == "macro" then
        return save["MacroName"] or save["MacroText"] or "Macro";
    elseif mode == "companion" then
        return save["CompanionName"] or save["CompanionSpellName"] or "Companion";
    elseif mode == "equipmentset" or mode == "equipset" then
        return save["EquipmentSetName"] or save["SetName"] or "Equipment Set";
    elseif mode == "customaction" then
        return save["CustomActionName"] or "Custom Action";
    end
    return tostring(mode);
end

local function BF_UI_KeybindGUI_BarNames()
    local names = {"All bars"};
    local bars = Util and Util.ActiveBars;
    if type(bars) == "table" then
        for i = 1, #bars do table.insert(names, BF_UI_BarLabel(bars[i], i)); end
    end
    return names;
end

local function BF_UI_KeybindGUI_KeyText(key)
    if key and key ~= "" then return tostring(key); end
    return "<not bound>";
end

local function BF_UI_KeybindGUI_RowMatches(rec, search)
    search = string.lower(BF_UI_Trim(search or ""));
    if search == "" then return true; end
    local blob = string.lower(tostring(rec.BarName or "").." "..tostring(rec.Slot or "").." "..tostring(rec.Action or "").." "..tostring(rec.Key or ""));
    return string.find(blob, search, 1, true) ~= nil;
end

local function BF_UI_KeybindGUI_BuildData()
    BFKeybindGUI.data = {};
    local filter = UI.keybindGuiBar or "All bars";
    local search = UI.keybindGuiSearch or "";
    local bars = Util and Util.ActiveBars;
    if type(bars) ~= "table" then return; end
    for bi = 1, #bars do
        local bar = bars[bi];
        local barName = BF_UI_BarLabel(bar, bi);
        if filter == "All bars" or filter == barName then
            local buttons = bar and bar.Buttons;
            if type(buttons) == "table" then
                for slot = 1, #buttons do
                    local btn = buttons[slot];
                    local save = btn and btn.ButtonSave or {};
                    local rec = {
                        Bar = bar,
                        Button = btn,
                        BarIndex = bi,
                        BarName = barName,
                        Slot = slot,
                        Action = BF_UI_ButtonActionText(save),
                        Key = save and save["KeyBinding"] or nil,
                    };
                    if BF_UI_KeybindGUI_RowMatches(rec, search) then table.insert(BFKeybindGUI.data, rec); end
                end
            end
        end
    end
end

local BF_UI_KeybindGUI_UpdateRows;

local function BF_UI_KeybindGUI_MaxOffset()
    local numRows = BFKeybindGUI.numRows or 16;
    local count = (BFKeybindGUI.data and #BFKeybindGUI.data) or 0;
    return math.max(0, count - numRows);
end

local function BF_UI_KeybindGUI_SyncSlider(offset)
    local slider = BFKeybindGUI.slider;
    if not slider then return; end
    local maxOffset = BF_UI_KeybindGUI_MaxOffset();
    BFKeybindGUI.sliderChanging = true;
    slider:SetMinMaxValues(0, maxOffset);
    if slider.SetValueStep then slider:SetValueStep(1); end
    slider:SetValue(offset or 0);
    BFKeybindGUI.sliderChanging = false;
    if maxOffset > 0 then slider:Show(); else slider:Hide(); end
end

local function BF_UI_KeybindGUI_SetOffset(offset, noUpdate)
    offset = tonumber(offset) or 0;
    offset = math.floor(offset + 0.5);
    local maxOffset = BF_UI_KeybindGUI_MaxOffset();
    if offset < 0 then offset = 0; end
    if offset > maxOffset then offset = maxOffset; end
    BFKeybindGUI.offset = offset;
    BF_UI_KeybindGUI_SyncSlider(offset);
    if not noUpdate then BF_UI_KeybindGUI_UpdateRows(); end
end

local function BF_UI_KeybindGUI_ScrollBy(rows)
    local current = BFKeybindGUI.offset or 0;
    BF_UI_KeybindGUI_SetOffset(current + (tonumber(rows) or 0), false);
end

local function BF_UI_KeybindGUI_MouseWheel(delta)
    if delta and delta > 0 then BF_UI_KeybindGUI_ScrollBy(-3); else BF_UI_KeybindGUI_ScrollBy(3); end
end

BF_UI_KeybindGUI_UpdateRows = function()
    if not BFKeybindGUI.frame then return; end
    BF_UI_KeybindGUI_BuildData();
    local numRows = BFKeybindGUI.numRows or 16;
    local offset = BFKeybindGUI.offset or 0;
    local maxOffset = BF_UI_KeybindGUI_MaxOffset();
    if offset > maxOffset then offset = maxOffset; BFKeybindGUI.offset = offset; end
    BF_UI_KeybindGUI_SyncSlider(offset);
    for i = 1, numRows do
        local row = BFKeybindGUI.rows[i];
        local rec = BFKeybindGUI.data[offset + i];
        if row and rec then
            row.rec = rec;
            row:Show();
            row.barText:SetText(tostring(rec.BarName or ""));
            row.slotText:SetText(tostring(rec.Slot or ""));
            row.actionText:SetText(tostring(rec.Action or ""));
            row.keyText:SetText(BF_UI_KeybindGUI_KeyText(rec.Key));
            if rec.Key and rec.Key ~= "" then row.keyText:SetTextColor(0.7, 1, 0.35); else row.keyText:SetTextColor(0.55, 0.55, 0.55); end
        elseif row then
            row.rec = nil;
            row:Hide();
        end
    end
    if BFKeybindGUI.countText then
        BFKeybindGUI.countText:SetText(tostring(#BFKeybindGUI.data).." button row(s)");
    end
end

local function BF_UI_KeybindGUI_NormalizeInput(input)
    if not input then return nil; end
    if input == "UNKNOWN" or input == "LeftButton" or input == "RightButton" then return nil; end
    if input == "LSHIFT" or input == "RSHIFT" or input == "LCTRL" or input == "RCTRL" or input == "LALT" or input == "RALT" then return nil; end
    if input == "MiddleButton" then
        input = "BUTTON3";
    elseif string.find(input, "Button", 1, true) then
        input = string.upper(input);
    end
    if IsShiftKeyDown and IsShiftKeyDown() then input = "SHIFT-"..input; end
    if IsControlKeyDown and IsControlKeyDown() then input = "CTRL-"..input; end
    if IsAltKeyDown and IsAltKeyDown() then input = "ALT-"..input; end
    return input;
end

local function BF_UI_KeybindGUI_EndCapture()
    if BFKeybindGUI.capture then BFKeybindGUI.capture:Hide(); end
    BFKeybindGUI.selected = nil;
end

local function BF_UI_KeybindGUI_ApplyBinding(key)
    local rec = BFKeybindGUI.selected;
    if not rec or not rec.Button then BF_UI_KeybindGUI_EndCapture(); return; end
    if InCombatLockdown and InCombatLockdown() then
        BF_UI_Print("Cannot update ButtonForge keybinds during combat.", 1, 0.2, 0.2);
        BF_UI_KeybindGUI_EndCapture();
        return;
    end
    if rec.Button.SetKeyBind and rec.Button:SetKeyBind(key) then
        BF_UI_Print(tostring(rec.BarName).." slot "..tostring(rec.Slot)..": "..(key and key ~= "" and ("bound to "..tostring(key)) or "binding cleared"));
        if Util and Util.RefreshLiveButtonVisuals then Util.RefreshLiveButtonVisuals(true); end
    else
        BF_UI_Print("Could not update binding.", 1, 0.2, 0.2);
    end
    BF_UI_KeybindGUI_EndCapture();
    BF_UI_KeybindGUI_UpdateRows();
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end

local function BF_UI_KeybindGUI_StartCapture(rec)
    if not rec or not rec.Button then return; end
    if InCombatLockdown and InCombatLockdown() then
        BF_UI_Print("Cannot update ButtonForge keybinds during combat.", 1, 0.2, 0.2);
        return;
    end
    BFKeybindGUI.selected = rec;
    local c = BFKeybindGUI.capture;
    if not c then
        c = CreateFrame("Frame", "ButtonForgeKeybindCaptureFrame", UIParent);
        c:SetFrameStrata("FULLSCREEN_DIALOG");
        c:SetFrameLevel(3000);
        c:SetToplevel(true);
        c:SetAllPoints(UIParent);
        c:EnableMouse(true);
        c:EnableMouseWheel(true);
        c:EnableKeyboard(true);
        c:SetBackdrop({bgFile = "Interface\\ChatFrame\\ChatFrameBackground"});
        c:SetBackdropColor(0, 0, 0, 0.35);
        local box = CreateFrame("Frame", nil, c);
        box:SetWidth(420);
        box:SetHeight(110);
        box:SetPoint("CENTER", UIParent, "CENTER", 0, 0);
        box:SetBackdrop({
            bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
            tile = true, tileSize = 32, edgeSize = 24,
            insets = { left = 8, right = 8, top = 8, bottom = 8 }
        });
        box:SetBackdropColor(0.02, 0.02, 0.02, 0.9);
        c.text = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight");
        c.text:SetPoint("TOP", box, "TOP", 0, -22);
        c.text:SetWidth(380);
        c.text:SetJustifyH("CENTER");
        c.hint = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall");
        c.hint:SetPoint("TOP", c.text, "BOTTOM", 0, -14);
        c.hint:SetWidth(380);
        c.hint:SetJustifyH("CENTER");
        c.hint:SetText("Press a key or mouse button. ESC cancels. Backspace clears.");
        c:SetScript("OnKeyDown", function(self, input)
            if input == "ESCAPE" then BF_UI_KeybindGUI_EndCapture(); return; end
            if input == "BACKSPACE" or input == "DELETE" then BF_UI_KeybindGUI_ApplyBinding(nil); return; end
            if GetBindingFromClick and GetBindingFromClick(input) == "SCREENSHOT" then RunBinding("SCREENSHOT"); return; end
            local key = BF_UI_KeybindGUI_NormalizeInput(input);
            if key then BF_UI_KeybindGUI_ApplyBinding(key); end
        end);
        c:SetScript("OnMouseDown", function(self, button)
            local key = BF_UI_KeybindGUI_NormalizeInput(button);
            if key then BF_UI_KeybindGUI_ApplyBinding(key); end
        end);
        c:SetScript("OnMouseWheel", function(self, delta)
            if delta and delta > 0 then
                BF_UI_KeybindGUI_ApplyBinding(BF_UI_KeybindGUI_NormalizeInput("MOUSEWHEELUP"));
            else
                BF_UI_KeybindGUI_ApplyBinding(BF_UI_KeybindGUI_NormalizeInput("MOUSEWHEELDOWN"));
            end
        end);
        BFKeybindGUI.capture = c;
    end
    if c.text then c.text:SetText("Bind "..tostring(rec.BarName).." slot "..tostring(rec.Slot).."\n"..tostring(rec.Action or "")); end
    c:Show();
end

local function BF_UI_KeybindGUI_Clear(rec)
    if not rec or not rec.Button then return; end
    if InCombatLockdown and InCombatLockdown() then
        BF_UI_Print("Cannot clear ButtonForge keybinds during combat.", 1, 0.2, 0.2);
        return;
    end
    if rec.Button.SetKeyBind then rec.Button:SetKeyBind(nil); end
    if Util and Util.RefreshLiveButtonVisuals then Util.RefreshLiveButtonVisuals(true); end
    BF_UI_KeybindGUI_UpdateRows();
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end

local function BF_UI_BuildKeybindGUI()
    if BFKeybindGUI.frame then return; end
    local f = CreateFrame("Frame", "ButtonForgeKeybindGUIFrame", UIParent);
    f:SetWidth(840);
    f:SetHeight(540);
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0);
    f:SetFrameStrata("FULLSCREEN_DIALOG");
    -- v1.59.001: keep this standalone editor above the main BF GUI and
    -- above the faux-scroll hit area, otherwise rows/buttons can look visible
    -- but not receive clicks on some clients/UI scales.
    f:SetFrameLevel(1200);
    f:SetToplevel(true);
    f:SetMovable(true);
    f:EnableMouse(true);
    f:RegisterForDrag("LeftButton");
    f:SetScript("OnDragStart", f.StartMoving);
    f:SetScript("OnDragStop", f.StopMovingOrSizing);
    f:SetScript("OnHide", function() BF_UI_KeybindGUI_EndCapture(); end);
    f:Hide();
    f:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 }
    });
    -- Lighter backdrop so the menu does not feel like a dead/blocking overlay.
    f:SetBackdropColor(0.02, 0.02, 0.02, 0.58);
    f:SetBackdropBorderColor(0.55, 0.55, 0.55, 1);
    BFKeybindGUI.frame = f;

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge");
    title:SetPoint("TOP", f, "TOP", 0, -12);
    title:SetText("ButtonForge Keybinds");

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton");
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4);
    close:SetFrameLevel(f:GetFrameLevel() + 30);
    close:SetScript("OnClick", function() f:Hide(); end);

    BF_UI_CreateLabel(f, "Bar", 28, -52, "GameFontNormalSmall");
    BFKeybindGUI.barDrop = BF_UI_CreateDropDown(f, "ButtonForgeKeybindGUIBarDropDown", 190, 18, -70,
        BF_UI_KeybindGUI_BarNames,
        function() return UI.keybindGuiBar or "All bars"; end,
        function(item) UI.keybindGuiBar = item or "All bars"; BF_UI_KeybindGUI_SetOffset(0, true); BF_UI_KeybindGUI_UpdateRows(); end);

    BF_UI_CreateLabel(f, "Search", 250, -52, "GameFontNormalSmall");
    BFKeybindGUI.searchBox = BF_UI_CreateEditBox(f, 220, 250, -70, false);
    BFKeybindGUI.searchBox:SetScript("OnTextChanged", function(self)
        UI.keybindGuiSearch = self:GetText() or "";
        BF_UI_KeybindGUI_SetOffset(0, true);
        BF_UI_KeybindGUI_UpdateRows();
    end);
    if BFKeybindGUI.barDrop and BFKeybindGUI.barDrop.SetFrameLevel then BFKeybindGUI.barDrop:SetFrameLevel(f:GetFrameLevel() + 45); end
    if BFKeybindGUI.searchBox and BFKeybindGUI.searchBox.SetFrameLevel then BFKeybindGUI.searchBox:SetFrameLevel(f:GetFrameLevel() + 45); end

    local refreshButton = BF_UI_CreateButton(f, "Refresh", 82, 520, -70, function() BF_UI_KeybindGUI_UpdateRows(); end);
    refreshButton:SetFrameLevel(f:GetFrameLevel() + 45);
    local clearBFButton = BF_UI_CreateButton(f, "Clear BF", 82, 610, -70, function()
        if Util and Util.ClearCurrentKeybinds then Util.ClearCurrentKeybinds(); BF_UI_KeybindGUI_UpdateRows(); end
    end);
    clearBFButton:SetFrameLevel(f:GetFrameLevel() + 45);
    BFKeybindGUI.countText = BF_UI_CreateLabel(f, "0 button row(s)", 710, -74, "GameFontDisableSmall");

    BF_UI_CreateLabel(f, "Bar", 30, -110, "GameFontNormalSmall");
    BF_UI_CreateLabel(f, "Slot", 140, -110, "GameFontNormalSmall");
    BF_UI_CreateLabel(f, "Action", 190, -110, "GameFontNormalSmall");
    BF_UI_CreateLabel(f, "Key", 535, -110, "GameFontNormalSmall");

    local listFrame = CreateFrame("Frame", nil, f);
    listFrame:SetPoint("TOPLEFT", f, "TOPLEFT", 24, -130);
    listFrame:SetWidth(770);
    listFrame:SetHeight(360);
    listFrame:SetFrameLevel(f:GetFrameLevel() + 10);
    BFKeybindGUI.listFrame = listFrame;
    listFrame:EnableMouseWheel(true);
    listFrame:SetScript("OnMouseWheel", function(self, delta) BF_UI_KeybindGUI_MouseWheel(delta); end);

    -- v1.59.003: use an embedded real slider instead of the FauxScrollFrame
    -- scrollbar hanging outside the window. Mouse-wheel, row buttons, and dragging
    -- the thumb now all update the same row offset.
    local scroll = CreateFrame("Frame", "ButtonForgeKeybindGUIListHitFrame", listFrame);
    scroll:SetPoint("TOPLEFT", listFrame, "TOPLEFT", 0, 0);
    scroll:SetPoint("BOTTOMRIGHT", listFrame, "BOTTOMRIGHT", -28, 0);
    scroll:SetFrameLevel(f:GetFrameLevel() + 2);
    scroll:EnableMouseWheel(true);
    scroll:SetScript("OnMouseWheel", function(self, delta) BF_UI_KeybindGUI_MouseWheel(delta); end);
    BFKeybindGUI.scroll = scroll;
    BFKeybindGUI.numRows = 15;

    local slider = CreateFrame("Slider", "ButtonForgeKeybindGUIScrollBar", f, "UIPanelScrollBarTemplate");
    slider:SetPoint("TOPRIGHT", listFrame, "TOPRIGHT", -6, -14);
    slider:SetPoint("BOTTOMRIGHT", listFrame, "BOTTOMRIGHT", -6, 14);
    slider:SetFrameLevel(f:GetFrameLevel() + 35);
    -- v1.59.004: UIPanelScrollBarTemplate has a default OnValueChanged
    -- script that calls parent:SetVerticalScroll(value). This keybind window is
    -- not a ScrollFrame, so replace that script before the first SetValue call.
    slider:SetScript("OnValueChanged", function(self, value)
        if BFKeybindGUI.sliderChanging then return; end
        BF_UI_KeybindGUI_SetOffset(value or 0, false);
    end);
    slider:SetMinMaxValues(0, 0);
    if slider.SetValueStep then slider:SetValueStep(1); end
    slider:EnableMouseWheel(true);
    slider:SetScript("OnMouseWheel", function(self, delta) BF_UI_KeybindGUI_MouseWheel(delta); end);
    slider:SetValue(0);
    BFKeybindGUI.slider = slider;

    for i = 1, BFKeybindGUI.numRows do
        local row = CreateFrame("Button", nil, listFrame);
        row:SetWidth(730);
        row:SetHeight(22);
        row:SetFrameLevel(f:GetFrameLevel() + 20);
        row:SetPoint("TOPLEFT", listFrame, "TOPLEFT", 0, -((i - 1) * 24));
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD");
        row:EnableMouseWheel(true);
        row:SetScript("OnMouseWheel", function(self, delta) BF_UI_KeybindGUI_MouseWheel(delta); end);
        row.barText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
        row.barText:SetPoint("LEFT", row, "LEFT", 2, 0);
        row.barText:SetWidth(104);
        row.barText:SetJustifyH("LEFT");
        row.slotText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
        row.slotText:SetPoint("LEFT", row, "LEFT", 116, 0);
        row.slotText:SetWidth(34);
        row.slotText:SetJustifyH("LEFT");
        row.actionText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
        row.actionText:SetPoint("LEFT", row, "LEFT", 164, 0);
        row.actionText:SetWidth(335);
        row.actionText:SetJustifyH("LEFT");
        row.keyText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
        row.keyText:SetPoint("LEFT", row, "LEFT", 510, 0);
        row.keyText:SetWidth(116);
        row.keyText:SetJustifyH("LEFT");
        row.bindButton = CreateFrame("Button", nil, row, "UIPanelButtonTemplate");
        row.bindButton:SetWidth(52);
        row.bindButton:SetHeight(20);
        row.bindButton:SetFrameLevel(row:GetFrameLevel() + 5);
        row.bindButton:SetPoint("LEFT", row, "LEFT", 626, 0);
        row.bindButton:SetText("Bind");
        row.bindButton:SetScript("OnClick", function(self) BF_UI_KeybindGUI_StartCapture(self:GetParent().rec); end);
        row.bindButton:EnableMouseWheel(true);
        row.bindButton:SetScript("OnMouseWheel", function(self, delta) BF_UI_KeybindGUI_MouseWheel(delta); end);
        row.clearButton = CreateFrame("Button", nil, row, "UIPanelButtonTemplate");
        row.clearButton:SetWidth(52);
        row.clearButton:SetHeight(20);
        row.clearButton:SetFrameLevel(row:GetFrameLevel() + 5);
        row.clearButton:SetPoint("LEFT", row, "LEFT", 684, 0);
        row.clearButton:SetText("Clear");
        row.clearButton:SetScript("OnClick", function(self) BF_UI_KeybindGUI_Clear(self:GetParent().rec); end);
        row.clearButton:EnableMouseWheel(true);
        row.clearButton:SetScript("OnMouseWheel", function(self, delta) BF_UI_KeybindGUI_MouseWheel(delta); end);
        row:SetScript("OnDoubleClick", function(self) BF_UI_KeybindGUI_StartCapture(self.rec); end);
        BFKeybindGUI.rows[i] = row;
    end

    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall");
    hint:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 28, 22);
    hint:SetWidth(780);
    hint:SetJustifyH("LEFT");
    hint:SetText("Double-click a row or press Bind, then hit the new key. Backspace/Delete clears. This only edits ButtonForge keybinds.");

    f:SetScript("OnShow", function()
        if BFKeybindGUI.barDrop then UIDropDownMenu_SetText(BFKeybindGUI.barDrop, UI.keybindGuiBar or "All bars"); end
        if BFKeybindGUI.searchBox and not BFKeybindGUI.searchBox:HasFocus() then BFKeybindGUI.searchBox:SetText(UI.keybindGuiSearch or ""); end
        BF_UI_KeybindGUI_UpdateRows();
    end);
end

function ButtonForge_KeybindGUI_Show()
    BF_UI_BuildKeybindGUI();
    if ButtonForgeKeybindGUIFrame then
        ButtonForgeKeybindGUIFrame:Show();
        ButtonForgeKeybindGUIFrame:SetFrameLevel(1200);
        ButtonForgeKeybindGUIFrame:Raise();
        if BFKeybindGUI.barDrop then UIDropDownMenu_SetText(BFKeybindGUI.barDrop, UI.keybindGuiBar or "All bars"); end
        BF_UI_KeybindGUI_UpdateRows();
    end
end

function ButtonForge_KeybindGUI_Hide()
    if ButtonForgeKeybindGUIFrame then ButtonForgeKeybindGUIFrame:Hide(); end
end

local function BF_UI_BuildTools(page)
    BF_UI_CreateLabel(page, "Tools", 0, 0, "GameFontNormalLarge");
    BF_UI_CreateLabel(page, "Duplicate bars/groups, create presets, scan keybinds, import action bars, or run macro-library import helpers.", 0, -24, "GameFontHighlightSmall", 690);

    local dupPanel = BF_UI_CreatePanel(page, "Duplicate", 0, -58, 700, 178);
    BF_UI_CreateLabel(dupPanel, "Source bar", 12, -30, "GameFontNormalSmall");
    UI.toolDupBarDrop = BF_UI_CreateDropDown(dupPanel, "ButtonForgeFullUIToolDupBarDropDown", 170, -4, -48,
        BF_UI_GetBarNames,
        function() BF_UI_SelectFirstBarIfNeeded(); return UI.toolDupBar or UI.selectedBar; end,
        function(item) UI.toolDupBar = item; end);
    BF_UI_CreateLabel(dupPanel, "New bar name", 210, -30, "GameFontNormalSmall");
    UI.toolDupDestBox = BF_UI_CreateEditBox(dupPanel, 170, 210, -48, false);
    UI.cbToolCenterCopy = BF_UI_CreateCheck(dupPanel, "Center new copy", 410, -32, function(self) UI.toolCenterCopy = self:GetChecked() and true or false; end);
    BF_UI_CreateButton(dupPanel, "Duplicate Bar", 120, 560, -48, function()
        local src = UI.toolDupBar or UI.selectedBar;
        local dst = UI.toolDupDestBox and BF_UI_Trim(UI.toolDupDestBox:GetText()) or "";
        if dst == "" then dst = tostring(src or "Bar").." Copy"; end
        if BFUtil and BFUtil.DuplicateBar then BFUtil.DuplicateBar(src, dst, BF_UI_IsTemplateMode(), UI.toolCenterCopy and true or false); ButtonForge_FullUI_Refresh(); else BF_UI_Print("Duplicate helper is not loaded.", 1, 0.2, 0.2); end
    end);

    BF_UI_CreateLabel(dupPanel, "Copy mode", 410, -64, "GameFontNormalSmall");
    UI.toolModeDrop = BF_UI_CreateDropDown(dupPanel, "ButtonForgeFullUIToolModeDropDown", 150, 394, -82,
        function() return {"Full bar", "Template only"}; end,
        function() return UI.toolMode or "Full bar"; end,
        function(item) UI.toolMode = item; end);

    BF_UI_CreateLabel(dupPanel, "Source stance group", 12, -92, "GameFontNormalSmall");
    UI.toolGroupDrop = BF_UI_CreateDropDown(dupPanel, "ButtonForgeFullUIToolGroupDropDown", 170, -4, -110,
        BF_UI_GetStanceGroups,
        function() BF_UI_SelectFirstStanceIfNeeded(); return UI.toolGroup or UI.selectedStanceGroup; end,
        function(item) UI.toolGroup = item; end);
    BF_UI_CreateLabel(dupPanel, "New group name", 210, -92, "GameFontNormalSmall");
    UI.toolGroupDestBox = BF_UI_CreateEditBox(dupPanel, 170, 210, -110, false);
    BF_UI_CreateButton(dupPanel, "Duplicate Group", 132, 548, -110, function()
        local src = UI.toolGroup or UI.selectedStanceGroup;
        local dst = UI.toolGroupDestBox and BF_UI_Trim(UI.toolGroupDestBox:GetText()) or "";
        if dst == "" then dst = tostring(src or "Group").." Copy"; end
        if BFUtil and BFUtil.DuplicateStanceGroup then BFUtil.DuplicateStanceGroup(src, dst, BF_UI_IsTemplateMode(), UI.toolCenterCopy and true or false); ButtonForge_FullUI_Refresh(); else BF_UI_Print("Stance-group duplicate helper is not loaded.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateLabel(dupPanel, "Template only copies shape/settings. Full bar/group copies buttons too. Center new copy keeps the duplicate away from the source.", 12, -146, "GameFontDisableSmall", 660);

    local presetPanel = BF_UI_CreatePanel(page, "Bar presets", 0, -256, 700, 112);
    BF_UI_CreateLabel(presetPanel, "Preset", 12, -30, "GameFontNormalSmall");
    UI.toolPreset = UI.toolPreset or "12 horizontal";
    UI.toolPresetDrop = BF_UI_CreateDropDown(presetPanel, "ButtonForgeFullUIToolPresetDropDown", 190, -4, -48,
        function() return {
            "12 horizontal", "12 vertical", "6 horizontal", "8 horizontal", "10 horizontal",
            "2x4 utility", "2x5 utility", "2x6", "2x8 wide", "3x4",
            "3x6 grid", "4x4 square", "4x6 item grid", "5x5 big grid", "6x2 wide block",
            "Mount grid", "Profession bar", "Consumables", "Buff bar", "Druid stance group"
        }; end,
        function() return UI.toolPreset or "12 horizontal"; end,
        function(item) UI.toolPreset = item; end);
    BF_UI_CreateLabel(presetPanel, "Name", 230, -30, "GameFontNormalSmall");
    UI.toolPresetNameBox = BF_UI_CreateEditBox(presetPanel, 180, 230, -48, false);
    BF_UI_CreateButton(presetPanel, "Create Preset", 120, 440, -48, function()
        local name = UI.toolPresetNameBox and BF_UI_Trim(UI.toolPresetNameBox:GetText()) or "";
        if name == "" then name = UI.toolPreset or "Preset"; end
        if BFUtil and BFUtil.CreateBarPreset then BFUtil.CreateBarPreset(UI.toolPreset or "12 horizontal", name); ButtonForge_FullUI_Refresh(); else BF_UI_Print("Preset helper is not loaded.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateLabel(presetPanel, "Druid stance group creates a grouped overlay set immediately.", 12, -82, "GameFontDisableSmall", 650);

    local importPanel = BF_UI_CreatePanel(page, "Import Blizzard / Bartender action bar", 0, -386, 700, 236);
    BF_UI_CreateLabel(importPanel, "Source", 12, -30, "GameFontNormalSmall");
    UI.toolImportSource = UI.toolImportSource or "Raw Blizzard slots";
    UI.toolImportSourceDrop = BF_UI_CreateDropDown(importPanel, "ButtonForgeFullUIToolImportSourceDropDown", 220, 4, -48,
        function() return {"Raw Blizzard slots", "Visible Bartender/Blizzard"}; end,
        function() return UI.toolImportSource or "Raw Blizzard slots"; end,
        function(item) UI.toolImportSource = item; end);
    BF_UI_CreateLabel(importPanel, "Action bar", 270, -30, "GameFontNormalSmall");
    UI.toolActionBar = UI.toolActionBar or "1";
    UI.toolActionDrop = BF_UI_CreateDropDown(importPanel, "ButtonForgeFullUIToolActionDropDown", 100, 260, -48,
        function() return {"1","2","3","4","5","6","7","8","9","10"}; end,
        function() return UI.toolActionBar or "1"; end,
        function(item) UI.toolActionBar = item; end);
    UI.cbImportKeybinds = BF_UI_CreateCheck(importPanel, "Import keybinds", 412, -50, function(self) UI.importKeybinds = self:GetChecked() and true or false; end);
    BF_UI_CreateLabel(importPanel, "Destination bar", 12, -82, "GameFontNormalSmall");
    UI.toolActionDestBox = BF_UI_CreateEditBox(importPanel, 250, 12, -100, false);
    BF_UI_CreateButton(importPanel, "Import Action Bar", 150, 288, -100, function()
        local dst = UI.toolActionDestBox and BF_UI_Trim(UI.toolActionDestBox:GetText()) or "";
        if dst == "" then dst = "ActionBar"..tostring(UI.toolActionBar or "1"); end
        local source = (UI.toolImportSource == "Visible Bartender/Blizzard") and "visible" or "raw";
        if BFUtil and BFUtil.ImportActionBarToButtonForge then
            BFUtil.ImportActionBarToButtonForge(UI.toolActionBar or "1", dst, BF_UI_IsTemplateMode(), source, UI.importKeybinds and true or false, UI.toolImportCopyGeometry and true or false, UI.toolImportCenterCopy and true or false);
            ButtonForge_FullUI_Refresh();
        else
            BF_UI_Print("Action-bar import helper is not loaded.", 1, 0.2, 0.2);
        end
    end);
    UI.cbToolImportCopyGeometry = BF_UI_CreateCheck(importPanel, "Copy source bar position/size", 12, -132, function(self)
        UI.toolImportCopyGeometry = self:GetChecked() and true or false;
        if UI.toolImportCopyGeometry and UI.cbToolImportCenterCopy then
            UI.toolImportCenterCopy = false;
            UI.cbToolImportCenterCopy:SetChecked(false);
            BF_UI_Print("Copy source bar position/size enabled; Center new copy was disabled because source geometry wins.", 1, 0.82, 0.2);
        end
    end);
    UI.cbToolImportCenterCopy = BF_UI_CreateCheck(importPanel, "Center new copy", 260, -132, function(self)
        UI.toolImportCenterCopy = self:GetChecked() and true or false;
        if UI.toolImportCenterCopy and UI.toolImportCopyGeometry and UI.cbToolImportCopyGeometry then
            UI.toolImportCopyGeometry = false;
            UI.cbToolImportCopyGeometry:SetChecked(false);
            BF_UI_Print("Center new copy enabled; Copy source bar position/size was disabled.", 1, 0.82, 0.2);
        end
    end);
    BF_UI_CreateLabel(importPanel, "Raw imports fixed Blizzard action slots 1-120. Visible imports the currently displayed Bartender/Blizzard button actions when possible.", 12, -170, "GameFontDisableSmall", 650);
    BF_UI_CreateLabel(importPanel, "Copy source position/size tries to match visible Bartender/Blizzard geometry: position, scale, rows/cols, and gap. Center new copy affects only newly-created destination bars.", 12, -194, "GameFontDisableSmall", 650);

    local macroImportPanel = BF_UI_CreatePanel(page, "Macro import tools", 0, -644, 700, 174);
    BF_UI_CreateLabel(macroImportPanel, "Separate quick import helpers for ButtonForge's global Macro Library. Open the Macro Manager for preview, raw cache paste, folders, or export strings.", 12, -30, "GameFontHighlightSmall", 660);
    BF_UI_CreateButton(macroImportPanel, "Open Manager", 116, 12, -62, function()
        if ButtonForge_OpenBFMacroManager then ButtonForge_OpenBFMacroManager(); else BF_UI_Print("Macro Manager is not loaded.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateButton(macroImportPanel, "Blizzard /macro", 126, 140, -62, function()
        if BF_UI_BFMacroInCombatBlocked() then return; end
        local fn = function() if BFUtil and BFUtil.ImportAllBlizzardMacrosToBFMacros then BFUtil.ImportAllBlizzardMacrosToBFMacros(); ButtonForge_FullUI_Refresh(); end end
        if ButtonForge_BFMacroConfirmAction then ButtonForge_BFMacroConfirmAction("Import all Blizzard /macro entries into the global ButtonForge macro library?", fn); else fn(); end
    end);
    BF_UI_CreateButton(macroImportPanel, "SuperDuperMacro", 142, 278, -62, function()
        if BF_UI_BFMacroInCombatBlocked() then return; end
        local fn = function() if BFUtil and BFUtil.ImportSuperDuperMacroToBFMacros then BFUtil.ImportSuperDuperMacroToBFMacros(); ButtonForge_FullUI_Refresh(); end end
        if ButtonForge_BFMacroConfirmAction then ButtonForge_BFMacroConfirmAction("Import loaded SuperDuperMacro saved data into the global ButtonForge macro library?", fn); else fn(); end
    end);
    BF_UI_CreateButton(macroImportPanel, "MacroBank", 104, 432, -62, function()
        if BF_UI_BFMacroInCombatBlocked() then return; end
        local fn = function() if BFUtil and BFUtil.ImportMacroBankToBFMacros then BFUtil.ImportMacroBankToBFMacros(); ButtonForge_FullUI_Refresh(); end end
        if ButtonForge_BFMacroConfirmAction then ButtonForge_BFMacroConfirmAction("Import loaded MacroBank saved data into the global ButtonForge macro library?", fn); else fn(); end
    end);
    BF_UI_CreateButton(macroImportPanel, "Raw Cache Paste", 126, 548, -62, function()
        if ButtonForge_OpenBFMacroManager then ButtonForge_OpenBFMacroManager(); else BF_UI_Print("Macro Manager is not loaded.", 1, 0.2, 0.2); end
    end);
    local macroUndo = BF_UI_CreateButton(macroImportPanel, "Undo Change", 108, 12, -108, function()
        if BF_UI_BFMacroInCombatBlocked() then return; end
        if BFUtil and BFUtil.UndoBFMacroLibraryImport then BFUtil.UndoBFMacroLibraryImport(); ButtonForge_FullUI_Refresh(); end
    end);
    BF_UI_Tooltip(macroUndo, "Undo macro-library change", "Can undo: Blizzard macro imports, SuperDuperMacro imports, MacroBank imports, raw macros-cache.txt paste imports, ButtonForge macro-string imports, and Delete All macros while that history entry is still available.");
    local macroRedo = BF_UI_CreateButton(macroImportPanel, "Redo", 72, 130, -108, function()
        if BF_UI_BFMacroInCombatBlocked() then return; end
        if BFUtil and BFUtil.RedoBFMacroLibraryImport then BFUtil.RedoBFMacroLibraryImport(); ButtonForge_FullUI_Refresh(); end
    end);
    BF_UI_Tooltip(macroRedo, "Redo macro-library change", "Can redo the most recently undone macro-library change from the same history: imports and Delete All macros while still available.");
    BF_UI_CreateLabel(macroImportPanel, "External addon imports require their saved-variable tables to be loaded in-game. Raw cache paste lives in the Macro Manager.", 220, -112, "GameFontDisableSmall", 450);

    local keyPanel = BF_UI_CreatePanel(page, "Keybind manager / setup report", 0, -842, 700, 244);
    BF_UI_CreateButton(keyPanel, "Scan Conflicts", 122, 12, -34, function()
        if BFUtil and BFUtil.ScanKeybindConflicts then BFUtil.ScanKeybindConflicts(); else BF_UI_Print("Keybind scanner is not loaded.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateButton(keyPanel, "Keybind Report", 122, 144, -34, function()
        if BFUtil and BFUtil.KeybindReport then BFUtil.KeybindReport(); else BF_UI_Print("Keybind report helper is not loaded.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateButton(keyPanel, "Clear Unsafe", 112, 276, -34, function()
        if BFUtil and BFUtil.ClearUnsafeKeybindConflicts then BFUtil.ClearUnsafeKeybindConflicts(); else BF_UI_Print("Keybind clear helper is not loaded.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateButton(keyPanel, "Export Setup Report", 152, 398, -34, function()
        if BFUtil and BFUtil.ExportSetupReport then BFUtil.ExportSetupReport(); else BF_UI_Print("Setup report helper is not loaded.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateButton(keyPanel, "Open Keybind GUI", 136, 560, -34, function()
        if ButtonForge_KeybindGUI_Show then ButtonForge_KeybindGUI_Show(); else BF_UI_Print("Keybind GUI is not loaded.", 1, 0.2, 0.2); end
    end);

    BF_UI_CreateLabel(keyPanel, "BF keybind profile", 12, -82, "GameFontNormalSmall");
    UI.keybindProfileDrop = BF_UI_CreateDropDown(keyPanel, "ButtonForgeFullUIKeybindProfileDropDown", 190, 2, -100,
        BF_UI_GetKeybindProfileNames,
        function() BF_UI_SelectFirstKeybindProfileIfNeeded(); return UI.keybindProfile; end,
        function(item) UI.keybindProfile = item; if UI.keybindProfileBox then BF_UI_SetEditText(UI.keybindProfileBox, item); end end);
    BF_UI_CreateLabel(keyPanel, "Name", 232, -82, "GameFontNormalSmall");
    UI.keybindProfileBox = BF_UI_CreateEditBox(keyPanel, 170, 232, -100, false);
    BF_UI_CreateButton(keyPanel, "Save BF Keys", 112, 422, -100, function()
        local name = UI.keybindProfileBox and BF_UI_Trim(UI.keybindProfileBox:GetText()) or "";
        if name == "" then name = UI.keybindProfile or ""; end
        if BFUtil and BFUtil.SaveKeybindProfile then BFUtil.SaveKeybindProfile(name); UI.keybindProfile = name; ButtonForge_FullUI_Refresh(); else BF_UI_Print("Keybind profile helper is not loaded.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateButton(keyPanel, "Load BF Keys", 112, 544, -100, function()
        local name = UI.keybindProfileBox and BF_UI_Trim(UI.keybindProfileBox:GetText()) or "";
        if name == "" then name = UI.keybindProfile or ""; end
        if BFUtil and BFUtil.LoadKeybindProfile then BFUtil.LoadKeybindProfile(name); ButtonForge_FullUI_Refresh(); else BF_UI_Print("Keybind profile helper is not loaded.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateButton(keyPanel, "Delete", 80, 422, -130, function()
        local name = UI.keybindProfileBox and BF_UI_Trim(UI.keybindProfileBox:GetText()) or "";
        if name == "" then name = UI.keybindProfile or ""; end
        if BFUtil and BFUtil.DeleteKeybindProfile then BFUtil.DeleteKeybindProfile(name); UI.keybindProfile = nil; ButtonForge_FullUI_Refresh(); else BF_UI_Print("Keybind profile helper is not loaded.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateButton(keyPanel, "List", 80, 512, -130, function()
        if BFUtil and BFUtil.ListKeybindProfiles then BFUtil.ListKeybindProfiles(); else BF_UI_Print("Keybind profile helper is not loaded.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateButton(keyPanel, "Clear BF", 82, 606, -130, function()
        if BFUtil and BFUtil.ClearCurrentKeybinds then BFUtil.ClearCurrentKeybinds(); ButtonForge_FullUI_Refresh(); else BF_UI_Print("Keybind profile helper is not loaded.", 1, 0.2, 0.2); end
    end);

    BF_UI_CreateButton(keyPanel, "Open Dual Spec", 120, 12, -166, function() BF_UI_ShowTab("DualSpec"); end);
    BF_UI_CreateLabel(keyPanel, "Dual-spec keybind auto-load lives in the Dual Spec tab. Tools now stays focused on generic BF keybind maintenance and reports.", 146, -170, "GameFontDisableSmall", 520);
    BF_UI_CreateLabel(keyPanel, "BF key profiles save/load only ButtonForge button keybinds, matching by bar name + slot. They do not touch Blizzard/Bartender global keybinds.", 12, -204, "GameFontDisableSmall", 660);
    BF_UI_CreateLabel(keyPanel, "Reused keys inside one stance group are OK. Reports are stored in ButtonForgeGlobalSettings.LastKeybindReport / LastSetupReport.", 12, -226, "GameFontDisableSmall", 660);

end

local function BF_UI_BuildDualSpec(page)
    BF_UI_CreateLabel(page, "Dual Spec", 0, 0, "GameFontNormalLarge");
    BF_UI_CreateLabel(page, "Central place for spec-aware ButtonForge behavior: visibility, per-spec buttons, per-spec layout, and BF keybind auto-load.", 0, -24, "GameFontHighlightSmall", 760);
    local statusPanel = BF_UI_CreatePanel(page, "Status", 0, -58, 760, 86);
    UI.dualSpecStatusText = BF_UI_CreateLabel(statusPanel, "", 12, -30, "GameFontHighlightSmall", 720);
    BF_UI_CreateButton(statusPanel, "Refresh", 86, 12, -58, function() ButtonForge_FullUI_Refresh(); end);
    BF_UI_CreateButton(statusPanel, "Apply Keys", 104, 108, -58, function() if BFUtil and BFUtil.ApplyDualSpecKeybindProfile then BFUtil.ApplyDualSpecKeybindProfile(true,"manual"); end end);
    BF_UI_CreateButton(statusPanel, "Apply Buttons", 118, 222, -58, function() if BFUtil and BFUtil.ApplyDualSpecButtons then BFUtil.ApplyDualSpecButtons(true,"manual"); end ButtonForge_FullUI_Refresh(); end);
    BF_UI_CreateButton(statusPanel, "Apply Layout", 112, 350, -58, function() if BFUtil and BFUtil.ApplyDualSpecLayouts then BFUtil.ApplyDualSpecLayouts(true,"manual"); end ButtonForge_FullUI_Refresh(); end);

    local barPanel = BF_UI_CreatePanel(page, "Selected bar dual-spec behavior", 0, -156, 760, 292);
    BF_UI_CreateLabel(barPanel, "Bar", 12, -30, "GameFontNormalSmall");
    UI.dualSpecBarDrop = BF_UI_CreateDropDown(barPanel, "ButtonForgeFullUIDualSpecBarDropDown", 180, 0, -48, BF_UI_GetBarNames, function() local bar=BF_UI_GetDualSpecBar(); return bar and BF_UI_BarLabel(bar) or UI.dualSpecBar; end, function(item) UI.dualSpecBar=item; UI.selectedBar=item; end);
    BF_UI_CreateLabel(barPanel, "Visibility", 218, -30, "GameFontNormalSmall");
    UI.dualSpecBehaviorDrop = BF_UI_CreateDropDown(barPanel, "ButtonForgeFullUIDualSpecBehaviorDropDown", 170, 206, -48, function() return {"Shared between specs", "Show only in Spec 1", "Show only in Spec 2", "Hidden in both specs"}; end, function() return BF_UI_GetSelectedSpecBehavior(); end, function(item) BF_UI_SetSelectedSpecBehavior(item); end);
    BF_UI_CreateLabel(barPanel, "Buttons", 402, -30, "GameFontNormalSmall");
    UI.dualSpecContentDrop = BF_UI_CreateDropDown(barPanel, "ButtonForgeFullUIDualSpecContentDropDown", 132, 390, -48, function() return {"Shared buttons", "Different buttons per spec"}; end, function() return BF_UI_GetSelectedButtonContentBehavior(); end, function(item) BF_UI_SetSelectedButtonContentBehavior(item); end);
    BF_UI_CreateLabel(barPanel, "Layout", 560, -30, "GameFontNormalSmall");
    UI.dualSpecLayoutDrop = BF_UI_CreateDropDown(barPanel, "ButtonForgeFullUIDualSpecLayoutDropDown", 150, 548, -48, function() return {"Shared layout", "Different layout per spec"}; end, function() return BF_UI_GetSelectedLayoutBehavior(); end, function(item) BF_UI_SetSelectedLayoutBehavior(item); end);
    UI.cbDualHideSpec1 = BF_UI_CreateCheck(barPanel, "Hide in Spec 1", 12, -88, function(self) local bar=BF_UI_GetDualSpecBar(); if bar then UI.selectedBar=BF_UI_BarLabel(bar); BF_UI_ApplyBarToggle("-hidespec1", self:GetChecked()); end end);
    UI.cbDualHideSpec2 = BF_UI_CreateCheck(barPanel, "Hide in Spec 2", 172, -88, function(self) local bar=BF_UI_GetDualSpecBar(); if bar then UI.selectedBar=BF_UI_BarLabel(bar); BF_UI_ApplyBarToggle("-hidespec2", self:GetChecked()); end end);
    BF_UI_CreateButton(barPanel, "Shared", 84, 356, -88, function() BF_UI_SetSelectedSpecBehavior("Shared between specs"); end);
    BF_UI_CreateButton(barPanel, "Only Spec 1", 104, 448, -88, function() BF_UI_SetSelectedSpecBehavior("Show only in Spec 1"); end);
    BF_UI_CreateButton(barPanel, "Only Spec 2", 104, 560, -88, function() BF_UI_SetSelectedSpecBehavior("Show only in Spec 2"); end);
    UI.dualSpecBarNote = BF_UI_CreateLabel(barPanel, "", 12, -128, "GameFontDisableSmall", 720);
    UI.dualSpecBarDetailNote = BF_UI_CreateLabel(barPanel, "", 12, -152, "GameFontDisableSmall", 720);
    UI.dualSpecBarLastNote = BF_UI_CreateLabel(barPanel, "", 12, -176, "GameFontDisableSmall", 720);
    BF_UI_CreateLabel(barPanel, "Visibility show/hide only. Buttons swap actions only. Layout swaps position/shape/options only.", 12, -210, "GameFontDisableSmall", 720);
    BF_UI_CreateLabel(barPanel, "Keybinds stay managed by BF keybind profiles / dual-spec BF keybinds.", 12, -232, "GameFontDisableSmall", 720);

    local buttonsPanel = BF_UI_CreatePanel(page, "Spec-specific buttons", 0, -468, 760, 184);
    BF_UI_CreateButton(buttonsPanel, "Copy Current -> Spec 1", 168, 12, -34, function() BF_UI_CopyCurrentButtonsToSpec(1); end);
    BF_UI_CreateButton(buttonsPanel, "Copy Current -> Spec 2", 168, 192, -34, function() BF_UI_CopyCurrentButtonsToSpec(2); end);
    BF_UI_CreateButton(buttonsPanel, "Spec 1 -> Spec 2", 130, 382, -34, function() BF_UI_CopySpecButtons(1,2); end);
    BF_UI_CreateButton(buttonsPanel, "Spec 2 -> Spec 1", 130, 522, -34, function() BF_UI_CopySpecButtons(2,1); end);
    BF_UI_CreateButton(buttonsPanel, "Apply Current Spec", 140, 12, -72, function() if BFUtil and BFUtil.ApplyDualSpecButtons then BFUtil.ApplyDualSpecButtons(true,"manual"); end ButtonForge_FullUI_Refresh(); end);
    BF_UI_CreateButton(buttonsPanel, "Reset to Shared Buttons", 178, 164, -72, BF_UI_ResetSelectedSpecButtons);
    BF_UI_CreateButton(buttonsPanel, "Button Report", 118, 354, -72, function() if BFUtil and BFUtil.DualSpecButtonsReport then BFUtil.DualSpecButtonsReport(); end end);
    UI.dualSpecButtonsNote = BF_UI_CreateLabel(buttonsPanel, "", 12, -112, "GameFontDisableSmall", 720);
    BF_UI_CreateLabel(buttonsPanel, "Different buttons per spec stores actions only. Same bar layout unless Different layout per spec is also enabled.", 12, -140, "GameFontDisableSmall", 720);

    local layoutPanel = BF_UI_CreatePanel(page, "Spec-specific layout", 0, -664, 760, 184);
    BF_UI_CreateButton(layoutPanel, "Copy Current -> Spec 1", 168, 12, -34, function() BF_UI_CopyCurrentLayoutToSpec(1); end);
    BF_UI_CreateButton(layoutPanel, "Copy Current -> Spec 2", 168, 192, -34, function() BF_UI_CopyCurrentLayoutToSpec(2); end);
    BF_UI_CreateButton(layoutPanel, "Spec 1 -> Spec 2", 130, 382, -34, function() BF_UI_CopySpecLayout(1,2); end);
    BF_UI_CreateButton(layoutPanel, "Spec 2 -> Spec 1", 130, 522, -34, function() BF_UI_CopySpecLayout(2,1); end);
    BF_UI_CreateButton(layoutPanel, "Apply Current Layout", 150, 12, -72, function() if BFUtil and BFUtil.ApplyDualSpecLayouts then BFUtil.ApplyDualSpecLayouts(true,"manual"); end ButtonForge_FullUI_Refresh(); end);
    BF_UI_CreateButton(layoutPanel, "Reset to Shared Layout", 176, 174, -72, BF_UI_ResetSelectedSpecLayout);
    BF_UI_CreateButton(layoutPanel, "Layout Report", 118, 362, -72, function() if BFUtil and BFUtil.DualSpecLayoutReport then BFUtil.DualSpecLayoutReport(); end end);
    UI.dualSpecLayoutNote = BF_UI_CreateLabel(layoutPanel, "", 12, -112, "GameFontDisableSmall", 720);
    BF_UI_CreateLabel(layoutPanel, "Per-spec layout stores position, scale, rows/columns, gap, alpha, lock/grid/empty behavior, tooltips, macro text, and keybind text toggles.", 12, -140, "GameFontDisableSmall", 720);

    local keyPanel = BF_UI_CreatePanel(page, "Dual spec BF keybinds", 0, -860, 760, 178);
    UI.cbDualSpecKeybinds = BF_UI_CreateCheck(keyPanel, "Auto-load by spec", 12, -32, function(self) if BFUtil and BFUtil.SetDualSpecKeybindEnabled then BFUtil.SetDualSpecKeybindEnabled(self:GetChecked()); end ButtonForge_FullUI_Refresh(); end);
    BF_UI_CreateLabel(keyPanel, "Spec 1 BF key profile", 232, -30, "GameFontNormalSmall");
    UI.dualSpec1KeyDrop = BF_UI_CreateDropDown(keyPanel, "ButtonForgeFullUIDualSpec1KeyDropDown", 170, 218, -48, BF_UI_GetKeybindProfileNamesWithNone, function() return BF_UI_GetDualSpecKeybindProfile(1); end, function(item) BF_UI_SetDualSpecKeybindProfile(1,item); end);
    BF_UI_CreateLabel(keyPanel, "Spec 2 BF key profile", 432, -30, "GameFontNormalSmall");
    UI.dualSpec2KeyDrop = BF_UI_CreateDropDown(keyPanel, "ButtonForgeFullUIDualSpec2KeyDropDown", 170, 418, -48, BF_UI_GetKeybindProfileNamesWithNone, function() return BF_UI_GetDualSpecKeybindProfile(2); end, function(item) BF_UI_SetDualSpecKeybindProfile(2,item); end);
    BF_UI_CreateButton(keyPanel, "Apply Current", 112, 12, -78, function() if BFUtil and BFUtil.ApplyDualSpecKeybindProfile then BFUtil.ApplyDualSpecKeybindProfile(true,"manual"); end end);
    BF_UI_CreateButton(keyPanel, "Open Key Tools", 112, 134, -78, function() BF_UI_ShowTab("Tools"); end);
    BF_UI_CreateLabel(keyPanel, "Keybind auto-load swaps only BF keybind profiles. It does not touch global Blizzard/Bartender bindings.", 12, -116, "GameFontDisableSmall", 720);

    local toolsPanel = BF_UI_CreatePanel(page, "Bulk tools / safety", 0, -1050, 760, 148);
    BF_UI_CreateButton(toolsPanel, "Selected Report", 124, 12, -34, BF_UI_PrintSelectedDualSpecReport);
    BF_UI_CreateButton(toolsPanel, "All Dual Spec Report", 152, 148, -34, BF_UI_PrintDualSpecBarReport);
    BF_UI_CreateButton(toolsPanel, "Make Visibility Shared", 168, 312, -34, function() StaticPopup_Show("BUTTONFORGE_DUALSPEC_VIS_SHARED"); end);
    BF_UI_CreateButton(toolsPanel, "Setup Report", 112, 492, -34, function() if BFUtil and BFUtil.ExportSetupReport then BFUtil.ExportSetupReport(); end end);
    BF_UI_CreateLabel(toolsPanel, "Make Visibility Shared only clears Hide Spec 1 / Hide Spec 2. It does not delete per-spec button/layout snapshots.", 12, -74, "GameFontDisableSmall", 720);
    BF_UI_CreateLabel(toolsPanel, "Button/layout swaps are blocked in combat and delayed until combat ends. Profile save/export syncs active snapshots.", 12, -96, "GameFontDisableSmall", 720);
end

local function BF_UI_BuildBars(page)
    BF_UI_CreateLabel(page, "Bars", 0, 0, "GameFontNormalLarge");

    local selectPanel = BF_UI_CreatePanel(page, "Selected bar", 0, -28, 660, 82);
    UI.barDrop = BF_UI_CreateDropDown(selectPanel, "ButtonForgeFullUIBarDropDown", 190, -10, -24,
        BF_UI_GetBarNames,
        function() BF_UI_SelectFirstBarIfNeeded(); return UI.selectedBar; end,
        function(item) UI.selectedBar = item; end);
    BF_UI_CreateButton(selectPanel, "Create", 78, 230, -24, function() StaticPopup_Show("BUTTONFORGE_BAR_CREATE"); end);
    BF_UI_CreateButton(selectPanel, "Rename", 78, 316, -24, function() if UI.selectedBar then StaticPopup_Show("BUTTONFORGE_BAR_RENAME"); else BF_UI_Print("Select a bar first.", 1, 0.2, 0.2); end end);
    BF_UI_CreateButton(selectPanel, "Destroy", 78, 402, -24, function() if UI.selectedBar then StaticPopup_Show("BUTTONFORGE_BAR_DESTROY"); else BF_UI_Print("Select a bar first.", 1, 0.2, 0.2); end end);
    BF_UI_CreateButton(selectPanel, "Info", 58, 488, -24, function() local bar = BF_UI_GetSelectedBar(); if bar then BF_UI_Exec("-bar "..BF_UI_Quote(BF_UI_BarLabel(bar)).." -info"); end end);
    UI.barNote = BF_UI_CreateLabel(selectPanel, "", 10, -56, "GameFontDisableSmall", 620);

    local layoutPanel = BF_UI_CreatePanel(page, "Layout", 0, -122, 660, 98);
    BF_UI_CreateLabel(layoutPanel, "Rows", 12, -32, "GameFontNormalSmall");
    UI.rowsBox = BF_UI_CreateEditBox(layoutPanel, 58, 12, -50, true);
    BF_UI_CreateLabel(layoutPanel, "Columns", 88, -32, "GameFontNormalSmall");
    UI.colsBox = BF_UI_CreateEditBox(layoutPanel, 66, 88, -50, true);
    BF_UI_CreateLabel(layoutPanel, "Scale", 174, -32, "GameFontNormalSmall");
    UI.scaleBox = BF_UI_CreateEditBox(layoutPanel, 66, 174, -50, true);
    BF_UI_CreateLabel(layoutPanel, "Gap", 260, -32, "GameFontNormalSmall");
    UI.gapBox = BF_UI_CreateEditBox(layoutPanel, 58, 260, -50, true);
    BF_UI_CreateLabel(layoutPanel, "Alpha", 336, -32, "GameFontNormalSmall");
    UI.alphaBox = BF_UI_CreateEditBox(layoutPanel, 66, 336, -50, true);
    BF_UI_CreateButton(layoutPanel, "Apply Layout", 104, 430, -50, BF_UI_ApplyBarFields);
    BF_UI_CreateLabel(layoutPanel, "Scale 0.2-3   Gap 0-64   Alpha 0-1", 12, -78, "GameFontDisableSmall", 620);

    local posPanel = BF_UI_CreatePanel(page, "Position", 0, -232, 660, 132);
    BF_UI_CreateLabel(posPanel, "X / Left", 12, -32, "GameFontNormalSmall");
    UI.posXBox = BF_UI_CreateEditBox(posPanel, 86, 12, -50, false);
    BF_UI_CreateLabel(posPanel, "Y / Top", 112, -32, "GameFontNormalSmall");
    UI.posYBox = BF_UI_CreateEditBox(posPanel, 86, 112, -50, false);
    BF_UI_CreateButton(posPanel, "Apply Position", 120, 220, -50, BF_UI_ApplyBarPositionFields);
    BF_UI_CreateButton(posPanel, "Center H", 78, 354, -50, function() BF_UI_CenterBar(true, false); end);
    BF_UI_CreateButton(posPanel, "Center V", 78, 440, -50, function() BF_UI_CenterBar(false, true); end);
    BF_UI_CreateButton(posPanel, "Reset", 62, 526, -50, BF_UI_ResetBarPosition);
    BF_UI_CreateButton(posPanel, "X -1", 52, 12, -86, function() BF_UI_NudgeBar(-1, 0); end);
    BF_UI_CreateButton(posPanel, "X +1", 52, 70, -86, function() BF_UI_NudgeBar(1, 0); end);
    BF_UI_CreateButton(posPanel, "Y -1", 52, 142, -86, function() BF_UI_NudgeBar(0, -1); end);
    BF_UI_CreateButton(posPanel, "Y +1", 52, 200, -86, function() BF_UI_NudgeBar(0, 1); end);
    BF_UI_CreateButton(posPanel, "X -10", 58, 280, -86, function() BF_UI_NudgeBar(-10, 0); end);
    BF_UI_CreateButton(posPanel, "X +10", 58, 344, -86, function() BF_UI_NudgeBar(10, 0); end);
    BF_UI_CreateButton(posPanel, "Y -10", 58, 424, -86, function() BF_UI_NudgeBar(0, -10); end);
    BF_UI_CreateButton(posPanel, "Y +10", 58, 488, -86, function() BF_UI_NudgeBar(0, 10); end);
    BF_UI_CreateLabel(posPanel, "Coordinates use ButtonForge's saved TOPLEFT point: X from the left edge, Y from the bottom edge. Use Alt-drag for whole stance groups.", 12, -112, "GameFontDisableSmall", 620);

    local optionsPanel = BF_UI_CreatePanel(page, "Options", 0, -376, 660, 128);
    UI.cbTooltips = BF_UI_CreateCheck(optionsPanel, "Tooltips", 10, -28, function(self) BF_UI_ApplyBarToggle("-tooltips", self:GetChecked()); end);
    UI.cbLocked = BF_UI_CreateCheck(optionsPanel, "Buttons locked", 170, -28, function(self) BF_UI_ApplyBarToggle("-lockbuttons", self:GetChecked()); end);
    UI.cbEmpty = BF_UI_CreateCheck(optionsPanel, "Hide empty buttons", 360, -28, function(self) BF_UI_ApplyBarToggle("-emptybuttons", not self:GetChecked()); end);
    UI.cbMacroText = BF_UI_CreateCheck(optionsPanel, "Macro text", 10, -62, function(self) BF_UI_ApplyBarToggle("-macrotext", self:GetChecked()); end);
    UI.cbKeyText = BF_UI_CreateCheck(optionsPanel, "Keybind text", 170, -62, function(self) BF_UI_ApplyBarToggle("-keybindtext", self:GetChecked()); end);
    UI.cbHideVehicle = BF_UI_CreateCheck(optionsPanel, "Hide in vehicle", 360, -62, function(self) BF_UI_ApplyBarToggle("-hidevehicle", self:GetChecked()); end);
    UI.cbHideSpec1 = BF_UI_CreateCheck(optionsPanel, "Hide Spec 1", 10, -96, function(self) BF_UI_ApplyBarToggle("-hidespec1", self:GetChecked()); end);
    UI.cbHideSpec2 = BF_UI_CreateCheck(optionsPanel, "Hide Spec 2", 170, -96, function(self) BF_UI_ApplyBarToggle("-hidespec2", self:GetChecked()); end);

    BF_UI_CreateButtonTextStyleSection(page, 0, -516, 660);
    BF_UI_CreateButtonTextColorSection(page, 0, -736, 660);
    BF_UI_CreateNativeCooldownTextSection(page, 0, -1158, 660);

    local visPanel = BF_UI_CreatePanel(page, "Visibility macro / state driver", 0, -1254, 660, 104);
    UI.visBox = BF_UI_CreateEditBox(visPanel, 440, 12, -32, false);
    UI.visApply = BF_UI_CreateButton(visPanel, "Apply Visibility", 130, 466, -32, BF_UI_ApplyVisibilityFromBox);
    BF_UI_CreateLabel(visPanel, "Examples: show    |    hide    |    [combat] show; hide    |    [stance:5] show; hide", 12, -64, "GameFontDisableSmall", 620);
    BF_UI_CreateLabel(visPanel, "Manual text overrides the checkboxes below. Stance-managed bars use the Stance tab instead.", 12, -84, "GameFontDisableSmall", 620);

    local advPanel = BF_UI_CreatePanel(page, "Visibility advanced presets", 0, -1374, 660, 226);
    BF_UI_CreateLabel(advPanel, "These checkboxes generate visibility text. Click Apply Preset/Visibility after choosing.", 12, -28, "GameFontDisableSmall", 620);
    UI.cbVisAlwaysHide = BF_UI_CreateCheck(advPanel, "Always hide", 10, -54, function(self)
        if self:GetChecked() then
            if UI.cbVisHideCombat then UI.cbVisHideCombat:SetChecked(false); end
            if UI.cbVisShowCombat then UI.cbVisShowCombat:SetChecked(false); end
            if UI.cbVisHidePet then UI.cbVisHidePet:SetChecked(false); end
            if UI.cbVisShowPet then UI.cbVisShowPet:SetChecked(false); end
            if UI.cbVisHidePossess then UI.cbVisHidePossess:SetChecked(false); end
            if UI.cbVisHideVehicleUI then UI.cbVisHideVehicleUI:SetChecked(false); end
        end
        BF_UI_UpdateVisibilityPresetBox();
    end);
    UI.cbVisHideCombat = BF_UI_CreateCheck(advPanel, "Hide in combat", 170, -54, function(self)
        if self:GetChecked() then if UI.cbVisAlwaysHide then UI.cbVisAlwaysHide:SetChecked(false); end; if UI.cbVisShowCombat then UI.cbVisShowCombat:SetChecked(false); end end
        BF_UI_UpdateVisibilityPresetBox();
    end);
    UI.cbVisShowCombat = BF_UI_CreateCheck(advPanel, "Show only in combat", 360, -54, function(self)
        if self:GetChecked() then if UI.cbVisAlwaysHide then UI.cbVisAlwaysHide:SetChecked(false); end; if UI.cbVisHideCombat then UI.cbVisHideCombat:SetChecked(false); end end
        BF_UI_UpdateVisibilityPresetBox();
    end);

    UI.cbVisHidePet = BF_UI_CreateCheck(advPanel, "Hide with pet", 10, -88, function(self)
        if self:GetChecked() then if UI.cbVisAlwaysHide then UI.cbVisAlwaysHide:SetChecked(false); end; if UI.cbVisShowPet then UI.cbVisShowPet:SetChecked(false); end end
        BF_UI_UpdateVisibilityPresetBox();
    end);
    UI.cbVisShowPet = BF_UI_CreateCheck(advPanel, "Show only with pet", 170, -88, function(self)
        if self:GetChecked() then if UI.cbVisAlwaysHide then UI.cbVisAlwaysHide:SetChecked(false); end; if UI.cbVisHidePet then UI.cbVisHidePet:SetChecked(false); end end
        BF_UI_UpdateVisibilityPresetBox();
    end);
    UI.cbVisHidePossess = BF_UI_CreateCheck(advPanel, "Hide when possessing", 360, -88, function(self)
        if self:GetChecked() and UI.cbVisAlwaysHide then UI.cbVisAlwaysHide:SetChecked(false); end
        BF_UI_UpdateVisibilityPresetBox();
    end);
    UI.cbVisHideVehicleUI = BF_UI_CreateCheck(advPanel, "Hide with vehicle UI", 10, -122, function(self)
        if self:GetChecked() and UI.cbVisAlwaysHide then UI.cbVisAlwaysHide:SetChecked(false); end
        BF_UI_UpdateVisibilityPresetBox();
    end);

    BF_UI_CreateButton(advPanel, "Apply Preset", 118, 360, -122, function()
        BF_UI_UpdateVisibilityPresetBox();
        BF_UI_ApplyVisibilityFromBox();
    end);
    BF_UI_CreateButton(advPanel, "Clear", 72, 492, -122, function()
        BF_UI_ClearAdvancedVisibilityChecks();
        if UI.visBox then UI.visBox:SetText("show"); UI.visBox:SetTextColor(1, 1, 1); end
    end);

    BF_UI_CreateLabel(advPanel, "Copy visibility from bar", 12, -160, "GameFontNormalSmall");
    UI.visCopyDrop = BF_UI_CreateDropDown(advPanel, "ButtonForgeFullUIVisCopyDropDown", 190, -4, -178,
        BF_UI_GetBarNames,
        function() return UI.visCopySourceBar or UI.selectedBar or ""; end,
        function(item) UI.visCopySourceBar = item; end);
    BF_UI_CreateButton(advPanel, "Copy to Box", 104, 230, -178, BF_UI_CopyVisibilityFromBar);
    BF_UI_CreateLabel(advPanel, "Common generated examples: [combat] hide; show   /   [pet] show; hide   /   [vehicleui] hide; show", 12, -208, "GameFontDisableSmall", 620);
end

local function BF_UI_BuildStance(page)
    BF_UI_CreateLabel(page, "Stance Pages", 0, 0, "GameFontNormalLarge");
    BF_UI_CreateLabel(page, "Creates safe overlay bars that show/hide by form or stance. For Balance Druid, use Druid mode and edit MoonkinTree.", 0, -24, "GameFontHighlightSmall", 520);

    BF_UI_CreateLabel(page, "Base bar:", 0, -62, "GameFontNormal");
    UI.stanceBaseDrop = BF_UI_CreateDropDown(page, "ButtonForgeFullUIStanceBaseDropDown", 180, -16, -82,
        BF_UI_GetBarNames,
        function() BF_UI_SelectFirstBarIfNeeded(); return UI.selectedBar; end,
        function(item) UI.selectedBar = item; end);

    BF_UI_CreateLabel(page, "Mode:", 220, -62, "GameFontNormal");
    UI.stanceModeDrop = BF_UI_CreateDropDown(page, "ButtonForgeFullUIStanceModeDropDown", 130, 204, -82,
        function() return {"auto", "druid", "warrior", "rogue", "priest", "deathknight", "paladin", "hunter", "mage", "warlock", "shaman", "basic"}; end,
        function() return UI.stanceMode or "auto"; end,
        function(item) UI.stanceMode = item; end);

    BF_UI_CreateButton(page, "Create/Update Pages", 150, 400, -82, function()
        if not UI.selectedBar then BF_UI_Print("Select a base bar first.", 1, 0.2, 0.2); return; end
        BF_UI_Exec("-bar "..BF_UI_Quote(UI.selectedBar).." -stancepages "..tostring(UI.stanceMode or "auto"));
        UI.selectedStanceGroup = UI.selectedBar;
    end);

    BF_UI_CreateLabel(page, "Stance group:", 0, -132, "GameFontNormal");
    UI.stanceGroupDrop = BF_UI_CreateDropDown(page, "ButtonForgeFullUIStanceGroupDropDown", 180, -16, -152,
        BF_UI_GetStanceGroups,
        function() BF_UI_SelectFirstStanceIfNeeded(); return UI.selectedStanceGroup; end,
        function(item) UI.selectedStanceGroup = item; UI.selectedStancePage = nil; end);

    BF_UI_CreateLabel(page, "Page:", 220, -132, "GameFontNormal");
    UI.stancePageDrop = BF_UI_CreateDropDown(page, "ButtonForgeFullUIStancePageDropDown", 160, 204, -152,
        function() BF_UI_SelectFirstStanceIfNeeded(); return BF_UI_GetStancePages(UI.selectedStanceGroup); end,
        function() BF_UI_SelectFirstStanceIfNeeded(); return UI.selectedStancePage; end,
        function(item) UI.selectedStancePage = item; end);

    BF_UI_CreateButton(page, "Force Show", 100, 0, -198, function()
        BF_UI_SelectFirstStanceIfNeeded();
        if UI.selectedStanceGroup and UI.selectedStancePage then BF_UI_Exec("-stanceedit "..BF_UI_Quote(UI.selectedStanceGroup).." -page "..BF_UI_Quote(UI.selectedStancePage)); else BF_UI_Print("Select a stance group/page first.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateButton(page, "Auto Form", 100, 108, -198, function()
        BF_UI_SelectFirstStanceIfNeeded();
        if UI.selectedStanceGroup then BF_UI_Exec("-stancelive "..BF_UI_Quote(UI.selectedStanceGroup)); else BF_UI_Print("Select a stance group first.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateButton(page, "Align Pages", 96, 216, -198, function()
        BF_UI_SelectFirstStanceIfNeeded();
        if UI.selectedStanceGroup then BF_UI_Exec("-stancealign "..BF_UI_Quote(UI.selectedStanceGroup)); else BF_UI_Print("Select a stance group first.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateButton(page, "List Pages", 90, 320, -198, function()
        BF_UI_SelectFirstStanceIfNeeded();
        if UI.selectedStanceGroup then BF_UI_Exec("-liststancepages "..BF_UI_Quote(UI.selectedStanceGroup)); end
    end);
    BF_UI_CreateButton(page, "Duplicate Group", 126, 418, -198, function()
        BF_UI_SelectFirstStanceIfNeeded();
        if UI.selectedStanceGroup then
            UI.toolGroup = UI.selectedStanceGroup;
            UI.tab = "Tools";
            BF_UI_ShowTab("Tools");
            BF_UI_Print("Use the Tools tab to name and duplicate this stance group.", 0.7, 1, 0.2);
        else
            BF_UI_Print("Select a stance group first.", 1, 0.2, 0.2);
        end
    end);
    BF_UI_CreateButton(page, "Destroy Group", 118, 552, -198, function()
        BF_UI_SelectFirstStanceIfNeeded();
        if UI.selectedStanceGroup then BF_UI_Exec("-destroystancegroup "..BF_UI_Quote(UI.selectedStanceGroup)); else BF_UI_Print("Select a stance group first.", 1, 0.2, 0.2); end
    end);

    BF_UI_CreateButton(page, "Lock Mode", 96, 0, -228, function()
        BF_UI_SelectFirstStanceIfNeeded();
        if UI.selectedStanceGroup then BF_UI_Exec("-lockstancegroup "..BF_UI_Quote(UI.selectedStanceGroup)); else BF_UI_Print("Select a stance group first.", 1, 0.2, 0.2); end
    end);
    BF_UI_CreateButton(page, "Unlock Mode", 106, 104, -228, function()
        BF_UI_SelectFirstStanceIfNeeded();
        if UI.selectedStanceGroup then BF_UI_Exec("-unlockstancegroup "..BF_UI_Quote(UI.selectedStanceGroup)); else BF_UI_Print("Select a stance group first.", 1, 0.2, 0.2); end
    end);
    UI.stanceLockText = BF_UI_CreateLabel(page, "", 224, -232, "GameFontDisableSmall", 420);

    BF_UI_CreateLabel(page, "Stance group manager:", 0, -270, "GameFontNormal");
    BF_UI_CreateLabel(page, "Force Show lets you edit a hidden page. Auto Form resumes actual form/stance switching. Duplicate/Destroy act on the whole linked group.", 0, -292, "GameFontDisableSmall", 650);

    BF_UI_CreateLabel(page, "Druid quick notes:", 0, -330, "GameFontNormal");
    BF_UI_CreateLabel(page, "Caster = no form. MoonkinTree = Moonkin for Balance or Tree for Resto. Bear/Cat/Travel/Aquatic can stay empty until you need them.", 0, -352, "GameFontDisableSmall", 520);
    BF_UI_CreateLabel(page, "After force-show editing any page, always click Auto Form before playing.", 0, -384, "GameFontDisableSmall", 520);
    BF_UI_CreateLabel(page, "Dragging: normal drag moves only that page. Hold Alt while starting a drag to move the whole stance group together. Shift is reserved for alignment-assistant behavior.", 0, -406, "GameFontDisableSmall", 620);
end


local function BF_UI_GetRestoreSummary()
    BF_UI_EnsureGlobals();
    local points = ButtonForgeGlobalSettings and ButtonForgeGlobalSettings.RestorePoints;
    if type(points) ~= "table" or not points[1] then return "Restore point: none yet"; end
    local p = points[1];
    return "Last restore point: "..tostring(p.Reason or "Manual").."  |  "..tostring(p.Date or "unknown").."  |  Bars: "..tostring(type(p.Bars) == "table" and #p.Bars or 0);
end

local function BF_UI_CallRepairHelper(name, ...)
    if InCombatLockdown and InCombatLockdown() then
        BF_UI_Print("Repair actions cannot run during combat.", 1, 0.2, 0.2);
        return;
    end
    if BFUtil and type(BFUtil[name]) == "function" then
        BFUtil[name](...);
        if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
    else
        BF_UI_Print("Repair helper is not loaded: "..tostring(name), 1, 0.2, 0.2);
    end
end

local function BF_UI_BuildRepair(page)
    BF_UI_CreateLabel(page, "Repair", 0, 0, "GameFontNormalLarge");
    BF_UI_CreateLabel(page, "Emergency maintenance for broken bars, stance groups, bonus bars, visibility, and restore points.", 0, -24, "GameFontHighlightSmall", 700);

    local restorePanel = BF_UI_CreatePanel(page, "Restore points", 0, -58, 700, 112);
    UI.repairRestoreText = BF_UI_CreateLabel(restorePanel, "", 12, -30, "GameFontDisableSmall", 660);
    BF_UI_CreateButton(restorePanel, "Create Restore Point", 150, 12, -58, function()
        BF_UI_CallRepairHelper("CreateRestorePoint", "Manual from Repair tab");
    end);
    BF_UI_CreateButton(restorePanel, "Restore Last", 112, 174, -58, function()
        BF_UI_CallRepairHelper("RestoreLastRestorePoint");
    end);
    BF_UI_CreateLabel(restorePanel, "Repair All and Restore Last create safety points automatically. Keep this for stress testing.", 300, -58, "GameFontDisableSmall", 360);

    local panicPanel = BF_UI_CreatePanel(page, "Panic repair", 0, -188, 700, 128);
    BF_UI_CreateButton(panicPanel, "Repair All", 112, 12, -34, function()
        BF_UI_CallRepairHelper("RepairAllLayout");
    end);
    BF_UI_CreateButton(panicPanel, "Scan Layout", 112, 132, -34, function()
        BF_UI_CallRepairHelper("ScanLayoutIssues");
    end);
    BF_UI_CreateButton(panicPanel, "Fix Button Layers", 132, 252, -34, function()
        BF_UI_CallRepairHelper("RepairButtonLayers");
    end);
    BF_UI_CreateButton(panicPanel, "Refresh Buttons", 132, 392, -34, function()
        BF_UI_CallRepairHelper("RefreshLiveButtonVisuals");
    end);
    BF_UI_CreateButton(panicPanel, "Clamp Values", 112, 532, -34, function()
        BF_UI_CallRepairHelper("ClampLayoutValues");
    end);
    BF_UI_CreateLabel(panicPanel, "Refresh Buttons rebuilds live bar/button frames from the current saved bars when empty/question-mark icons look stale. Repair All makes a restore point first.", 12, -72, "GameFontDisableSmall", 660);

    local specificPanel = BF_UI_CreatePanel(page, "Specific repairs", 0, -334, 700, 132);
    BF_UI_CreateButton(specificPanel, "Repair Bonus Bars", 136, 12, -34, function()
        if BF_RepairBonusBars then BF_RepairBonusBars(); else BF_UI_Exec("-repairbonusbars"); end
        if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
    end);
    BF_UI_CreateButton(specificPanel, "Repair Stance Groups", 156, 158, -34, function()
        BF_UI_CallRepairHelper("RepairStanceGroups");
    end);
    BF_UI_CreateButton(specificPanel, "Clean Orphans", 124, 324, -34, function()
        BF_UI_CallRepairHelper("CleanOrphanStancePages");
    end);
    BF_UI_CreateButton(specificPanel, "Reset Visibility", 132, 458, -34, function()
        BF_UI_CallRepairHelper("ResetBrokenVisibilityDrivers");
    end);
    BF_UI_CreateLabel(specificPanel, "Bonus = action slots 1-12 plus vehicle/possess helpers. Stance repair removes duplicate/off-mode pages and restores live drivers.", 12, -72, "GameFontDisableSmall", 660);
    BF_UI_CreateLabel(specificPanel, "Clean Orphans removes stance pages missing group/page metadata or duplicate pages inside the same group.", 12, -96, "GameFontDisableSmall", 660);

    local commandsPanel = BF_UI_CreatePanel(page, "Slash commands", 0, -486, 700, 88);
    local t = commandsPanel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall");
    t:SetPoint("TOPLEFT", commandsPanel, "TOPLEFT", 12, -28);
    t:SetWidth(660);
    t:SetJustifyH("LEFT");
    t:SetText("/bufo -repairall    /bufo -scanlayout    /bufo -repairbonusbars    /bufo -repairstancegroups\n"..
        "/bufo -cleanorphanstancepages    /bufo -fixbuttonlayers    /bufo -clamplayout    /bufo -restorelast");
end


local function BF_UI_GetExportTypes()
    return {"Current layout", "Selected profile", "Selected subprofile", "Selected bar", "Stance group", "All profiles", "Everything"};
end

local function BF_UI_GetExportModes()
    return {"Full", "Template only"};
end

local function BF_UI_SelectExportDefaults()
    BF_UI_SelectFirstProfileIfNeeded();
    BF_UI_SelectFirstBarIfNeeded();
    BF_UI_SelectFirstStanceIfNeeded();
    UI.exportProfile = UI.exportProfile or UI.selectedProfile;
    if not UI.exportSubProfile or not BF_UI_SubProfileExists(UI.exportProfile or UI.selectedProfile, UI.exportSubProfile) then
        local names = BF_UI_GetSubProfileNames(UI.exportProfile or UI.selectedProfile);
        UI.exportSubProfile = names[1];
    end
    UI.importSubParentProfile = UI.importSubParentProfile or UI.selectedProfile;
    UI.exportBar = UI.exportBar or UI.selectedBar;
    UI.exportGroup = UI.exportGroup or UI.selectedStanceGroup;
    UI.exportType = UI.exportType or "Current layout";
    UI.exportMode = UI.exportMode or "Full";
end

local function BF_UI_SetLargeBoxText(box, text)
    if not box then return; end
    box:SetText(tostring(text or ""));
    box:SetCursorPosition(0);
end

local function BF_UI_UpdateImportPreviewText(text, r, g, b)
    if UI.importPreviewText then
        UI.importPreviewText:SetText(tostring(text or ""));
        UI.importPreviewText:SetTextColor(r or 0.82, g or 0.82, b or 0.82);
    end
end

local function BF_UI_GenerateExportString()
    BF_UI_SelectExportDefaults();
    if not BFUtil or not BFUtil.GenerateExportString then
        BF_UI_Print("Import/Export helper is not loaded.", 1, 0.2, 0.2);
        return;
    end
    local opts = { profile = UI.exportProfile, subprofile = UI.exportSubProfile, bar = UI.exportBar, group = UI.exportGroup };
    local export, summary = BFUtil.GenerateExportString(UI.exportType, UI.exportMode, opts);
    if export and UI.exportStringBox then
        BF_UI_SetLargeBoxText(UI.exportStringBox, export);
        BF_UI_UpdateImportPreviewText(summary or "Generated export string.", 0.7, 1, 0.2);
    end
end

local function BF_UI_PreviewImportString()
    if not BFUtil or not BFUtil.PreviewExportString then
        BF_UI_Print("Import preview helper is not loaded.", 1, 0.2, 0.2);
        return;
    end
    local source = UI.importStringBox and UI.importStringBox:GetText() or "";
    if BF_UI_Trim(source) == "" and UI.exportStringBox then source = UI.exportStringBox:GetText(); end
    local summary, err = BFUtil.PreviewExportString(source);
    if summary then BF_UI_UpdateImportPreviewText(summary, 0.7, 1, 0.2); else BF_UI_UpdateImportPreviewText("Preview failed: "..tostring(err or "unknown"), 1, 0.25, 0.25); end
end

local function BF_UI_ImportString(action)
    if not BFUtil or not BFUtil.ImportExportString then
        BF_UI_Print("Import helper is not loaded.", 1, 0.2, 0.2);
        return;
    end
    local source = UI.importStringBox and UI.importStringBox:GetText() or "";
    if BF_UI_Trim(source) == "" and UI.exportStringBox then source = UI.exportStringBox:GetText(); end
    local name = UI.importNameBox and BF_UI_Trim(UI.importNameBox:GetText()) or "";
    local ok = BFUtil.ImportExportString(source, action, name, { parentProfile = UI.importSubParentProfile or UI.selectedProfile });
    if ok then
        BF_UI_UpdateImportPreviewText("Import completed. A restore point was created first.", 0.7, 1, 0.2);
        if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
    end
end

local function BF_UI_BuildImportExport(page)
    BF_UI_CreateLabel(page, "Import / Export", 0, 0, "GameFontNormalLarge");
    BF_UI_CreateLabel(page, "Generate copy/paste ButtonForge strings, or paste one to import. Restore points are created before imports.", 0, -24, "GameFontHighlightSmall", 700);

    local exportPanel = BF_UI_CreatePanel(page, "Export string", 0, -58, 700, 300);
    BF_UI_CreateLabel(exportPanel, "Type", 12, -34, "GameFontNormal");
    UI.exportTypeDrop = BF_UI_CreateDropDown(exportPanel, "ButtonForgeFullUIExportTypeDropDown", 150, -4, -54,
        BF_UI_GetExportTypes,
        function() return UI.exportType or "Current layout"; end,
        function(item) UI.exportType = item; end);
    BF_UI_CatalogTooltip(UI.exportTypeDrop, "Export type");
    BF_UI_CreateLabel(exportPanel, "Mode", 176, -34, "GameFontNormal");
    UI.exportModeDrop = BF_UI_CreateDropDown(exportPanel, "ButtonForgeFullUIExportModeDropDown", 110, 160, -54,
        BF_UI_GetExportModes,
        function() return UI.exportMode or "Full"; end,
        function(item) UI.exportMode = item; end);
    BF_UI_CatalogTooltip(UI.exportModeDrop, "Export mode");
    BF_UI_CreateLabel(exportPanel, "Profile", 300, -34, "GameFontNormal");
    UI.exportProfileDrop = BF_UI_CreateDropDown(exportPanel, "ButtonForgeFullUIExportProfileDropDown", 150, 284, -54,
        BF_UI_GetProfileNames,
        function() return UI.exportProfile or UI.selectedProfile; end,
        function(item) UI.exportProfile = item; UI.selectedProfile = item; end);
    BF_UI_Tooltip(UI.exportProfileDrop, "Export profile selector", "Chooses the main profile used by Selected profile or Selected subprofile export types.");
    BF_UI_CreateLabel(exportPanel, "Subprofile", 464, -34, "GameFontNormal");
    UI.exportSubDrop = BF_UI_CreateDropDown(exportPanel, "ButtonForgeFullUIExportSubDropDown", 150, 448, -54,
        function() return BF_UI_GetSubProfileNames(UI.exportProfile or UI.selectedProfile); end,
        function() BF_UI_SelectExportDefaults(); return UI.exportSubProfile or ""; end,
        function(item) UI.exportSubProfile = item; end);
    BF_UI_Tooltip(UI.exportSubDrop, "Selected subprofile export", "Chooses which subprofile under the selected export profile is exported when Type is Selected subprofile.");
    BF_UI_CreateLabel(exportPanel, "Bar", 12, -88, "GameFontNormal");
    UI.exportBarDrop = BF_UI_CreateDropDown(exportPanel, "ButtonForgeFullUIExportBarDropDown", 150, -4, -108,
        BF_UI_GetBarNames,
        function() return UI.exportBar or UI.selectedBar; end,
        function(item) UI.exportBar = item; UI.selectedBar = item; end);
    BF_UI_CreateLabel(exportPanel, "Group", 176, -88, "GameFontNormal");
    UI.exportGroupDrop = BF_UI_CreateDropDown(exportPanel, "ButtonForgeFullUIExportGroupDropDown", 150, 160, -108,
        BF_UI_GetStanceGroups,
        function() return UI.exportGroup or UI.selectedStanceGroup; end,
        function(item) UI.exportGroup = item; UI.selectedStanceGroup = item; end);
    local generateExportBtn = BF_UI_CreateButton(exportPanel, "Generate", 104, 476, -108, BF_UI_GenerateExportString);
    BF_UI_CatalogTooltip(generateExportBtn, "Generate Export");
    local selectExportBtn = BF_UI_CreateButton(exportPanel, "Select All", 104, 586, -108, function() if UI.exportStringBox then UI.exportStringBox:SetFocus(); UI.exportStringBox:HighlightText(); end end);
    BF_UI_CatalogTooltip(selectExportBtn, "Clear Export", "Selects the generated export string so you can copy it.");
    UI.exportStringBox = BF_UI_CreateLargeEditBox(exportPanel, "ButtonForgeFullUIExportStringBox", 674, 128, 12, -150);
    BF_UI_Tooltip(UI.exportStringBox, "Generated export string", "Generated copy/paste text appears here. Select All, then copy it out of the game.");
    BF_UI_CreateLabel(exportPanel, "Tip: Template only strips button contents but keeps shape, visibility, scale, gaps, and stance group structure.", 12, -282, "GameFontDisableSmall", 660);

    local importPanel = BF_UI_CreatePanel(page, "Import string", 0, -380, 700, 446);
    BF_UI_CreateLabel(importPanel, "Paste export string", 12, -34, "GameFontNormal");
    UI.importStringBox = BF_UI_CreateLargeEditBox(importPanel, "ButtonForgeFullUIImportStringBox", 674, 130, 12, -56);
    BF_UI_Tooltip(UI.importStringBox, "Import string input", "Paste a ButtonForge export string here, then Preview before importing.");
    BF_UI_CreateLabel(importPanel, "Import/new profile or subprofile name", 12, -200, "GameFontNormal");
    UI.importNameBox = BF_UI_CreateEditBox(importPanel, 220, 12, -220, false);
    UI.importNameBox:SetText("Imported ButtonForge");
    BF_UI_Tooltip(UI.importNameBox, "Import name", "Name used for the imported profile or subprofile. Leave changed to avoid overwriting/ambiguous imports.");
    BF_UI_CreateLabel(importPanel, "Subprofile parent", 252, -200, "GameFontNormal");
    UI.importSubParentDrop = BF_UI_CreateDropDown(importPanel, "ButtonForgeFullUIImportSubParentDropDown", 170, 236, -220,
        BF_UI_GetProfileNames,
        function() if not UI.importSubParentProfile or not BF_UI_ProfileExists(UI.importSubParentProfile) then UI.importSubParentProfile = UI.selectedProfile; end; return UI.importSubParentProfile or ""; end,
        function(item) UI.importSubParentProfile = item; end);
    BF_UI_CatalogTooltip(UI.importSubParentDrop, "Import destination parent");
    local previewBtn = BF_UI_CreateButton(importPanel, "Preview", 86, 432, -220, BF_UI_PreviewImportString);
    BF_UI_CatalogTooltip(previewBtn, "Preview Import");
    local importProfileBtn = BF_UI_CreateButton(importPanel, "Import as Profile", 128, 526, -220, function() BF_UI_ImportString("profile"); end);
    BF_UI_CatalogTooltip(importProfileBtn, "Import as Profile");
    local importSubBtn = BF_UI_CreateButton(importPanel, "Import as Subprofile", 148, 12, -254, function() BF_UI_ImportString("subprofile"); end);
    BF_UI_CatalogTooltip(importSubBtn, "Import as Subprofile");
    local mergeBtn = BF_UI_CreateButton(importPanel, "Merge Current", 112, 170, -254, function() BF_UI_ImportString("merge"); end);
    BF_UI_CatalogTooltip(mergeBtn, "Merge Current");
    local replaceBtn = BF_UI_CreateButton(importPanel, "Replace Current", 118, 290, -254, function() BF_UI_ImportString("replace"); end);
    BF_UI_CatalogTooltip(replaceBtn, "Replace Current");
    UI.importPreviewText = BF_UI_CreateLabel(importPanel, "Preview will appear here.", 12, -294, "GameFontDisableSmall", 660);
    BF_UI_CreateLabel(importPanel, "Import as Subprofile stores the pasted package under the selected parent profile. Merge adds/replaces bars by label. Replace Current rebuilds the current layout from the string.", 12, -362, "GameFontDisableSmall", 660);
    BF_UI_CreateLabel(importPanel, "Everything exports can also carry saved profiles/settings. Replace Current imports those too; use Restore Last if needed.", 12, -402, "GameFontDisableSmall", 660);
end

local function BF_UI_BuildHelp(page)
    BF_UI_CreateLabel(page, "Help", 0, 0, "GameFontNormalLarge");
    local fork = GetAddOnMetadata and GetAddOnMetadata("ButtonForge", "X-Fork-Version");
    local original = GetAddOnMetadata and (GetAddOnMetadata("ButtonForge", "X-Original-Version") or GetAddOnMetadata("ButtonForge", "Version"));
    BF_UI_CreateLabel(page, "ButtonForge "..tostring(fork or "?").." ("..tostring(original or "?")..")", 0, -24, "GameFontHighlightSmall", 700);
    local t = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
    t:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -58);
    t:SetWidth(720);
    t:SetJustifyH("LEFT");
    t:SetText("Stance groups:\n"..
        "- A stance group is several overlay bars in one position. Only the active form/stance page should respond in live mode.\n"..
        "- Force Show lets you edit a hidden page. Auto Form returns to real form/stance switching.\n"..
        "- Normal drag moves one page. Alt-drag moves the whole group.\n\n"..
        "Full bar vs Template only:\n"..
        "- Full bar copies layout/settings and button contents.\n"..
        "- Template only copies layout/settings. Existing destination buttons are preserved.\n\n"..
        "Safety:\n"..
        "- Auto-backup creates restore points before imports, duplicates, profile loads, preset creation, and group destruction.\n"..
        "- Repair All makes a restore point first. Restore Last can roll back the layout.\n"..
        "- Lock Mode prevents accidentally rebuilding a Druid group as Warrior/DK/etc.\n\n"..
        "Importing action bars:\n"..
        "- Raw Blizzard slots copies fixed WoW slots.\n"..
        "- Visible Bartender/Blizzard tries to copy what the current visible button frames are showing.\n\n"..
        "Import / Export strings:\n"..
        "- Use Import/Export tab to generate WeakAuras-style copy/paste strings for layouts, bars, groups, profiles, or everything.\n"..
        "- Import as Profile is safest. Merge/Replace create restore points before changing current bars.\n\n"..
        "Keybinds:\n"..
        "- Same keys across stance pages or between normal bars and BonusBar are supported.\n"..
        "- Only an active, shown BonusBar takes priority. Inactive edit previews release keys.\n"..
        "- /bufo -keypriorityaudit R reports the effective key target.");
end

local function BF_UI_BuildCommands(page)
    BF_UI_CreateLabel(page, "Commands", 0, 0, "GameFontNormalLarge");
    BF_UI_CreateLabel(page, "Run a ButtonForge command without typing /bufo:", 0, -30, "GameFontNormal");
    UI.commandBox = BF_UI_CreateEditBox(page, 360, 0, -52, false);
    UI.commandBox:SetText("-bar Extra1 -info");
    BF_UI_CreateButton(page, "Run", 70, 374, -52, function() BF_UI_Exec(UI.commandBox:GetText()); end);

    local text = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
    text:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -92);
    text:SetWidth(700);
    text:SetJustifyH("LEFT");
    text:SetText("Common commands:\n"..
        "/bufo -list\n"..
        "/bufo -createbar Extra1\n"..
        "/bufo -bar Extra1 -rows 2 -cols 6\n"..
        "/bufo -bar Extra1 -scale 1.0 -gap 4 -alpha 1\n"..
        "/bufo -bar Extra1 -macrotext off -keybindtext on\n"..
        "/bufo -bar Extra1 -lockbuttons on -emptybuttons off\n"..
        "/bufo -bar Extra1 -vismacro [combat] show; hide\n"..
        "/bufo gui\n"..
        "/bufo -bar Extra1 -stancepages druid\n"..
        "/bufo -stanceedit Extra1 -page MoonkinTree\n"..
        "/bufo -stancelive Extra1\n"..
        "/bufo -saveprofile Balance\n"..
        "/bufo -loadprofile Balance\n"..
        "/bufo -importbarfromprofile Balance -sourcebar Mount -destbar Mount -mode full\n"..
        "/bufo -exportbartoprofile Balance -sourcebar Extra1 -destbar Moonkin -mode template\n"..
        "/bufo -duplicatebar Mount -destbar Mount2 -mode full\n"..
        "/bufo -duplicatestancegroup Extra1 -destgroup Extra2 -mode template\n"..
        "/bufo -createpreset \"Mount grid\" -destbar Mounts\n"..
        "/bufo -importactionbar 5 -destbar Imported5 -source raw -keybinds on\n"..
        "/bufo -importactionbar 1 -destbar Visible1 -source visible\n"..
        "/bufo -compatstatus\n"..
        "/bufo -bfcooldowns on | /bufo -omnicc on | /bufo -hidedrdcooldown on\n"..
        "/bufo -importabs PvE -absclass PALADIN -destbar ABS1 -keybinds on -kbpprofile PvE\n"..
        "/bufo -scankeybinds\n"..
        "/bufo -keybindgui\n"..
        "/bufo -keybindreport\n"..
        "/bufo -savekeybindprofile PvE\n"..
        "/bufo -loadkeybindprofile PvE\n"..
        "/bufo -listkeybindprofiles\n"..
        "/bufo -clearbfkeybinds\n"..
        "/bufo -clearunsafeconflicts\n"..
        "/bufo -setupreport\n"..
        "/bufo -lockstancegroup Extra1 -mode druid\n"..
        "/bufo -unlockstancegroup Extra1\n"..
        "/bufo -autobackup on");
end

function ButtonForge_FullUI_Refresh()
    BF_UI_EnsureGlobals();
    BF_UI_SelectFirstProfileIfNeeded();
    BF_UI_SelectFirstBarIfNeeded();
    BF_UI_SelectFirstStanceIfNeeded();

    if UI.profileDrop then UIDropDownMenu_SetText(UI.profileDrop, UI.selectedProfile or ""); end
    if UI.copyDrop then
        if UI.copyProfile and not BF_UI_ProfileExists(UI.copyProfile) then UI.copyProfile = nil; end
        UIDropDownMenu_SetText(UI.copyDrop, UI.copyProfile or "");
    end
    if UI.activeText then
        local active = BF_UI_GetActiveProfile();
        local activeSub = BF_UI_GetActiveSubProfile();
        if activeSub then
            UI.activeText:SetText("Active setup: |cffffffff"..tostring(activeSub.ParentProfile).." > "..tostring(activeSub.SubProfile).."|r  |cff888888(independent subprofile snapshot)|r");
        elseif active then
            UI.activeText:SetText("Active setup: |cffffffff"..active.."|r  |cff888888(main profile)|r");
        else
            UI.activeText:SetText("Active setup: |cff888888none loaded/saved yet|r");
        end
    end
    if UI.detailText then
        local p = UI.selectedProfile and ButtonForgeGlobalProfiles[BF_UI_Key(UI.selectedProfile)];
        if p then
            local bars = type(p.Bars) == "table" and #p.Bars or 0;
            local subs = BF_UI_CountSubProfiles(UI.selectedProfile);
            local dateText = p.Date and ("Saved: "..p.Date.."   ") or "";
            local charText = p.Char and p.Realm and ("From: "..p.Char.." - "..p.Realm.."   ") or "";
            UI.detailText:SetText(dateText..charText.."Bars: "..bars.."   Subprofiles: "..subs);
        else
            UI.detailText:SetText("No saved ButtonForge profiles yet. Use Create from Current.");
        end
    end
    if UI.subProfileDrop then
        if UI.selectedSubProfile and not BF_UI_SubProfileExists(UI.selectedProfile, UI.selectedSubProfile) then UI.selectedSubProfile = nil; end
        BF_UI_SelectFirstSubProfileIfNeeded();
        UIDropDownMenu_SetText(UI.subProfileDrop, UI.selectedSubProfile or "");
    end
    if UI.subNameBox then BF_UI_SetEditText(UI.subNameBox, UI.selectedSubProfile or ""); end
    if UI.subParentText then UI.subParentText:SetText("Parent profile: |cffffffff"..tostring(UI.selectedProfile or "none").."|r"); end
    if UI.subDetailText then
        local p = UI.selectedProfile and ButtonForgeGlobalProfiles[BF_UI_Key(UI.selectedProfile)];
        local sub = p and p.SubProfiles and UI.selectedSubProfile and p.SubProfiles[BF_UI_Key(UI.selectedSubProfile)];
        if sub then
            local bars = type(sub.Bars) == "table" and #sub.Bars or 0;
            UI.subDetailText:SetText("Selected subprofile is an independent snapshot. Saved: "..tostring(sub.Date or "unknown").."   Bars: "..tostring(bars).."   From: "..tostring(sub.Char or "?").." - "..tostring(sub.Realm or "?"));
        else
            UI.subDetailText:SetText("No subprofile selected. Type a name and use Save as Subprofile to store the current live setup under the selected parent profile.");
        end
    end
    if UI.subCopyProfileDrop then
        if not UI.subCopyProfile or not BF_UI_ProfileExists(UI.subCopyProfile) then UI.subCopyProfile = UI.selectedProfile; end
        UIDropDownMenu_SetText(UI.subCopyProfileDrop, UI.subCopyProfile or "");
    end
    if UI.subCopySubDrop then
        BF_UI_SelectFirstCopySubProfileIfNeeded();
        UIDropDownMenu_SetText(UI.subCopySubDrop, UI.subCopySubProfile or "");
    end
    if UI.subCopyModeDrop then UIDropDownMenu_SetText(UI.subCopyModeDrop, BF_UI_SelectSubProfileCopyModeIfNeeded()); end
    if UI.activeSetupDetailText then
        local active = BF_UI_GetActiveProfile();
        local activeSub = BF_UI_GetActiveSubProfile();
        if activeSub then
            UI.activeSetupDetailText:SetText("Currently marked active: |cffffffff"..tostring(activeSub.ParentProfile).." > "..tostring(activeSub.SubProfile).."|r. No parent/child live sync is active.");
        elseif active then
            UI.activeSetupDetailText:SetText("Currently marked active: |cffffffff"..tostring(active).."|r. No subprofile is active.");
        else
            UI.activeSetupDetailText:SetText("Currently marked active: |cff888888none|r.");
        end
    end
    if UI.subCopyDestText then
        local dstSub = BF_UI_GetSubProfileNameFromBox();
        if dstSub == "" then dstSub = UI.selectedSubProfile or ""; end
        UI.subCopyDestText:SetText("Destination: |cffffffff"..tostring(UI.selectedProfile or "none").." > "..tostring(dstSub ~= "" and dstSub or "<type/select subprofile>").."|r   Mode: |cffffffff"..tostring(BF_UI_SelectSubProfileCopyModeIfNeeded()).."|r");
    end

    if UI.barDrop then UIDropDownMenu_SetText(UI.barDrop, UI.selectedBar or ""); end
    if UI.stanceBaseDrop then UIDropDownMenu_SetText(UI.stanceBaseDrop, UI.selectedBar or ""); end
    if UI.stanceModeDrop then UIDropDownMenu_SetText(UI.stanceModeDrop, UI.stanceMode or "auto"); end
    if UI.stanceGroupDrop then UIDropDownMenu_SetText(UI.stanceGroupDrop, UI.selectedStanceGroup or ""); end
    if UI.stancePageDrop then UIDropDownMenu_SetText(UI.stancePageDrop, UI.selectedStancePage or ""); end
    BF_UI_SelectTransferDefaults();
    if UI.transferProfileDrop then UIDropDownMenu_SetText(UI.transferProfileDrop, UI.transferProfile or ""); end
    if UI.transferProfileBarDrop then UIDropDownMenu_SetText(UI.transferProfileBarDrop, UI.transferProfileBar or ""); end
    if UI.transferCurrentBarDrop then UIDropDownMenu_SetText(UI.transferCurrentBarDrop, UI.transferCurrentBar or UI.selectedBar or ""); end
    if UI.transferModeDrop then UIDropDownMenu_SetText(UI.transferModeDrop, UI.transferMode or "Full bar"); end
    if UI.transferDestBox and not UI.transferDestBox:HasFocus() and BF_UI_Trim(UI.transferDestBox:GetText()) == "" then
        BF_UI_SetEditText(UI.transferDestBox, UI.transferProfileBar or UI.transferCurrentBar or "");
    end
    if UI.toolDupBarDrop then UIDropDownMenu_SetText(UI.toolDupBarDrop, UI.toolDupBar or UI.selectedBar or ""); end
    if UI.toolGroupDrop then UIDropDownMenu_SetText(UI.toolGroupDrop, UI.toolGroup or UI.selectedStanceGroup or ""); end
    if UI.toolModeDrop then UIDropDownMenu_SetText(UI.toolModeDrop, UI.toolMode or "Full bar"); end
    if UI.cbToolCenterCopy then UI.cbToolCenterCopy:SetChecked(UI.toolCenterCopy and true or false); end
    if UI.toolPresetDrop then UIDropDownMenu_SetText(UI.toolPresetDrop, UI.toolPreset or "12 horizontal"); end
    if UI.toolImportSourceDrop then UIDropDownMenu_SetText(UI.toolImportSourceDrop, UI.toolImportSource or "Raw Blizzard slots"); end
    if UI.toolActionDrop then UIDropDownMenu_SetText(UI.toolActionDrop, UI.toolActionBar or "1"); end
    if UI.cbImportKeybinds then UI.cbImportKeybinds:SetChecked(UI.importKeybinds and true or false); end
    if UI.cbToolImportCopyGeometry then UI.cbToolImportCopyGeometry:SetChecked(UI.toolImportCopyGeometry and true or false); end
    if UI.cbToolImportCenterCopy then UI.cbToolImportCenterCopy:SetChecked(UI.toolImportCenterCopy and true or false); end
    if UI.cbMinimapButtonShown then UI.cbMinimapButtonShown:SetChecked(BFUtil and BFUtil.MinimapIsEnabled and BFUtil.MinimapIsEnabled() or false); end
    if UI.cbMinimapButtonLocked then UI.cbMinimapButtonLocked:SetChecked(BFUtil and BFUtil.MinimapIsLocked and BFUtil.MinimapIsLocked() or false); end
    if BFUtil and BFUtil.MinimapGetDragCombo then UI.minimapDragCombo = BFUtil.MinimapGetDragCombo() or UI.minimapDragCombo or "LeftButton"; end
    if UI.minimapDragComboDrop then UIDropDownMenu_SetText(UI.minimapDragComboDrop, UI.minimapDragCombo or "LeftButton"); end
    if UI.minimapComboDrop then UIDropDownMenu_SetText(UI.minimapComboDrop, UI.minimapCombo or "LeftButton"); end
    if UI.minimapActionDrop then
        if (not UI.minimapActionPending) and BFUtil and BFUtil.MinimapGetAssignment and UI.minimapCombo then UI.minimapAction = BFUtil.MinimapGetAssignment(UI.minimapCombo) or UI.minimapAction or "Toggle edit mode"; end
        UIDropDownMenu_SetText(UI.minimapActionDrop, UI.minimapAction or "Toggle edit mode");
    end
    if UI.minimapAssignmentsText then UI.minimapAssignmentsText:SetText(BF_UI_GetMinimapSummaryText()); end
    BF_UI_SelectFirstKeybindProfileIfNeeded();
    if UI.keybindProfileDrop then UIDropDownMenu_SetText(UI.keybindProfileDrop, UI.keybindProfile or ""); end
    if UI.keybindProfileBox and UI.keybindProfile and not UI.keybindProfileBox:HasFocus() and BF_UI_Trim(UI.keybindProfileBox:GetText()) == "" then BF_UI_SetEditText(UI.keybindProfileBox, UI.keybindProfile); end
    if UI.cbDualSpecKeybinds then UI.cbDualSpecKeybinds:SetChecked(BF_UI_DualSpecKeybindsEnabled()); end
    if UI.dualSpec1KeyDrop then UIDropDownMenu_SetText(UI.dualSpec1KeyDrop, BF_UI_GetDualSpecKeybindProfile(1)); end
    if UI.dualSpec2KeyDrop then UIDropDownMenu_SetText(UI.dualSpec2KeyDrop, BF_UI_GetDualSpecKeybindProfile(2)); end
    if UI.repairRestoreText then UI.repairRestoreText:SetText(BF_UI_GetRestoreSummary()); end
    if UI.cbAutoBackupRisky then UI.cbAutoBackupRisky:SetChecked(BF_UI_AutoBackupEnabled()); end
    if UI.cbCastOnKeyDown then UI.cbCastOnKeyDown:SetChecked(ButtonForgeSave and ButtonForgeSave["CastOnKeyDown"] and true or false); end
    if UI.cbCtrlShiftLockedDragEdit then UI.cbCtrlShiftLockedDragEdit:SetChecked(not (ButtonForgeSave and ButtonForgeSave["CtrlShiftLockedDragEdit"] == false)); end
    if UI.cbEscClosesGUI then UI.cbEscClosesGUI:SetChecked(BF_UI_EscapeClosesGUIEnabled()); end
    if UI.cbOptionScopeTags then UI.cbOptionScopeTags:SetChecked(BF_UI_OptionScopeTagsEnabled()); end
    if UI.missingTooltipChecks then
        for category, check in pairs(UI.missingTooltipChecks) do
            check:SetChecked(Util.ShouldShowMissingTooltip(category));
        end
    end
    BF_UI_ApplyEscapeCloseSetting();
    if UI.cbDrDamageText then UI.cbDrDamageText:SetChecked(not (BFUtil and BFUtil.GetDrDamageIntegrationEnabled and BFUtil.GetDrDamageIntegrationEnabled() == false)); end
    if UI.cbBFCooldownTextGeneral then UI.cbBFCooldownTextGeneral:SetChecked(BFUtil and BFUtil.GetNativeCooldownTextEnabled and BFUtil.GetNativeCooldownTextEnabled() or false); end
    if UI.cbBFCooldownText then UI.cbBFCooldownText:SetChecked(BFUtil and BFUtil.GetNativeCooldownTextEnabled and BFUtil.GetNativeCooldownTextEnabled() or false); end
    if UI.cbOmniCCCooldownText then UI.cbOmniCCCooldownText:SetChecked(BFUtil and BFUtil.GetOmniCCCooldownTextEnabled and BFUtil.GetOmniCCCooldownTextEnabled() or false); end
    if UI.cbHideDrDamageCooldownText then UI.cbHideDrDamageCooldownText:SetChecked(BFUtil and BFUtil.GetHideDrDamageDuringCooldownTextEnabled and BFUtil.GetHideDrDamageDuringCooldownTextEnabled() or false); end
    if UI.cbOmniCCFallbackStyle then UI.cbOmniCCFallbackStyle:SetChecked(BFUtil and BFUtil.GetOmniCCFallbackStyleEnabled and BFUtil.GetOmniCCFallbackStyleEnabled() or false); end
    if UI.cbSharpTextPositioning then UI.cbSharpTextPositioning:SetChecked(BFUtil and BFUtil.GetSharpTextPositioningEnabled and BFUtil.GetSharpTextPositioningEnabled() or false); end
    if UI.textFontPresetDrop then UIDropDownMenu_SetText(UI.textFontPresetDrop, (BFUtil and BFUtil.GetTextFontPreset and BFUtil.GetTextFontPreset()) or "Legacy adaptive"); end
    if UI.numberFontPresetDrop then UIDropDownMenu_SetText(UI.numberFontPresetDrop, (BFUtil and BFUtil.GetNumberFontPreset and BFUtil.GetNumberFontPreset()) or "Default numbers"); end
    if UI.textStyleValueLabels and BFUtil and BFUtil.GetButtonTextStyleValue then
        for settingName, label in pairs(UI.textStyleValueLabels) do
            if label then label:SetText(tostring(BFUtil.GetButtonTextStyleValue(settingName) or "")); end
        end
    end
    if UI.cbCooldownRangeColors then UI.cbCooldownRangeColors:SetChecked(BFUtil and BFUtil.GetCooldownRangeColorsEnabled and BFUtil.GetCooldownRangeColorsEnabled() or false); end
    if UI.textColorSwatches and BFUtil and BFUtil.GetButtonTextColor then
        for settingName, button in pairs(UI.textColorSwatches) do
            local r, g, b, a = BFUtil.GetButtonTextColor(settingName);
            if button and button.Swatch then button.Swatch:SetTexture(r or 1, g or 1, b or 1, a or 1); end
            if button and button.SetBackdropBorderColor then button:SetBackdropBorderColor(r or 1, g or 1, b or 1, 1); end
        end
    end
    BF_UI_SelectCompatibilityDefaults();
    if UI.compatStatusText then UI.compatStatusText:SetText(BF_UI_CompatibilityStatusText()); end
    if UI.compatABSDrop then UIDropDownMenu_SetText(UI.compatABSDrop, UI.compatABSProfile or ""); end
    if UI.compatABSBarDrop then UIDropDownMenu_SetText(UI.compatABSBarDrop, UI.compatABSBar or "Action Bar 1 (1-12)"); end
    if UI.compatKBPDrop then UIDropDownMenu_SetText(UI.compatKBPDrop, UI.compatKBPProfile or ""); end
    if UI.cbCompatUseKBP then UI.cbCompatUseKBP:SetChecked(UI.compatUseKBPKeys and true or false); end
    if UI.cbCompatCenterABS then UI.cbCompatCenterABS:SetChecked(UI.compatCenterABS and true or false); end
    if UI.stanceLockText then UI.stanceLockText:SetText(BF_UI_GetStanceLockSummary(UI.selectedStanceGroup)); end
    BF_UI_SelectExportDefaults();
    if UI.exportTypeDrop then UIDropDownMenu_SetText(UI.exportTypeDrop, UI.exportType or "Current layout"); end
    if UI.exportModeDrop then UIDropDownMenu_SetText(UI.exportModeDrop, UI.exportMode or "Full"); end
    if UI.exportProfileDrop then UIDropDownMenu_SetText(UI.exportProfileDrop, UI.exportProfile or UI.selectedProfile or ""); end
    if UI.exportBarDrop then UIDropDownMenu_SetText(UI.exportBarDrop, UI.exportBar or UI.selectedBar or ""); end
    if UI.exportGroupDrop then UIDropDownMenu_SetText(UI.exportGroupDrop, UI.exportGroup or UI.selectedStanceGroup or ""); end

    local bar = BF_UI_GetSelectedBar();
    if bar and bar.BarSave then
        local save = bar.BarSave;
        local managed = BF_UI_IsStanceManagedBar(bar);
        if UI.barNote then
            if managed then
                UI.barNote:SetText("Stance page: group="..tostring(save["StanceGroup"]).." / page="..tostring(save["StancePage"])..". Its visibility is controlled by the Stance tab.");
            else
                UI.barNote:SetText("Regular ButtonForge bar.");
            end
        end
        local rows = BF_UI_ClampNumber(save["Rows"] or bar.Rows, 1, 40, 1, true);
        local cols = BF_UI_ClampNumber(save["Cols"] or bar.Cols, 1, 40, 1, true);
        local scale = BF_UI_ClampNumber(save["Scale"], 0.2, 3, 1, false);
        local gap = BF_UI_ClampNumber(save["ButtonGap"] or Const.BG, 0, 64, 0, true);
        local alpha = BF_UI_ClampNumber(save["Alpha"], 0, 1, 1, false);
        BF_UI_SetEditText(UI.rowsBox, BF_UI_FormatNumber(rows));
        BF_UI_SetEditText(UI.colsBox, BF_UI_FormatNumber(cols));
        BF_UI_SetEditText(UI.scaleBox, BF_UI_FormatNumber(scale));
        BF_UI_SetEditText(UI.gapBox, BF_UI_FormatNumber(gap));
        BF_UI_SetEditText(UI.alphaBox, BF_UI_FormatNumber(alpha));
        local left, top = BF_UI_GetFramePositionForBar(bar);
        BF_UI_SetEditText(UI.posXBox, BF_UI_FormatNumber(left or save["Left"] or 0));
        BF_UI_SetEditText(UI.posYBox, BF_UI_FormatNumber(top or save["Top"] or 0));
        if UI.visBox then
            if managed then
                BF_UI_SetEditText(UI.visBox, "Managed by Stance tab: "..tostring(save["StanceLiveVDriver"] or save["VDriver"] or ""), 0.55, 0.55, 0.55);
                UI.visBox:ClearFocus();
                BF_UI_ClearAdvancedVisibilityChecks();
            else
                local driver = tostring(save["VDriver"] or "");
                BF_UI_SetEditText(UI.visBox, driver, 1, 1, 1);
                BF_UI_SetVisibilityChecksFromDriver(driver);
            end
        end
        if UI.visApply then if managed then UI.visApply:Disable(); else UI.visApply:Enable(); end end
        if UI.visCopyDrop then UIDropDownMenu_SetText(UI.visCopyDrop, UI.visCopySourceBar or UI.selectedBar or ""); end
        if UI.cbTooltips then UI.cbTooltips:SetChecked(save["TooltipsOn"] and true or false); end
        if UI.cbLocked then UI.cbLocked:SetChecked(save["ButtonsLocked"] and true or false); end
        if UI.cbEmpty then UI.cbEmpty:SetChecked(not (save["GridAlwaysOn"] and true or false)); end
        if UI.cbMacroText then UI.cbMacroText:SetChecked(save["MacroTextOn"] ~= false); end
        if UI.cbKeyText then UI.cbKeyText:SetChecked(save["KeyBindTextOn"] ~= false); end
        if UI.cbHideVehicle then UI.cbHideVehicle:SetChecked(save["HVehicle"] and true or false); end
        if UI.cbHideSpec1 then UI.cbHideSpec1:SetChecked(save["HSpec1"] and true or false); end
        if UI.cbHideSpec2 then UI.cbHideSpec2:SetChecked(save["HSpec2"] and true or false); end
    else
        BF_UI_SetEditText(UI.rowsBox, "");
        BF_UI_SetEditText(UI.colsBox, "");
        BF_UI_SetEditText(UI.scaleBox, "");
        BF_UI_SetEditText(UI.gapBox, "");
        BF_UI_SetEditText(UI.alphaBox, "");
        BF_UI_SetEditText(UI.posXBox, "");
        BF_UI_SetEditText(UI.posYBox, "");
        BF_UI_SetEditText(UI.visBox, "", 1, 1, 1);
        BF_UI_ClearAdvancedVisibilityChecks();
        if UI.barNote then UI.barNote:SetText(""); end
        if UI.visApply then UI.visApply:Enable(); end
        if UI.visCopyDrop then UIDropDownMenu_SetText(UI.visCopyDrop, UI.visCopySourceBar or ""); end
    end
end


-- Refresh wrapper for the compact Interface Options profile panel.
local BF_UI_CoreRefresh = ButtonForge_FullUI_Refresh;
function ButtonForge_FullUI_Refresh()
    if BF_UI_CoreRefresh then BF_UI_CoreRefresh(); end

    if UI.optProfileDrop then UIDropDownMenu_SetText(UI.optProfileDrop, UI.selectedProfile or ""); end
    if UI.optCopyDrop then
        if UI.copyProfile and not BF_UI_ProfileExists(UI.copyProfile) then UI.copyProfile = nil; end
        UIDropDownMenu_SetText(UI.optCopyDrop, UI.copyProfile or "");
    end
    if UI.optActiveText then
        local active = BF_UI_GetActiveProfile();
        local activeSub = BF_UI_GetActiveSubProfile();
        if activeSub then UI.optActiveText:SetText("Active setup: |cffffffff"..tostring(activeSub.ParentProfile).." > "..tostring(activeSub.SubProfile).."|r"); elseif active then UI.optActiveText:SetText("Active setup: |cffffffff"..active.."|r"); else UI.optActiveText:SetText("Active setup: |cff888888none yet|r"); end
    end
    if UI.optDetailText then
        local p = UI.selectedProfile and ButtonForgeGlobalProfiles[BF_UI_Key(UI.selectedProfile)];
        if p then
            local bars = type(p.Bars) == "table" and #p.Bars or 0;
            local dateText = p.Date and ("Saved: "..p.Date.."   ") or "";
            local charText = p.Char and p.Realm and ("From: "..p.Char.." - "..p.Realm.."   ") or "";
            UI.optDetailText:SetText(dateText..charText.."Bars: "..bars.."   Subprofiles: "..BF_UI_CountSubProfiles(UI.selectedProfile));
        else
            UI.optDetailText:SetText("No saved ButtonForge profiles yet. Use Create from Current.");
        end
    end
    if UI.dualSpecStatusText then UI.dualSpecStatusText:SetText(BF_UI_DualSpecStatusText()); end
    if UI.cbDualSpecKeybinds then UI.cbDualSpecKeybinds:SetChecked(BF_UI_DualSpecKeybindsEnabled()); end
    if UI.dualSpec1KeyDrop then UIDropDownMenu_SetText(UI.dualSpec1KeyDrop, BF_UI_GetDualSpecKeybindProfile(1)); end
    if UI.dualSpec2KeyDrop then UIDropDownMenu_SetText(UI.dualSpec2KeyDrop, BF_UI_GetDualSpecKeybindProfile(2)); end
    local dsBar = BF_UI_GetDualSpecBar();
    local dsSave = dsBar and dsBar.BarSave;
    if UI.dualSpecBarDrop then UIDropDownMenu_SetText(UI.dualSpecBarDrop, dsBar and BF_UI_BarLabel(dsBar) or ""); end
    if UI.dualSpecBehaviorDrop then UIDropDownMenu_SetText(UI.dualSpecBehaviorDrop, BF_UI_GetSpecBehaviorFromSave(dsSave)); end
    if UI.dualSpecContentDrop then UIDropDownMenu_SetText(UI.dualSpecContentDrop, BF_UI_GetButtonContentBehaviorFromSave(dsSave)); end
    if UI.dualSpecLayoutDrop then UIDropDownMenu_SetText(UI.dualSpecLayoutDrop, BF_UI_GetLayoutBehaviorFromSave(dsSave)); end
    if UI.cbDualHideSpec1 then UI.cbDualHideSpec1:SetChecked(dsSave and dsSave["HSpec1"] and true or false); end
    if UI.cbDualHideSpec2 then UI.cbDualHideSpec2:SetChecked(dsSave and dsSave["HSpec2"] and true or false); end
    if UI.dualSpecBarNote then UI.dualSpecBarNote:SetText(BF_UI_DualSpecSelectedSummary(dsSave)); end
    if UI.dualSpecBarDetailNote then UI.dualSpecBarDetailNote:SetText(BF_UI_DualSpecSelectedDetailSummary(dsSave)); end
    if UI.dualSpecBarLastNote then UI.dualSpecBarLastNote:SetText(BF_UI_DualSpecSelectedLastSummary(dsSave)); end
    if UI.dualSpecButtonsNote then
        if dsSave then local s1=BF_UI_DualSpecButtonSlots(dsSave,1); local s2=BF_UI_DualSpecButtonSlots(dsSave,2); local last=dsSave.DualSpecLastAppliedSpec and ("Spec "..tostring(dsSave.DualSpecLastAppliedSpec)) or "none"; UI.dualSpecButtonsNote:SetText("Mode: |cffffffff"..BF_UI_GetButtonContentBehaviorFromSave(dsSave).."|r   Spec 1 slots: |cffffffff"..s1.."|r   Spec 2 slots: |cffffffff"..s2.."|r   Last applied/captured: |cffffffff"..last.."|r"); else UI.dualSpecButtonsNote:SetText("No bar selected."); end
    end
    if UI.dualSpecLayoutNote then
        if dsSave then local s1=BF_UI_DualSpecYesNo(BF_UI_DualSpecLayoutStored(dsSave,1)); local s2=BF_UI_DualSpecYesNo(BF_UI_DualSpecLayoutStored(dsSave,2)); local last=dsSave.DualSpecLastAppliedLayoutSpec and ("Spec "..tostring(dsSave.DualSpecLastAppliedLayoutSpec)) or "none"; UI.dualSpecLayoutNote:SetText("Mode: |cffffffff"..BF_UI_GetLayoutBehaviorFromSave(dsSave).."|r   Spec 1 snapshot: |cffffffff"..s1.."|r   Spec 2 snapshot: |cffffffff"..s2.."|r   Last applied/captured: |cffffffff"..last.."|r"); else UI.dualSpecLayoutNote:SetText("No bar selected."); end
    end
    if UI.exportSubDrop then
        if not UI.exportProfile or not BF_UI_ProfileExists(UI.exportProfile) then UI.exportProfile = UI.selectedProfile; end
        if UI.exportSubProfile and not BF_UI_SubProfileExists(UI.exportProfile, UI.exportSubProfile) then UI.exportSubProfile = nil; end
        if not UI.exportSubProfile then local names = BF_UI_GetSubProfileNames(UI.exportProfile); UI.exportSubProfile = names[1]; end
        UIDropDownMenu_SetText(UI.exportSubDrop, UI.exportSubProfile or "");
    end
    if UI.importSubParentDrop then
        if not UI.importSubParentProfile or not BF_UI_ProfileExists(UI.importSubParentProfile) then UI.importSubParentProfile = UI.selectedProfile; end
        UIDropDownMenu_SetText(UI.importSubParentDrop, UI.importSubParentProfile or "");
    end
    if UI.compatKBPSourceBarDrop then UIDropDownMenu_SetText(UI.compatKBPSourceBarDrop, UI.compatKBPSourceBar or UI.compatABSBar or "Action Bar 1 (1-12)"); end
    if UI.compatKBPDestBarDrop then UIDropDownMenu_SetText(UI.compatKBPDestBarDrop, UI.selectedBar or ""); end

    if UI.bfMacroFolderDrop then
        BF_UI_SelectFirstBFMacroFolderIfNeeded();
        UIDropDownMenu_SetText(UI.bfMacroFolderDrop, UI.bfMacroFolder or "All folders");
        if UI.bfMacroFolderNameBox and (not UI.bfMacroFolderNameBox:HasFocus()) then
            local fName = (UI.bfMacroFolder ~= "All folders" and UI.bfMacroFolder ~= "Unfiled") and UI.bfMacroFolder or "";
            BF_UI_SetEditText(UI.bfMacroFolderNameBox, fName);
        end
    end
    if UI.bfMacroDrop then
        BF_UI_SelectFirstBFMacroIfNeeded();
        UIDropDownMenu_SetText(UI.bfMacroDrop, UI.selectedBFMacro or "");
        BF_UI_LoadBFMacroFields(false);
        BF_UI_UpdateBFMacroIconPreview();
    end
    if UI.bfMacroAssignBarDrop then
        if not UI.bfMacroAssignBar or not BF_UI_FindBar(UI.bfMacroAssignBar) then UI.bfMacroAssignBar = UI.selectedBar; end
        UIDropDownMenu_SetText(UI.bfMacroAssignBarDrop, UI.bfMacroAssignBar or "");
    end
    if UI.bfMacroBlizzDrop then UIDropDownMenu_SetText(UI.bfMacroBlizzDrop, UI.bfMacroBlizzSource or ""); end
    if ButtonForgeKeybindGUIFrame and ButtonForgeKeybindGUIFrame:IsShown() and BF_UI_KeybindGUI_UpdateRows then
        BF_UI_KeybindGUI_UpdateRows();
    end
end

local function BF_UI_CreateBackdropFrame()
    local f = CreateFrame("Frame", "ButtonForgeFullUIFrame", UIParent);
    f:SetHeight(650);
    f:SetPoint("CENTER");
    f:SetClampedToScreen(true);
    -- Keep the standalone GUI above Blizzard's Interface Options frame.
    f:SetFrameStrata("FULLSCREEN_DIALOG");
    f:SetFrameLevel(100);
    f:SetToplevel(true);
    f:SetMovable(true);
    f:EnableMouse(true);
    f:RegisterForDrag("LeftButton");
    f:SetScript("OnDragStart", f.StartMoving);
    f:SetScript("OnDragStop", f.StopMovingOrSizing);
    f:Hide();

    f:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 }
    });
    f:SetBackdropColor(0.02, 0.02, 0.02, 0.72);
    f:SetBackdropBorderColor(0.55, 0.55, 0.55, 1);

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge");
    title:SetPoint("TOP", f, "TOP", 0, -10);
    title:SetText("ButtonForge");
    f.title = title;

    local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton");
    closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -4);
    closeBtn:SetScript("OnClick", function() f:Hide(); end);

    -- ESC-close behavior is optional and controlled from General. It is off by default
    -- because Blizzard's Interface Options also uses CloseSpecialWindows.
    BF_UI_ApplyEscapeCloseSetting();
    return f;
end


local function BF_UI_FitStandaloneGUI(frame)
    local screenWidth, screenHeight = UIParent:GetWidth(), UIParent:GetHeight();
    local screenPadding = 16;
    if screenWidth <= screenPadding or screenHeight <= screenPadding then return; end
    local scale = math.min(1, (screenWidth - screenPadding) / frame:GetWidth(), (screenHeight - screenPadding) / frame:GetHeight());
    if frame:GetScale() ~= scale then frame:SetScale(scale); end
end

local function BF_UI_CreateScrollablePage(parent, name, contentHeight, pageTop)
    local page = CreateFrame("Frame", nil, parent);
    page:SetPoint("TOPLEFT", parent, "TOPLEFT", 28, -pageTop);
    page:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -28, 24);
    page:Hide();

    local scroll = CreateFrame("ScrollFrame", "ButtonForgeFullUI"..name.."ScrollFrame", page, "UIPanelScrollFrameTemplate");
    scroll:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0);
    scroll:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -24, 0);
    scroll:EnableMouseWheel(true);

    local child = CreateFrame("Frame", nil, scroll);
    child:SetWidth(800);
    child:SetHeight(contentHeight or 720);
    scroll:SetScrollChild(child);

    scroll:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll() or 0;
        local maxScroll = self:GetVerticalScrollRange() or 0;
        local step = 36;
        if delta and delta < 0 then
            self:SetVerticalScroll(math.min(maxScroll, current + step));
        else
            self:SetVerticalScroll(math.max(0, current - step));
        end
    end);

    page.ScrollFrame = scroll;
    page.ScrollChild = child;
    return page, child;
end

local function BF_UI_BuildStandaloneGUI()
    if UI.guiBuilt then return; end
    UI.guiBuilt = true;
    BF_UI_RegisterPopups();

    local f = BF_UI_CreateBackdropFrame();
    UI.frame = f;

    UI.tabs = {};
    UI.pages = {};
    UI.pageContents = {};
    local tabDefs = {
        { key = "General",  label = "General",      width = 60 },
        { key = "Profiles", label = "Profiles",     width = 64 },
        { key = "Macros",   label = "Macros",       width = 64 },
        { key = "Transfer", label = "Transfer",     width = 68 },
        { key = "Blizzard", label = "Blizzard Frames", width = 112 },
        { key = "Bars",     label = "Bars",         width = 46 },
        { key = "Stance",   label = "Stance Pages",  width = 86 },
        { key = "DualSpec", label = "Dual Spec",    width = 72 },
        { key = "Tools",    label = "Tools",        width = 48 },
        { key = "Compat",   label = "Integrations", width = 88 },
        { key = "Repair",   label = "Repair",       width = 56 },
        { key = "Import",   label = "Import/Export", width = 96 },
        { key = "Help",     label = "Help",         width = 48 },
        { key = "Commands", label = "Commands",     width = 78 },
    };
    local tabInset, tabGap, tabTop, tabHeight = 18, 6, 34, 24;
    local pageTop = tabTop + tabHeight + 16;
    local tabX = tabInset;
    for i = 1, #tabDefs do
        local def = tabDefs[i];
        local name = def.key;
        local label = def.label or def.key;
        local width = def.width or 64;
        local b = CreateFrame("Button", "ButtonForgeFullUITab"..tostring(i), f, "UIPanelButtonTemplate");
        b:SetWidth(width);
        b:SetHeight(tabHeight);
        b:SetPoint("TOPLEFT", f, "TOPLEFT", tabX, -tabTop);
        tabX = tabX + width + tabGap;
        b:SetText(label);
        b:SetScript("OnClick", function() BF_UI_ShowTab(name); end);
        UI.tabs[name] = b;
    end
    f:SetWidth(tabX - tabGap + tabInset);

    for _, def in ipairs(tabDefs) do
        local name = def.key;
        if name == "General" then
            local page, content = BF_UI_CreateScrollablePage(f, name, 1205, pageTop);
            UI.pages[name] = page;
            UI.pageContents[name] = content;
        elseif name == "Profiles" then
            local page, content = BF_UI_CreateScrollablePage(f, name, 940, pageTop);
            UI.pages[name] = page;
            UI.pageContents[name] = content;
        elseif name == "Macros" then
            local page, content = BF_UI_CreateScrollablePage(f, name, 1360, pageTop);
            UI.pages[name] = page;
            UI.pageContents[name] = content;
        elseif name == "Tools" then
            local page, content = BF_UI_CreateScrollablePage(f, name, 1140, pageTop);
            UI.pages[name] = page;
            UI.pageContents[name] = content;
        elseif name == "Compat" then
            local page, content = BF_UI_CreateScrollablePage(f, name, 900, pageTop);
            UI.pages[name] = page;
            UI.pageContents[name] = content;
        elseif name == "Blizzard" then
            local page, content = BF_UI_CreateScrollablePage(f, name, 1460, pageTop);
            UI.pages[name] = page;
            UI.pageContents[name] = content;
        elseif name == "Bars" then
            local page, content = BF_UI_CreateScrollablePage(f, name, 1500, pageTop);
            UI.pages[name] = page;
            UI.pageContents[name] = content;
        elseif name == "DualSpec" then
            local page, content = BF_UI_CreateScrollablePage(f, name, 1230, pageTop);
            UI.pages[name] = page;
            UI.pageContents[name] = content;
        elseif name == "Import" then
            local page, content = BF_UI_CreateScrollablePage(f, name, 920, pageTop);
            UI.pages[name] = page;
            UI.pageContents[name] = content;
        else
            local page = CreateFrame("Frame", nil, f);
            page:SetPoint("TOPLEFT", f, "TOPLEFT", 28, -pageTop);
            page:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -28, 24);
            page:Hide();
            UI.pages[name] = page;
            UI.pageContents[name] = page;
        end
    end

    BF_UI_FitStandaloneGUI(f);
    f:RegisterEvent("DISPLAY_SIZE_CHANGED");
    f:SetScript("OnEvent", BF_UI_FitStandaloneGUI);

    BF_UI_BuildGeneral(UI.pageContents.General);
    BF_UI_BuildCompatibility(UI.pageContents.Compat);
    BF_UI_BuildProfiles(UI.pageContents.Profiles);
    BF_UI_BuildMacros(UI.pageContents.Macros);
    BF_UI_BuildTransfer(UI.pageContents.Transfer);
    if Util.BuildBlizzardFramesPage then
        Util.BuildBlizzardFramesPage(UI.pageContents.Blizzard, {
            Label = BF_UI_CreateLabel, Panel = BF_UI_CreatePanel, Button = BF_UI_CreateButton,
            Check = BF_UI_CreateCheck, Edit = BF_UI_CreateEditBox, SetEdit = BF_UI_SetEditText, Tooltip = BF_UI_Tooltip, DropDown = BF_UI_CreateDropDown,
        });
    end
    BF_UI_BuildBars(UI.pageContents.Bars);
    BF_UI_BuildStance(UI.pageContents.Stance);
    BF_UI_BuildDualSpec(UI.pageContents.DualSpec);
    BF_UI_BuildTools(UI.pageContents.Tools);
    BF_UI_BuildRepair(UI.pageContents.Repair);
    BF_UI_BuildImportExport(UI.pageContents.Import);
    BF_UI_BuildHelp(UI.pageContents.Help);
    BF_UI_BuildCommands(UI.pageContents.Commands);

    f:SetScript("OnShow", function(self)
        BF_UI_FitStandaloneGUI(self);
        BF_UI_ApplyEscapeCloseSetting();
        ButtonForge_FullUI_Refresh();
        BF_UI_ShowTab(UI.tab or "General");
    end);

    BF_UI_ShowTab("General");
    ButtonForge_FullUI_Refresh();
end

function ButtonForge_GUI_Show(tab)
    BF_UI_BuildStandaloneGUI();
    if tab then UI.tab = tab; end
    ButtonForgeFullUIFrame:Show();
    ButtonForgeFullUIFrame:Raise();
    BF_UI_ShowTab(UI.tab or "General");
    ButtonForge_FullUI_Refresh();
end

function ButtonForge_GUI_Hide()
    if ButtonForgeFullUIFrame then ButtonForgeFullUIFrame:Hide(); end
end

function ButtonForge_GUI_Toggle(tab)
    BF_UI_BuildStandaloneGUI();
    if ButtonForgeFullUIFrame:IsShown() then
        ButtonForgeFullUIFrame:Hide();
    else
        ButtonForge_GUI_Show(tab);
    end
end

local function BF_UI_BuildOptionsProfiles(parent)
    BF_UI_RegisterPopups();

    BF_UI_CreateLabel(parent, "Profiles", 20, -92, "GameFontNormalLarge");
    BF_UI_CreateLabel(parent, "Selected profile:", 20, -126, "GameFontNormal");
    UI.optProfileDrop = BF_UI_CreateDropDown(parent, "ButtonForgeOptionsProfileDropDown", 220, 4, -146,
        BF_UI_GetProfileNames,
        function() BF_UI_SelectFirstProfileIfNeeded(); return UI.selectedProfile; end,
        function(item) UI.selectedProfile = item; ButtonForge_FullUI_Refresh(); end);

    BF_UI_CreateButton(parent, "Create from Current", 128, 20, -188, function() StaticPopup_Show("BUTTONFORGE_PROFILE_CREATE"); end);
    BF_UI_CreateButton(parent, "Save Current", 100, 156, -188, function()
        if not UI.selectedProfile or not BF_UI_ProfileExists(UI.selectedProfile) then StaticPopup_Show("BUTTONFORGE_PROFILE_CREATE"); else StaticPopup_Show("BUTTONFORGE_PROFILE_SAVE_OVERWRITE"); end
    end);
    BF_UI_CreateButton(parent, "Load Selected", 104, 264, -188, function()
        if not UI.selectedProfile or not BF_UI_ProfileExists(UI.selectedProfile) then BF_UI_Print("Select a profile first.", 1, 0.2, 0.2); return; end
        if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot load profiles during combat.", 1, 0.2, 0.2); return; end
        StaticPopup_Show("BUTTONFORGE_PROFILE_LOAD_CONFIRM");
    end);

    BF_UI_CreateButton(parent, "Rename", 76, 20, -218, function()
        if not UI.selectedProfile or not BF_UI_ProfileExists(UI.selectedProfile) then BF_UI_Print("Select a profile first.", 1, 0.2, 0.2); return; end
        StaticPopup_Show("BUTTONFORGE_PROFILE_RENAME");
    end);
    BF_UI_CreateButton(parent, "Delete", 76, 104, -218, function()
        if not UI.selectedProfile or not BF_UI_ProfileExists(UI.selectedProfile) then BF_UI_Print("Select a profile first.", 1, 0.2, 0.2); return; end
        StaticPopup_Show("BUTTONFORGE_PROFILE_DELETE_CONFIRM");
    end);
    BF_UI_CreateButton(parent, "Load Template", 104, 188, -218, function()
        if not UI.selectedProfile or not BF_UI_ProfileExists(UI.selectedProfile) then BF_UI_Print("Select a profile first.", 1, 0.2, 0.2); return; end
        if InCombatLockdown and InCombatLockdown() then BF_UI_Print("Cannot load profiles during combat.", 1, 0.2, 0.2); return; end
        StaticPopup_Show("BUTTONFORGE_PROFILE_LOAD_TEMPLATE_CONFIRM");
    end);

    BF_UI_CreateLabel(parent, "Copy from profile:", 20, -260, "GameFontNormal");
    UI.optCopyDrop = BF_UI_CreateDropDown(parent, "ButtonForgeOptionsCopyProfileDropDown", 220, 4, -280,
        BF_UI_GetProfileNames,
        function() return UI.copyProfile; end,
        function(item) UI.copyProfile = item; ButtonForge_FullUI_Refresh(); end);
    BF_UI_CreateButton(parent, "Copy to New Profile", 140, 20, -322, function()
        if not UI.copyProfile and UI.selectedProfile then UI.copyProfile = UI.selectedProfile; end
        if not UI.copyProfile or not BF_UI_ProfileExists(UI.copyProfile) then BF_UI_Print("Select a source profile first.", 1, 0.2, 0.2); return; end
        StaticPopup_Show("BUTTONFORGE_PROFILE_DUPLICATE");
    end);

    -- Compact Blizzard options panel intentionally stops here.
    -- Full profile details live in the standalone ButtonForge GUI.
end

local function BF_UI_BuildOptionsPanel()
    if UI.optionsBuilt then return; end
    local parent = BFConfigPage;
    if not parent then return; end
    UI.optionsBuilt = true;
    BF_UI_RegisterPopups();

    if BFConfigPageToolbarToggle then
        BFConfigPageToolbarToggle:Show();
        BFConfigPageToolbarToggle:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, -48);
    end

    local open = CreateFrame("Button", "ButtonForgeOpenFullGUIButton", parent, "UIPanelButtonTemplate");
    open:SetWidth(130);
    open:SetHeight(22);
    open:ClearAllPoints();
    if BFConfigPageToolbarToggle then
        open:SetPoint("LEFT", BFConfigPageToolbarToggle, "RIGHT", 12, 0);
    else
        open:SetPoint("TOPLEFT", parent, "TOPLEFT", 252, -48);
    end
    open:SetText("ButtonForge GUI");
    open:SetScript("OnClick", function() ButtonForge_GUI_Show(); end);

    BF_UI_BuildOptionsProfiles(parent);
    parent:HookScript("OnShow", function() ButtonForge_FullUI_Refresh(); end);
    ButtonForge_FullUI_Refresh();
end

local function BF_UI_WrapSlashForGUI()
    if UI.slashWrapped then return; end
    if type(ButtonForge_BufoSlashHandler) ~= "function" then return; end
    UI.slashWrapped = true;
    local old = ButtonForge_BufoSlashHandler;
    ButtonForge_BufoSlashHandler = function(msg, editbox)
        local m = string.lower(BF_UI_Trim(msg or ""));
        if m == "-gui" or m == "gui" or m == "-ui" or m == "ui" then
            ButtonForge_GUI_Toggle();
            return;
        end
        return old(msg, editbox);
    end
end

local loader = CreateFrame("Frame");
loader:RegisterEvent("PLAYER_LOGIN");
loader:SetScript("OnEvent", function()
    BF_UI_BuildOptionsPanel();
    -- v1.71.037: public Show/Toggle entry points build the full GUI on demand.
    BF_UI_WrapSlashForGUI();
end);

-- The InterfaceOptions frame is created by XML before this file loads, so build the compact page now too.
BF_UI_BuildOptionsPanel();

SLASH_BUTTONFORGE_FULLGUI1 = "/bfgui";
SLASH_BUTTONFORGE_FULLGUI2 = "/bfui";
SlashCmdList["BUTTONFORGE_FULLGUI"] = function(msg) ButtonForge_GUI_Toggle(); end;

-- Compatibility aliases from alpha15/16/17.
ButtonForge_ProfileUI_Refresh = ButtonForge_FullUI_Refresh;
ButtonForge_FullUI_Toggle = ButtonForge_GUI_Toggle;
