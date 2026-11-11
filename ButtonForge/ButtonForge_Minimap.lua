--[[
    ButtonForge Minimap Button for WotLK 3.3.5a
    v1.71.034: keeps read-only Vehicle Resource widget launcher and scale/opacity polish.
    v1.70.010: minimap combo dropdowns can show the full modifier/mouse matrix.
    v1.70.007: minimap actions can open the Macros tab or Macro Manager.
]]

local Util = BFUtil;
local ICON = "Interface\\Icons\\INV_Misc_EngGizmos_02";
local DEFAULT_ANGLE = -45;
local DEFAULT_RADIUS = 80;

local ACTIONS = {
    { key = "Toggle edit mode", label = "Toggle edit mode" },
    { key = "Enable edit mode", label = "Enable edit mode" },
    { key = "Disable edit mode", label = "Disable edit mode" },
    { key = "Open GUI", label = "Open GUI" },
    { key = "Toggle GUI", label = "Toggle GUI" },
    { key = "Close GUI", label = "Close GUI" },
    { key = "Open General tab", label = "Open General tab" },
    { key = "Open Bars tab", label = "Open Bars tab" },
    { key = "Open Profiles tab", label = "Open Profiles tab" },
    { key = "Open Macros tab", label = "Open Macros tab" },
    { key = "Open Macro Manager", label = "Open Macro Manager" },
    { key = "Open Vehicle Probe", label = "Open Vehicle Probe" },
    { key = "Open Vehicle Cockpit", label = "Open Vehicle Cockpit" },
    { key = "Open Vehicle Resource", label = "Open Vehicle Resource" },
    { key = "Open Dual Spec tab", label = "Open Dual Spec tab" },
    { key = "Open Tools tab", label = "Open Tools tab" },
    { key = "Open Import/Export tab", label = "Open Import/Export tab" },
    { key = "Open Integrations tab", label = "Open Integrations tab" },
    { key = "Print bar list", label = "Print bar list" },
    { key = "Slash help", label = "Slash help" },
    { key = "Refresh visuals", label = "Refresh visuals" },
};
local ACTION_LABELS = {};
for i = 1, #ACTIONS do ACTION_LABELS[ACTIONS[i].key] = ACTIONS[i].label; end

local BUTTONS = { "LeftButton", "RightButton", "MiddleButton", "Button4", "Button5" };
local MODS = { "", "SHIFT-", "CTRL-", "ALT-", "CTRL-SHIFT-", "CTRL-ALT-", "SHIFT-ALT-", "CTRL-SHIFT-ALT-" };
local ORDERED_COMBOS = nil;
local MinimapButton = nil;

local function BF_MinimapAtan2(y, x)
    if math.atan2 then return math.atan2(y, x); end
    if atan2 then return atan2(y, x); end
    if x and x > 0 then return math.atan(y / x); end
    if x and x < 0 and y and y >= 0 then return math.atan(y / x) + math.pi; end
    if x and x < 0 and y and y < 0 then return math.atan(y / x) - math.pi; end
    if y and y > 0 then return math.pi / 2; end
    if y and y < 0 then return -math.pi / 2; end
    return 0;
end

local function Print(msg, r, g, b)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("ButtonForge: "..tostring(msg), r or 0.7, g or 1, b or 0.2); end
end

local function Settings()
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    local cfg = ButtonForgeGlobalSettings.MinimapButton;
    if type(cfg) ~= "table" then cfg = {}; ButtonForgeGlobalSettings.MinimapButton = cfg; end
    if cfg.Show == nil then cfg.Show = true; end
    if cfg.Locked == nil then cfg.Locked = false; end
    if cfg.Angle == nil then cfg.Angle = DEFAULT_ANGLE; end
    if cfg.Radius == nil then cfg.Radius = DEFAULT_RADIUS; end
    if cfg.DragCombo == nil then cfg.DragCombo = "LeftButton"; end
    if type(cfg.Actions) ~= "table" then cfg.Actions = {}; end
    if cfg.Actions["LeftButton"] == nil and cfg.Actions["RightButton"] == nil then
        cfg.Actions["LeftButton"] = "Toggle edit mode";
        cfg.Actions["RightButton"] = "Open GUI";
    end
    return cfg;
end

local function ComboFor(button)
    local combo = "";
    if IsControlKeyDown and IsControlKeyDown() then combo = combo.."CTRL-"; end
    if IsShiftKeyDown and IsShiftKeyDown() then combo = combo.."SHIFT-"; end
    if IsAltKeyDown and IsAltKeyDown() then combo = combo.."ALT-"; end
    return combo..tostring(button or "LeftButton");
end

local function PrettyCombo(combo)
    local text = tostring(combo or "");
    text = string.gsub(text, "LeftButton", "Left Click");
    text = string.gsub(text, "RightButton", "Right Click");
    text = string.gsub(text, "MiddleButton", "Middle Click");
    text = string.gsub(text, "Button4", "Button 4");
    text = string.gsub(text, "Button5", "Button 5");
    text = string.gsub(text, "CTRL%-", "CTRL+");
    text = string.gsub(text, "SHIFT%-", "SHIFT+");
    text = string.gsub(text, "ALT%-", "ALT+");
    return text;
end

local function ComboSortValue(combo)
    local score = 0;
    if string.find(combo, "CTRL%-") then score = score + 100; end
    if string.find(combo, "SHIFT%-") then score = score + 200; end
    if string.find(combo, "ALT%-") then score = score + 400; end
    local b = string.gsub(combo, "^.*%-", "");
    local idx = { LeftButton = 1, RightButton = 2, MiddleButton = 3, Button4 = 4, Button5 = 5 };
    return score + (idx[b] or 99);
end

local function OrderedAssignments()
    local cfg = Settings();
    local out = {};
    for combo, action in pairs(cfg.Actions or {}) do if action and action ~= "" then table.insert(out, combo); end end
    table.sort(out, function(a,b) return ComboSortValue(a) < ComboSortValue(b); end);
    return out;
end

local function AddComboChoice(out, seen, combo)
    if not combo or combo == "" or seen[combo] then return; end
    seen[combo] = true; table.insert(out, combo);
end

local function CompactComboChoices(extraCombo)
    local out, seen = {}, {};
    local common = { "LeftButton", "RightButton", "MiddleButton", "Button4", "Button5", "SHIFT-LeftButton", "CTRL-LeftButton", "ALT-LeftButton", "CTRL-SHIFT-LeftButton", "CTRL-ALT-LeftButton", "SHIFT-ALT-LeftButton", "CTRL-SHIFT-ALT-LeftButton" };
    for i = 1, #common do AddComboChoice(out, seen, common[i]); end
    local assigned = OrderedAssignments();
    for i = 1, #assigned do AddComboChoice(out, seen, assigned[i]); end
    AddComboChoice(out, seen, extraCombo);
    table.sort(out, function(a,b) return ComboSortValue(a) < ComboSortValue(b); end);
    return out;
end

local function InCombatBlocked(action)
    if not (InCombatLockdown and InCombatLockdown()) then return false; end
    if action == "Toggle edit mode" or action == "Enable edit mode" or action == "Disable edit mode" or action == "Refresh visuals" then
        Print("Cannot do that during combat.", 1, 0.2, 0.2); return true;
    end
    return false;
end

local function ToggleEditMode()
    if not BFConfigureLayer then return; end
    if BFConfigureLayer:IsShown() then BFConfigureLayer:Hide(); else BFConfigureLayer:Show(); end
end

local function RunAction(action)
    if not action or action == "" then return; end
    if InCombatBlocked(action) then return; end
    if action == "Toggle edit mode" then ToggleEditMode();
    elseif action == "Enable edit mode" then if BFConfigureLayer then BFConfigureLayer:Show(); end
    elseif action == "Disable edit mode" then if BFConfigureLayer then BFConfigureLayer:Hide(); end
    elseif action == "Open GUI" then if ButtonForge_GUI_Show then ButtonForge_GUI_Show(); end
    elseif action == "Toggle GUI" then if ButtonForge_GUI_Toggle then ButtonForge_GUI_Toggle(); end
    elseif action == "Close GUI" then if ButtonForge_GUI_Hide then ButtonForge_GUI_Hide(); end
    elseif action == "Open General tab" then if ButtonForge_GUI_Show then ButtonForge_GUI_Show("General"); end
    elseif action == "Open Bars tab" then if ButtonForge_GUI_Show then ButtonForge_GUI_Show("Bars"); end
    elseif action == "Open Profiles tab" then if ButtonForge_GUI_Show then ButtonForge_GUI_Show("Profiles"); end
    elseif action == "Open Macros tab" then if ButtonForge_GUI_Show then ButtonForge_GUI_Show("Macros"); end
    elseif action == "Open Macro Manager" then if ButtonForge_OpenBFMacroManager then ButtonForge_OpenBFMacroManager(); elseif ButtonForge_GUI_Show then ButtonForge_GUI_Show("Macros"); end
    elseif action == "Open Vehicle Probe" then if ButtonForge_OpenVehiclePossessProbe then ButtonForge_OpenVehiclePossessProbe(); end
    elseif action == "Open Vehicle Cockpit" then if ButtonForge_OpenVehicleCockpitPreview then ButtonForge_OpenVehicleCockpitPreview(); elseif ButtonForge_OpenVehiclePossessProbe then ButtonForge_OpenVehiclePossessProbe(); end
    elseif action == "Open Vehicle Resource" then if ButtonForge_OpenVehicleResourceWidget then ButtonForge_OpenVehicleResourceWidget(); end
    elseif action == "Open Dual Spec tab" then if ButtonForge_GUI_Show then ButtonForge_GUI_Show("DualSpec"); end
    elseif action == "Open Tools tab" then if ButtonForge_GUI_Show then ButtonForge_GUI_Show("Tools"); end
    elseif action == "Open Import/Export tab" then if ButtonForge_GUI_Show then ButtonForge_GUI_Show("Import"); end
    elseif action == "Open Integrations tab" then if ButtonForge_GUI_Show then ButtonForge_GUI_Show("Compat"); end
    elseif action == "Print bar list" then local fn = SlashCmdList and (SlashCmdList.BUFO or SlashCmdList.BUFO_WOTLK); if fn then fn("-list"); end
    elseif action == "Slash help" then local fn = SlashCmdList and (SlashCmdList.BUFO or SlashCmdList.BUFO_WOTLK); if fn then fn("-help"); end
    elseif action == "Refresh visuals" then if BFUtil and BFUtil.RefreshLiveButtonVisuals then BFUtil.RefreshLiveButtonVisuals(true, true); end
    end
end

local function UpdateTooltip(self)
    if not GameTooltip or not self then return; end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT");
    local version = (GetAddOnMetadata and GetAddOnMetadata("ButtonForge", "Version")) or "";
    GameTooltip:AddLine("ButtonForge"..(version ~= "" and ("  v"..tostring(version)) or ""), 0.7, 1, 0.2);
    local assignments = OrderedAssignments();
    if #assignments == 0 then GameTooltip:AddLine("No click actions assigned.", 0.8, 0.8, 0.8);
    else
        for i = 1, #assignments do
            local combo = assignments[i]; local action = Settings().Actions[combo];
            GameTooltip:AddLine(PrettyCombo(combo)..": |cffffffff"..tostring(ACTION_LABELS[action] or action).."|r", 0.9, 0.9, 0.9);
        end
    end
    local cfg = Settings();
    if not cfg.Locked then GameTooltip:AddLine(PrettyCombo(cfg.DragCombo or "LeftButton")..": drag to move", 0.5, 0.7, 1); end
    GameTooltip:Show();
end

local function UpdatePosition()
    if not MinimapButton or not Minimap then return; end
    local cfg = Settings();
    local angle = math.rad(tonumber(cfg.Angle) or DEFAULT_ANGLE);
    local radius = tonumber(cfg.Radius) or DEFAULT_RADIUS;
    MinimapButton:ClearAllPoints();
    MinimapButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius);
end

local function Refresh()
    if not MinimapButton then return; end
    local cfg = Settings();
    if cfg.Show then MinimapButton:Show(); else MinimapButton:Hide(); end
    UpdatePosition();
end

local function UpdateDrag(self)
    local cfg = Settings();
    local mx, my = Minimap:GetCenter(); local px, py = GetCursorPosition(); local scale = Minimap:GetEffectiveScale() or 1;
    px, py = px / scale, py / scale;
    cfg.Angle = math.deg(BF_MinimapAtan2(py - my, px - mx));
    UpdatePosition();
end

local function CreateButton()
    if MinimapButton or not Minimap then return; end
    local b = CreateFrame("Button", "ButtonForgeMinimapButton", Minimap);
    MinimapButton = b;
    b:SetWidth(31); b:SetHeight(31); b:SetFrameStrata("MEDIUM"); b:SetMovable(false); b:EnableMouse(true);
    b:RegisterForClicks("AnyUp");
    b:RegisterForDrag("LeftButton", "RightButton", "MiddleButton", "Button4", "Button5");

    local icon = b:CreateTexture(nil, "BACKGROUND");
    icon:SetWidth(20); icon:SetHeight(20);
    -- Align with MiniMap-TrackingBorder's actual hole. Centering the icon makes it appear outside the ring.
    icon:SetPoint("TOPLEFT", b, "TOPLEFT", 7, -5);
    icon:SetTexture(ICON); icon:SetTexCoord(0.08, 0.92, 0.08, 0.92); b.Icon = icon;

    local border = b:CreateTexture(nil, "OVERLAY");
    border:SetWidth(53); border:SetHeight(53); border:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0);
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder"); b.Border = border;

    b:SetScript("OnEnter", function(self) UpdateTooltip(self); end);
    b:SetScript("OnLeave", function(self) if GameTooltip then GameTooltip:Hide(); end end);
    b:SetScript("OnMouseDown", function(self, button)
        local cfg = Settings(); self.DownCombo = ComboFor(button); self.DragMayMove = (not cfg.Locked) and (self.DownCombo == (cfg.DragCombo or "LeftButton"));
    end);
    b:SetScript("OnClick", function(self, button)
        if self.WasDragging then self.WasDragging = nil; return; end
        local action = Settings().Actions[ComboFor(button)]; if action then RunAction(action); end
        if GameTooltip and GameTooltip:IsOwned(self) then UpdateTooltip(self); end
    end);
    b:SetScript("OnDragStart", function(self)
        if Settings().Locked or not self.DragMayMove then return; end
        self.WasDragging = true; self:SetScript("OnUpdate", UpdateDrag);
    end);
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil); self.DragMayMove = nil; UpdatePosition(); end);
    Refresh();
end

function Util.MinimapGetClickComboChoices()
    -- v1.70.010: show the same full combo matrix used by Macro Manager quick combo menus.
    return Util.MinimapGetAllClickComboChoices();
end
function Util.MinimapGetAllClickComboChoices()
    if ORDERED_COMBOS then return ORDERED_COMBOS; end
    ORDERED_COMBOS = {}; for i = 1, #MODS do for j = 1, #BUTTONS do table.insert(ORDERED_COMBOS, MODS[i]..BUTTONS[j]); end end
    return ORDERED_COMBOS;
end
function Util.MinimapGetActionChoices() local out = {}; for i = 1, #ACTIONS do table.insert(out, ACTIONS[i].key); end return out; end
function Util.MinimapGetAssignment(combo) return Settings().Actions[combo]; end
function Util.MinimapSetAssignment(combo, action)
    if not combo or combo == "" or not action or action == "" then return; end
    Settings().Actions[combo] = action; Refresh(); Print("Minimap action set: "..PrettyCombo(combo).." -> "..tostring(ACTION_LABELS[action] or action), 0.7, 1, 0.2);
end
function Util.MinimapRemoveAssignment(combo)
    if not combo or combo == "" then return; end
    Settings().Actions[combo] = nil; Refresh(); Print("Minimap action removed: "..PrettyCombo(combo), 1, 0.82, 0.2);
end
function Util.MinimapResetDefaults()
    local cfg = Settings(); cfg.Actions = { LeftButton = "Toggle edit mode", RightButton = "Open GUI" }; cfg.Show = true; cfg.DragCombo = "LeftButton"; Refresh(); Print("Minimap button actions reset to defaults.", 0.7, 1, 0.2);
end
function Util.MinimapGetDragCombo() return Settings().DragCombo or "LeftButton"; end
function Util.MinimapSetDragCombo(combo)
    if not combo or combo == "" then return; end
    Settings().DragCombo = combo; Refresh(); Print("Minimap drag combo set to "..PrettyCombo(combo)..".", 0.7, 1, 0.2);
end
function Util.MinimapCaptureCombo(button) local combo = ComboFor(button); Settings().LastCapturedCombo = combo; return combo; end
function Util.MinimapPrettyCombo(combo) return PrettyCombo(combo); end
function Util.MinimapGetAssignmentsText()
    local lines, assignments = {}, OrderedAssignments(); if #assignments == 0 then return "No assigned click actions."; end
    for i = 1, #assignments do local combo = assignments[i]; local action = Settings().Actions[combo]; table.insert(lines, PrettyCombo(combo)..": "..tostring(ACTION_LABELS[action] or action)); end
    return table.concat(lines, "\n");
end
function Util.MinimapIsEnabled() return Settings().Show and true or false; end
function Util.MinimapSetEnabled(v) Settings().Show = v and true or false; Refresh(); end
function Util.MinimapIsLocked() return Settings().Locked and true or false; end
function Util.MinimapSetLocked(v) Settings().Locked = v and true or false; Refresh(); end
function Util.MinimapResetPosition() local cfg = Settings(); cfg.Angle = DEFAULT_ANGLE; cfg.Radius = DEFAULT_RADIUS; Refresh(); Print("Minimap button position reset.", 0.7, 1, 0.2); end
function Util.MinimapRefresh() Refresh(); end

local f = CreateFrame("Frame"); f:RegisterEvent("PLAYER_LOGIN"); f:SetScript("OnEvent", function() Settings(); CreateButton(); end);
