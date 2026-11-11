--[[
    ButtonForge Titan Panel launcher for WotLK 3.3.5a
    v1.69.020

    Native Titan plugin registration is optional and best-effort.  If Titan is
    not installed, nothing happens.  If LibDataBroker exists, we also publish a
    small launcher object for Titan/LDB bridges and broker displays.
]]

local Util = BFUtil;
local TITAN_ID = "ButtonForge";
local ICON = "Interface\\Icons\\INV_Misc_EngGizmos_02";
local registered = false;
local attempts = 0;
local retryFrame = nil;

local function BF_TitanPrint(msg)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("ButtonForge: "..tostring(msg), 0.7, 1, 0.2); end
end

local function BF_TitanToggleEdit()
    if InCombatLockdown and InCombatLockdown() then BF_TitanPrint("Cannot toggle edit mode during combat."); return; end
    if BFConfigureLayer then if BFConfigureLayer:IsShown() then BFConfigureLayer:Hide(); else BFConfigureLayer:Show(); end end
end

local function BF_TitanOpenGUI(tab)
    if ButtonForge_GUI_Show then ButtonForge_GUI_Show(tab); end
end

local function BF_TitanToggleGUI()
    if ButtonForge_GUI_Toggle then ButtonForge_GUI_Toggle(); elseif ButtonForge_GUI_Show then ButtonForge_GUI_Show(); end
end

function TitanPanelButtonForgeButton_GetButtonText(id)
    return "ButtonForge", "";
end

function TitanPanelButtonForgeButton_GetTooltipText()
    return "Left-click: Toggle ButtonForge edit mode\nRight-click: Open ButtonForge GUI\nMiddle-click: Open Profiles tab\n\nThis is a launcher only; ButtonForge profiles and bars are still managed by ButtonForge.";
end

function TitanPanelButtonForgeButton_OnClick(self, button)
    if button == "LeftButton" then BF_TitanToggleEdit();
    elseif button == "MiddleButton" then BF_TitanOpenGUI("Profiles");
    else BF_TitanOpenGUI(); end
    if TitanPanelButton_OnClick then pcall(TitanPanelButton_OnClick, self, button); end
end

function TitanPanelRightClickMenu_PrepareButtonForgeMenu()
    if TitanPanelRightClickMenu_AddTitle then TitanPanelRightClickMenu_AddTitle("ButtonForge"); end
    if TitanPanelRightClickMenu_AddCommand then
        TitanPanelRightClickMenu_AddCommand("Open GUI", TITAN_ID, function() BF_TitanOpenGUI(); end);
        TitanPanelRightClickMenu_AddCommand("Open Profiles", TITAN_ID, function() BF_TitanOpenGUI("Profiles"); end);
        TitanPanelRightClickMenu_AddCommand("Toggle edit mode", TITAN_ID, BF_TitanToggleEdit);
        if TITAN_PANEL_MENU_FUNC_HIDE then TitanPanelRightClickMenu_AddCommand("Hide", TITAN_ID, TITAN_PANEL_MENU_FUNC_HIDE); end
    end
end

local function BF_TitanRegisterNative()
    if registered then return true; end
    if not TitanPanelButton_OnLoad and not TitanPanelButton_AddButton then return false; end
    local frame = _G.TitanPanelButtonForgeButton;
    if not frame then
        frame = CreateFrame("Button", "TitanPanelButtonForgeButton", UIParent, "TitanPanelButtonTemplate");
    end
    if not frame then return false; end
    frame.registry = {
        id = TITAN_ID,
        builtIn = nil,
        version = (GetAddOnMetadata and GetAddOnMetadata("ButtonForge", "Version")) or "1.69.020",
        menuText = "ButtonForge",
        category = "Interface",
        tooltipTitle = "ButtonForge",
        tooltipTextFunction = "TitanPanelButtonForgeButton_GetTooltipText",
        buttonTextFunction = "TitanPanelButtonForgeButton_GetButtonText",
        icon = ICON,
        iconWidth = 16,
        savedVariables = {
            ShowIcon = 1,
            ShowLabelText = 1,
            ShowRegularText = false,
            DisplayOnRightSide = false,
        },
        controlVariables = {
            ShowIcon = true,
            ShowLabelText = true,
            ShowRegularText = false,
            DisplayOnRightSide = true,
        },
    };
    frame:SetScript("OnClick", TitanPanelButtonForgeButton_OnClick);
    frame:SetScript("OnEnter", function(self)
        if TitanPanelButton_OnEnter then TitanPanelButton_OnEnter(self); end
    end);
    frame:SetScript("OnLeave", function(self)
        if TitanPanelButton_OnLeave then TitanPanelButton_OnLeave(self); elseif GameTooltip then GameTooltip:Hide(); end
    end);
    if TitanPanelButton_OnLoad then pcall(TitanPanelButton_OnLoad, frame); end
    if TitanPanelButton_AddButton then pcall(TitanPanelButton_AddButton, TITAN_ID); end
    if TitanPanel_InitPanelButtons then pcall(TitanPanel_InitPanelButtons); end
    registered = true;
    return true;
end

local function BF_TitanRegisterBroker()
    if not LibStub then return; end
    local ldb = LibStub("LibDataBroker-1.1", true) or LibStub("LibDataBroker-1.0", true);
    if not ldb or not ldb.NewDataObject or (ldb.GetDataObjectByName and ldb:GetDataObjectByName("ButtonForge")) then return; end
    local obj = ldb:NewDataObject("ButtonForge", {
        type = "launcher",
        label = "ButtonForge",
        text = "ButtonForge",
        icon = ICON,
        OnClick = function(self, button)
            if button == "LeftButton" then BF_TitanToggleEdit(); elseif button == "MiddleButton" then BF_TitanOpenGUI("Profiles"); else BF_TitanOpenGUI(); end
        end,
        OnTooltipShow = function(tt)
            if not tt then return; end
            tt:AddLine("ButtonForge");
            tt:AddLine("Left-click: Toggle edit mode", 1, 1, 1);
            tt:AddLine("Right-click: Open GUI", 1, 1, 1);
            tt:AddLine("Middle-click: Open Profiles", 1, 1, 1);
        end,
    });
end

local function BF_TitanTryRegister()
    BF_TitanRegisterBroker();
    if BF_TitanRegisterNative() then return true; end
    return false;
end

retryFrame = CreateFrame("Frame");
retryFrame:RegisterEvent("PLAYER_LOGIN");
retryFrame:RegisterEvent("ADDON_LOADED");
retryFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 ~= "Titan" and arg1 ~= "TitanPanel" and arg1 ~= "ButtonForge" then return; end
    if BF_TitanTryRegister() then self:SetScript("OnUpdate", nil); return; end
    attempts = 0;
    self:SetScript("OnUpdate", function(f, elapsed)
        f.elapsed = (f.elapsed or 0) + (elapsed or 0);
        if f.elapsed < 1 then return; end
        f.elapsed = 0; attempts = attempts + 1;
        if BF_TitanTryRegister() or attempts >= 10 then f:SetScript("OnUpdate", nil); end
    end);
end);
