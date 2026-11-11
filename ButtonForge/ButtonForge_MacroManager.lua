--[[
    ButtonForge Macro Manager for WotLK 3.3.5a
    v1.70.009: input combo dropdowns/current-label refresh,
    Macro Manager vertical layout expansion, and theme separator polish.

    This file is original ButtonForge-fork glue code. It does not reuse
    SuperDuperMacro or MacroBank addon code. Those addons are only supported
    through best-effort import from their loaded saved-variable tables.
]]

local Util = BFUtil;

local M = {
    folder = "All folders",
    search = "",
    selected = nil,
    icon = "Interface\\Icons\\INV_Misc_Note_06",
    status = "Ready.",
    editCounter = 0,
    folderOffset = 0,
    macroOffset = 0,
    folderRows = 10,
    macroRows = 12,
    collapsed = {},
    theme = nil,
    themed = {},
    iconPage = 1,
    iconSearch = "",
    iconCategory = "All",
    iconPool = nil,
    iconFiltered = nil,
};

local Themes = {
    {Name="Obsidian", bg={0.014,0.018,0.025,1}, panel={0.025,0.031,0.041,1}, row={0.045,0.050,0.060,1}, selected={0.18,0.15,0.04,1}, border={0.72,0.12,0.12,1}, button={0.07,0.09,0.12,1,0.22,0.34,0.52,1}},
    {Name="Void", bg={0.020,0.015,0.032,1}, panel={0.035,0.025,0.052,1}, row={0.055,0.042,0.075,1}, selected={0.20,0.12,0.28,1}, border={0.45,0.22,0.75,1}, button={0.09,0.06,0.13,1,0.36,0.22,0.60,1}},
    {Name="Fel", bg={0.010,0.024,0.014,1}, panel={0.020,0.042,0.025,1}, row={0.035,0.060,0.038,1}, selected={0.08,0.20,0.06,1}, border={0.20,0.75,0.25,1}, button={0.04,0.10,0.05,1,0.15,0.55,0.18,1}},
    {Name="Midnight", bg={0.010,0.018,0.035,1}, panel={0.018,0.030,0.055,1}, row={0.030,0.045,0.075,1}, selected={0.07,0.14,0.25,1}, border={0.18,0.40,0.90,1}, button={0.035,0.065,0.105,1,0.16,0.38,0.72,1}},
    {Name="Crimson", bg={0.030,0.010,0.010,1}, panel={0.055,0.020,0.020,1}, row={0.070,0.032,0.030,1}, selected={0.22,0.08,0.04,1}, border={0.85,0.16,0.10,1}, button={0.11,0.035,0.030,1,0.65,0.12,0.08,1}},
    {Name="Parchment", bg={0.18,0.14,0.08,1}, panel={0.24,0.19,0.11,1}, row={0.30,0.24,0.15,1}, selected={0.45,0.34,0.14,1}, border={0.78,0.58,0.22,1}, button={0.26,0.20,0.11,1,0.78,0.58,0.22,1}},
    {Name="Silver", bg={0.12,0.13,0.14,1}, panel={0.18,0.19,0.20,1}, row={0.23,0.24,0.25,1}, selected={0.36,0.36,0.30,1}, border={0.70,0.74,0.78,1}, button={0.18,0.20,0.22,1,0.56,0.62,0.68,1}},
    {Name="Ivory", bg={0.22,0.20,0.16,1}, panel={0.30,0.28,0.21,1}, row={0.36,0.33,0.24,1}, selected={0.53,0.45,0.22,1}, border={0.92,0.78,0.34,1}, button={0.30,0.26,0.18,1,0.80,0.64,0.28,1}},
    {Name="Azure", bg={0.08,0.13,0.17,1}, panel={0.11,0.18,0.23,1}, row={0.15,0.24,0.30,1}, selected={0.12,0.38,0.50,1}, border={0.25,0.80,1.00,1}, button={0.10,0.18,0.24,1,0.25,0.65,0.88,1}},
    {Name="Emerald Light", bg={0.10,0.16,0.11,1}, panel={0.15,0.23,0.16,1}, row={0.19,0.29,0.20,1}, selected={0.28,0.46,0.20,1}, border={0.50,0.95,0.46,1}, button={0.13,0.22,0.14,1,0.42,0.78,0.38,1}},
    {Name="Graphite", bg={0.025,0.027,0.030,1}, panel={0.050,0.052,0.058,1}, row={0.075,0.078,0.085,1}, selected={0.18,0.18,0.13,1}, border={0.56,0.56,0.58,1}, button={0.065,0.070,0.078,1,0.36,0.38,0.42,1}},
    {Name="Abyss", bg={0.006,0.010,0.018,1}, panel={0.012,0.020,0.034,1}, row={0.020,0.032,0.050,1}, selected={0.04,0.13,0.24,1}, border={0.08,0.54,0.95,1}, button={0.018,0.040,0.070,1,0.08,0.46,0.85,1}},
    {Name="Molten", bg={0.032,0.014,0.004,1}, panel={0.060,0.026,0.010,1}, row={0.080,0.036,0.014,1}, selected={0.28,0.12,0.02,1}, border={1.00,0.38,0.04,1}, button={0.10,0.035,0.012,1,0.88,0.28,0.04,1}},
    {Name="Necrotic", bg={0.015,0.023,0.018,1}, panel={0.030,0.045,0.034,1}, row={0.044,0.065,0.052,1}, selected={0.09,0.19,0.10,1}, border={0.38,0.85,0.42,1}, button={0.036,0.058,0.042,1,0.25,0.68,0.30,1}},
    {Name="Royal Night", bg={0.018,0.012,0.032,1}, panel={0.034,0.024,0.055,1}, row={0.050,0.036,0.075,1}, selected={0.16,0.10,0.30,1}, border={0.78,0.48,1.00,1}, button={0.052,0.036,0.085,1,0.58,0.36,0.90,1}},
    {Name="Sandstone", bg={0.20,0.16,0.10,1}, panel={0.29,0.23,0.14,1}, row={0.36,0.29,0.18,1}, selected={0.55,0.42,0.18,1}, border={0.95,0.72,0.26,1}, button={0.30,0.22,0.13,1,0.78,0.58,0.22,1}},
    {Name="Frosted", bg={0.13,0.17,0.19,1}, panel={0.18,0.24,0.27,1}, row={0.23,0.31,0.35,1}, selected={0.18,0.45,0.58,1}, border={0.58,0.86,1.00,1}, button={0.16,0.24,0.29,1,0.42,0.74,0.92,1}},
    {Name="Rose Quartz", bg={0.20,0.13,0.15,1}, panel={0.29,0.19,0.22,1}, row={0.36,0.24,0.27,1}, selected={0.55,0.30,0.38,1}, border={1.00,0.58,0.70,1}, button={0.28,0.18,0.22,1,0.82,0.38,0.52,1}},
    {Name="Sunrise", bg={0.22,0.17,0.10,1}, panel={0.32,0.25,0.14,1}, row={0.40,0.32,0.19,1}, selected={0.62,0.42,0.16,1}, border={1.00,0.72,0.24,1}, button={0.34,0.24,0.13,1,0.88,0.56,0.18,1}},
    {Name="Mint Paper", bg={0.13,0.19,0.15,1}, panel={0.20,0.28,0.22,1}, row={0.25,0.35,0.28,1}, selected={0.32,0.55,0.34,1}, border={0.64,1.00,0.70,1}, button={0.18,0.28,0.20,1,0.45,0.82,0.50,1}},
};

local function ThemeIndexByName(name)
    for i=1,#Themes do if Themes[i].Name == name then return i; end end
    return 1;
end

local function GetTheme()
    if type(ButtonForgeGlobalSettings) ~= "table" then ButtonForgeGlobalSettings = {}; end
    local idx = ThemeIndexByName(ButtonForgeGlobalSettings.BFMacroManagerTheme or M.theme or "Obsidian");
    return Themes[idx], idx;
end

local function RegisterThemed(frame, role)
    if not frame then return frame; end
    frame.BFMMThemeRole = role;
    M.themed[#M.themed+1] = frame;
    return frame;
end

local function ApplyThemeToFrame(frame, theme)
    if not frame or not frame.SetBackdropColor or not theme then return; end
    local role = frame.BFMMThemeRole;
    if role == "main" then frame:SetBackdropColor(unpack(theme.bg)); frame:SetBackdropBorderColor(unpack(theme.border));
    elseif role == "panel" then frame:SetBackdropColor(unpack(theme.panel)); frame:SetBackdropBorderColor(0.28,0.32,0.38,1);
    elseif role == "row" then frame:SetBackdropColor(unpack(theme.row)); frame:SetBackdropBorderColor(0.16,0.18,0.22,1);
    elseif role == "edit" then frame:SetBackdropColor(0,0,0,1); frame:SetBackdropBorderColor(0.38,0.42,0.48,1);
    elseif role == "button" then
        local b = theme.button; frame.NormalTone = b; frame:SetBackdropColor(b[1], b[2], b[3], b[4]); frame:SetBackdropBorderColor(b[5], b[6], b[7], b[8]);
    end
end

local function ApplyTheme()
    local theme = GetTheme();
    for i=1,#M.themed do ApplyThemeToFrame(M.themed[i], theme); end
    if M.themeButton and M.themeButton.Text then M.themeButton.Text:SetText("Theme: "..theme.Name); end
end

local function CycleTheme()
    local _, idx = GetTheme();
    idx = idx + 1; if idx > #Themes then idx = 1; end
    if type(ButtonForgeGlobalSettings) ~= "table" then ButtonForgeGlobalSettings = {}; end
    ButtonForgeGlobalSettings.BFMacroManagerTheme = Themes[idx].Name;
    ApplyTheme();
end

local BringDropDownsToFront;

local function ShowThemeMenu(anchor)
    if not anchor then return; end
    if not M.themeMenu then M.themeMenu = CreateFrame("Frame", "ButtonForgeMacroManagerThemeMenu", UIParent, "UIDropDownMenuTemplate"); end
    M.themeMenu:SetFrameStrata("TOOLTIP"); M.themeMenu:SetFrameLevel(9300);
    UIDropDownMenu_Initialize(M.themeMenu, function(self, level)
        local current = (ButtonForgeGlobalSettings and ButtonForgeGlobalSettings.BFMacroManagerTheme) or "Obsidian";
        local darkOrder = {1,2,3,4,5,11,12,13,14,15};
        local lightOrder = {6,7,8,9,10,16,17,18,19,20};
        local function addTheme(idx)
            local t = Themes[idx]; if not t then return; end
            local info = UIDropDownMenu_CreateInfo();
            info.text = t.Name;
            info.checked = (t.Name == current);
            info.func = function()
                if type(ButtonForgeGlobalSettings) ~= "table" then ButtonForgeGlobalSettings = {}; end
                ButtonForgeGlobalSettings.BFMacroManagerTheme = t.Name;
                ApplyTheme();
            end;
            UIDropDownMenu_AddButton(info, level);
        end
        local header = UIDropDownMenu_CreateInfo(); header.text = "Dark themes"; header.isTitle = true; header.notCheckable = true; UIDropDownMenu_AddButton(header, level);
        for i=1,#darkOrder do addTheme(darkOrder[i]); end
        local sep = UIDropDownMenu_CreateInfo(); sep.text = "Light themes"; sep.isTitle = true; sep.notCheckable = true; UIDropDownMenu_AddButton(sep, level);
        for i=1,#lightOrder do addTheme(lightOrder[i]); end
    end, "MENU");
    ToggleDropDownMenu(1, nil, M.themeMenu, anchor, 0, 0);
    BringDropDownsToFront(9300);
end

local function Print(msg, r, g, b)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("ButtonForge Macro Manager: "..tostring(msg), r or 0.7, g or 1, b or 0.2); end
end

local function Trim(s)
    s = tostring(s or "");
    s = string.gsub(s, "^%s+", "");
    s = string.gsub(s, "%s+$", "");
    return s;
end

local function InCombatBlocked()
    if InCombatLockdown and InCombatLockdown() then
        Print("Macro editing, assignment, and imports are blocked in combat.", 1, 0.2, 0.2);
        return true;
    end
    return false;
end

local function ComboFor(button)
    local combo = "";
    if IsControlKeyDown and IsControlKeyDown() then combo = combo.."CTRL-"; end
    if IsShiftKeyDown and IsShiftKeyDown() then combo = combo.."SHIFT-"; end
    if IsAltKeyDown and IsAltKeyDown() then combo = combo.."ALT-"; end
    return combo..tostring(button or "LeftButton");
end

local function ActionCombo(key, fallback)
    if Util and Util.BFMMGetActionCombo then return Util.BFMMGetActionCombo(key); end
    return fallback or "LeftButton";
end

local function EnsureSpecialFrame(name)
    if type(UISpecialFrames) ~= "table" or not name then return; end
    for i=#UISpecialFrames,1,-1 do if UISpecialFrames[i] == name then table.remove(UISpecialFrames, i); end end
    table.insert(UISpecialFrames, name);
end

local function BringToFront(frame, level)
    if not frame then return; end
    frame:SetFrameStrata("TOOLTIP");
    frame:SetFrameLevel(level or 2500);
    if frame.Raise then frame:Raise(); end
end

local function ShowTooltip(owner, title, body)
    if not owner then return; end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT");
    GameTooltip:ClearLines();
    if title and title ~= "" then GameTooltip:AddLine(title, 1, 0.82, 0); end
    if body and body ~= "" then GameTooltip:AddLine(body, 0.9, 0.9, 0.9, true); end
    GameTooltip:Show();
    if GameTooltip.SetFrameStrata then GameTooltip:SetFrameStrata("TOOLTIP"); end
    if GameTooltip.SetFrameLevel then GameTooltip:SetFrameLevel(9500); end
end

function BringDropDownsToFront(baseLevel)
    if ButtonForge_PolishDropDownLists then
        ButtonForge_PolishDropDownLists(baseLevel or 12000);
        return;
    end
    for i=1,8 do
        local dd = _G["DropDownList"..tostring(i)];
        if dd then
            dd:SetFrameStrata("TOOLTIP");
            dd:SetFrameLevel((baseLevel or 9300) + i);
            if dd.SetToplevel then dd:SetToplevel(true); end
            if dd.Raise then dd:Raise(); end
        end
    end
end

local function CreateLabel(parent, text, x, y, template, width, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall");
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0);
    if width then fs:SetWidth(width); fs:SetJustifyH(justify or "LEFT"); end
    fs:SetText(text or "");
    return fs;
end

local function CreatePanel(parent, title, x, y, w, h, bg)
    local f = RegisterThemed(CreateFrame("Frame", nil, parent), "panel");
    f:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0);
    f:SetWidth(w or 200); f:SetHeight(h or 100);
    f:SetFrameLevel((parent:GetFrameLevel() or 1) + 4);
    f:SetBackdrop({ bgFile="Interface\\ChatFrame\\ChatFrameBackground", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", tile=true, tileSize=16, edgeSize=12, insets={left=3,right=3,top=3,bottom=3} });
    local theme = GetTheme();
    local c = bg or theme.panel or {0.022, 0.027, 0.034, 1};
    f:SetBackdropColor(c[1], c[2], c[3], c[4] or 1);
    f:SetBackdropBorderColor(0.28, 0.32, 0.38, 1);
    if title and title ~= "" then
        local t = CreateLabel(f, title, 10, -8, "GameFontNormalSmall", w-20);
        t:SetTextColor(1, 0.82, 0);
        f.Title = t;
    end
    return f;
end

local function CustomButton(parent, text, w, h, x, y, fn, tone)
    local b = RegisterThemed(CreateFrame("Button", nil, parent), "button");
    b:SetWidth(w or 90); b:SetHeight(h or 22);
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0);
    b:SetFrameLevel((parent:GetFrameLevel() or 1) + 8);
    b:SetBackdrop({ bgFile="Interface\\ChatFrame\\ChatFrameBackground", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", tile=true, tileSize=8, edgeSize=8, insets={left=2,right=2,top=2,bottom=2} });
    local theme = GetTheme();
    local normal = tone or theme.button or {0.07, 0.09, 0.12, 1, 0.22, 0.34, 0.52, 1};
    b.NormalTone = normal;
    b:SetBackdropColor(normal[1], normal[2], normal[3], normal[4]);
    b:SetBackdropBorderColor(normal[5], normal[6], normal[7], normal[8]);
    b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall");
    b.Text:SetAllPoints(b); b.Text:SetJustifyH("CENTER"); b.Text:SetJustifyV("MIDDLE"); b.Text:SetText(text or "");
    b:SetScript("OnEnter", function(self)
        self:SetBackdropColor(0.12, 0.16, 0.22, 1);
        self:SetBackdropBorderColor(0.9, 0.7, 0.2, 1);
        if self.TooltipTitle or self.TooltipBody or self.TooltipBodyFunc then ShowTooltip(self, self.TooltipTitle, self.TooltipBodyFunc and self.TooltipBodyFunc() or self.TooltipBody); end
    end);
    b:SetScript("OnLeave", function(self)
        local n = self.NormalTone or normal;
        self:SetBackdropColor(n[1], n[2], n[3], n[4]);
        self:SetBackdropBorderColor(n[5], n[6], n[7], n[8]);
        GameTooltip:Hide();
    end);
    b:SetScript("OnMouseDown", function(self) self.Text:SetPoint("CENTER", 1, -1); end);
    b:SetScript("OnMouseUp", function(self) self.Text:SetPoint("CENTER", 0, 0); end);
    b:SetScript("OnClick", fn);
    return b;
end

local function ButtonTooltip(button, title, body)
    if not button then return; end
    button.TooltipTitle = title; button.TooltipBody = body;
end

local function CreateEdit(parent, w, h, x, y)
    M.editCounter = M.editCounter + 1;
    local e = RegisterThemed(CreateFrame("EditBox", "ButtonForgeMacroManagerEditBox"..tostring(M.editCounter), parent), "edit");
    e:SetWidth(w or 100); e:SetHeight(h or 22);
    e:SetPoint("TOPLEFT", parent, "TOPLEFT", x or 0, y or 0);
    e:SetFrameLevel((parent:GetFrameLevel() or 1) + 10);
    e:SetAutoFocus(false); e:SetMultiLine(false); e:SetFontObject(GameFontHighlightSmall);
    e:SetTextColor(1,1,1); e:SetTextInsets(7,7,2,0);
    e:SetBackdrop({ bgFile="Interface\\ChatFrame\\ChatFrameBackground", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", tile=true, tileSize=8, edgeSize=8, insets={left=2,right=2,top=2,bottom=2} });
    e:SetBackdropColor(0,0,0,1); e:SetBackdropBorderColor(0.38,0.42,0.48,1);
    e:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(1,0.82,0,1); self:HighlightText(); end);
    e:SetScript("OnEditFocusLost", function(self) self:SetBackdropBorderColor(0.38,0.42,0.48,1); self:HighlightText(0,0); end);
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus(); end);
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus(); end);
    return e;
end

local function CreateLargeEdit(parent, name, w, h, x, y)
    local frame = CreatePanel(parent, nil, x or 0, y or 0, w or 300, h or 120, {0,0,0,1});
    frame:SetBackdropBorderColor(0.35,0.38,0.44,1);
    local scroll = CreateFrame("ScrollFrame", name.."ScrollFrame", frame);
    scroll:EnableMouse(true);
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 6, -6);
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -6, 6);
    scroll:SetFrameLevel(frame:GetFrameLevel()+2);
    scroll:EnableMouseWheel(true);
    local e = CreateFrame("EditBox", name, scroll);
    e:EnableMouse(true); if e.EnableKeyboard then e:EnableKeyboard(true); end
    e:SetFrameLevel(scroll:GetFrameLevel()+2);
    e:SetMultiLine(true); e:SetAutoFocus(false); e:SetMaxLetters(0); e:SetFontObject(ChatFontNormal); e:SetTextColor(1,1,1);
    e:SetTextInsets(3,3,3,3); e:SetWidth((w or 300)-20); e:SetHeight(math.max((h or 120)-12, 120));
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus(); end);
    e:SetScript("OnEditFocusGained", function() frame:SetBackdropBorderColor(1,0.82,0,1); end);
    e:SetScript("OnEditFocusLost", function() frame:SetBackdropBorderColor(0.35,0.38,0.44,1); end);
    scroll:SetScrollChild(e);
    local function FocusLargeEdit() if e and e.SetFocus then e:SetFocus(); end end
    frame:SetScript("OnMouseDown", FocusLargeEdit); frame:SetScript("OnMouseUp", FocusLargeEdit);
    scroll:SetScript("OnMouseDown", FocusLargeEdit); scroll:SetScript("OnMouseUp", FocusLargeEdit);
    e:SetScript("OnMouseDown", FocusLargeEdit); e:SetScript("OnMouseUp", FocusLargeEdit);
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll() or 0;
        local maxScroll = self:GetVerticalScrollRange() or 0;
        local step = 48;
        if delta and delta < 0 then self:SetVerticalScroll(math.min(maxScroll, current + step)); else self:SetVerticalScroll(math.max(0, current - step)); end
    end);
    e.Container = frame;
    return e;
end

local function SetEditText(e, text)
    if not e then return; end
    if e.HasFocus and e:HasFocus() then return; end
    e:SetText(tostring(text or ""));
end

local function SetStatus(text, r, g, b)
    M.status = tostring(text or "");
    if M.statusText then M.statusText:SetText(M.status); if r then M.statusText:SetTextColor(r,g,b); else M.statusText:SetTextColor(0.86,0.88,0.9); end end
end

local function MacroCount()
    local names = (Util and Util.GetBFMacroNames and Util.GetBFMacroNames()) or {};
    return #names;
end

local function HideModalConfirm()
    if M.confirmFrame then M.confirmFrame:Hide(); end
end

local function EnsureModalConfirm()
    if M.confirmFrame then return M.confirmFrame; end
    local f = RegisterThemed(CreateFrame("Frame", "ButtonForgeMacroManagerConfirm", UIParent), "main");
    f:SetWidth(520); f:SetHeight(210); f:SetPoint("CENTER"); f:SetFrameStrata("TOOLTIP"); f:SetFrameLevel(9200); f:SetToplevel(true); f:EnableMouse(true); if f.SetClampedToScreen then f:SetClampedToScreen(true); end
    f:SetBackdrop({ bgFile="Interface\\ChatFrame\\ChatFrameBackground", edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border", tile=true, tileSize=32, edgeSize=24, insets={left=8,right=8,top=8,bottom=8} });
    f:SetBackdropColor(0.014,0.018,0.025,1); f:SetBackdropBorderColor(0.90,0.15,0.15,1);
    f.Title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.Title:SetPoint("TOP", f, "TOP", 0, -18); f.Title:SetText("Confirm Macro Manager Action");
    f.Body = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.Body:SetPoint("TOPLEFT", f, "TOPLEFT", 28, -52); f.Body:SetWidth(464); f.Body:SetJustifyH("LEFT"); f.Body:SetTextColor(1,1,1);
    f.Edit = CreateEdit(f, 300, 24, 110, -112); f.Edit:Hide();
    f.Ok = CustomButton(f, "Confirm", 96, 24, 152, -160, function()
        local cb = f.Callback;
        if f.RequiredText then
            local typed = f.Edit and f.Edit:GetText() or "";
            if typed ~= f.RequiredText then Print("Confirmation text did not match: "..tostring(f.RequiredText), 1,0.25,0.25); return; end
        end
        HideModalConfirm();
        if cb then cb(); end
    end, {0.10,0.06,0.03,1,0.95,0.42,0.10,1});
    f.Cancel = CustomButton(f, "Cancel", 96, 24, 272, -160, function() HideModalConfirm(); end);
    M.confirmFrame = f;
    return f;
end

local function ConfirmAction(text, callback, requiredText)
    if type(callback) ~= "function" then return; end
    local f = EnsureModalConfirm();
    f.Callback = callback;
    f.RequiredText = requiredText;
    f.Body:SetText(tostring(text or "Confirm this macro-library action?"));
    if requiredText then
        f:SetHeight(230);
        f.Edit:Show(); f.Edit:SetText("");
        f.Body:SetText(tostring(text or "Confirm this macro-library action?").."\n\nType "..requiredText.." to continue.");
        f.Ok:SetPoint("TOPLEFT", f, "TOPLEFT", 152, -180);
        f.Cancel:SetPoint("TOPLEFT", f, "TOPLEFT", 272, -180);
    else
        f:SetHeight(210);
        f.Edit:Hide();
        f.Ok:SetPoint("TOPLEFT", f, "TOPLEFT", 152, -160);
        f.Cancel:SetPoint("TOPLEFT", f, "TOPLEFT", 272, -160);
    end
    BringToFront(f, 9200); f:Show(); if f.Raise then f:Raise(); end
    if requiredText and f.Edit then f.Edit:SetFocus(); end
end

function ButtonForge_BFMacroConfirmAction(text, callback)
    ConfirmAction(text, callback);
end

local function SetupDeleteAllDialogs()
    -- Kept as a compatibility no-op. v1.70.005 uses the custom high-layer confirm frame.
end

local function GetFoldersFlat()
    local raw = (Util and Util.GetBFMacroFolderNames and Util.GetBFMacroFolderNames()) or { "All folders", "Unfiled" };
    local seen = { ["All folders"] = true, ["Unfiled"] = true };
    local out = { "All folders", "Unfiled" };
    local function add(name)
        name = Trim(name or "");
        if name ~= "" and not seen[name] then seen[name] = true; table.insert(out, name); end
    end
    for i=1,#raw do
        local f = raw[i];
        if f ~= "All folders" and f ~= "Unfiled" then
            local path = "";
            for part in string.gmatch(tostring(f), "[^/]+") do
                part = Trim(part);
                if part ~= "" then path = (path == "" and part or (path .. " / " .. part)); add(path); end
            end
        end
    end
    table.sort(out, function(a,b)
        if a == "All folders" then return true; end
        if b == "All folders" then return false; end
        if a == "Unfiled" then return true; end
        if b == "Unfiled" then return false; end
        return string.lower(tostring(a)) < string.lower(tostring(b));
    end);
    return out;
end

local function FolderDepth(name)
    name = tostring(name or "");
    if name == "All folders" or name == "Unfiled" then return 0; end
    local n = 0;
    for _ in string.gmatch(name, "%s*/%s*") do n = n + 1; end
    return n;
end

local function FolderShortName(name)
    name = tostring(name or "");
    local last = name;
    for part in string.gmatch(name, "[^/]+") do last = Trim(part); end
    return last;
end

local function IsFolderDescendant(child, parent)
    child = tostring(child or ""); parent = tostring(parent or "");
    if child == parent then return true; end
    local prefix = parent .. " / ";
    return string.upper(string.sub(child, 1, string.len(prefix))) == string.upper(prefix);
end


local function FolderParent(name)
    name = tostring(name or "");
    local parent = string.match(name, "^(.*)%s/%s[^/]+$");
    return parent and Trim(parent) or nil;
end

local function FolderHasChildren(name, folders)
    if name == "All folders" or name == "Unfiled" then return false; end
    local prefix = tostring(name or "") .. " / ";
    local up = string.upper(prefix);
    folders = folders or GetFoldersFlat();
    for i=1,#folders do
        local f = tostring(folders[i] or "");
        if f ~= name and string.upper(string.sub(f, 1, string.len(prefix))) == up then return true; end
    end
    return false;
end

local function BuildVisibleFolders()
    local folders = GetFoldersFlat();
    local out = { "All folders", "Unfiled" };
    local map = {};
    for i=1,#folders do map[folders[i]] = true; end
    local function addChildren(parent)
        local children = {};
        for i=1,#folders do
            local f = folders[i];
            if f ~= "All folders" and f ~= "Unfiled" and FolderParent(f) == parent then table.insert(children, f); end
        end
        table.sort(children, function(a,b) return string.lower(tostring(a)) < string.lower(tostring(b)); end);
        for i=1,#children do
            local child = children[i];
            table.insert(out, child);
            if not M.collapsed[string.upper(child)] then addChildren(child); end
        end
    end
    addChildren(nil);
    return out;
end

local function GetFolderCounts()
    local base = (Util and Util.GetBFMacroFolderCounts and Util.GetBFMacroFolderCounts()) or {};
    local folders = GetFoldersFlat();
    local counts = {};
    for i=1,#folders do counts[folders[i]] = base[folders[i]] or 0; end
    for i=1,#folders do
        local f = folders[i];
        if f ~= "All folders" and f ~= "Unfiled" then
            local total = base[f] or 0;
            for j=1,#folders do
                local other = folders[j];
                if other ~= f and IsFolderDescendant(other, f) then total = total + (base[other] or 0); end
            end
            counts[f] = total;
        end
    end
    counts["All folders"] = base["All folders"] or 0;
    counts["Unfiled"] = base["Unfiled"] or 0;
    return counts;
end

local function GetMacros()
    if Util and Util.GetBFMacroNames then return Util.GetBFMacroNames(M.search or "", M.folder or "All folders"); end
    return {};
end

local Refresh;
local function SelectMacro(name, force)
    M.selected = name;
    local entry = (Util and Util.GetBFMacro and name) and Util.GetBFMacro(name) or nil;
    if entry then
        SetEditText(M.nameBox, entry.Name or name);
        SetEditText(M.iconPathBox, entry.Icon or "Interface\\Icons\\INV_Misc_Note_06");
        SetEditText(M.bodyBox, entry.Body or "");
        M.icon = entry.Icon or "Interface\\Icons\\INV_Misc_Note_06";
    elseif force then
        SetEditText(M.nameBox, "");
        SetEditText(M.iconPathBox, "Interface\\Icons\\INV_Misc_Note_06");
        SetEditText(M.bodyBox, "");
        M.icon = "Interface\\Icons\\INV_Misc_Note_06";
    end
    if M.iconButton and M.iconButton.Icon then M.iconButton.Icon:SetTexture(M.icon or "Interface\\Icons\\INV_Misc_Note_06"); end
end

local function SaveCurrentMacro()
    if InCombatBlocked() then return; end
    if not Util or not Util.SaveBFMacro then return; end
    local old = M.selected;
    local name = Trim(M.nameBox and M.nameBox:GetText() or "");
    local body = M.bodyBox and M.bodyBox:GetText() or "";
    local icon = M.iconPathBox and M.iconPathBox:GetText() or M.icon or "Interface\\Icons\\INV_Misc_Note_06";
    if name == "" then SetStatus("Macro name is empty.", 1, 0.25, 0.25); return; end
    if old and string.upper(old) ~= string.upper(name) and Util.RenameBFMacro then
        if Util.GetBFMacro and Util.GetBFMacro(name) then SetStatus("Another BF macro already has that name.", 1, 0.25, 0.25); return; end
        Util.RenameBFMacro(old, name); old = name; M.selected = name;
    end
    if Util.SaveBFMacro(name, body, icon, M.folder ~= "All folders" and M.folder ~= "Unfiled" and M.folder or nil) then
        M.selected = name;
        SetStatus("Saved BF macro '"..name.."'.", 0.65, 1, 0.35);
        Refresh();
    end
end

local function NewMacro()
    if InCombatBlocked() then return; end
    if Util and Util.CreateBFMacro then
        local ok, name = Util.CreateBFMacro("New BF Macro", "", M.icon or "Interface\\Icons\\INV_Misc_Note_06", M.folder ~= "All folders" and M.folder ~= "Unfiled" and M.folder or nil);
        if ok then M.selected = name; SelectMacro(name, true); SetStatus("Created new BF macro.", 0.65,1,0.35); Refresh(); end
    end
end

local function DuplicateMacro()
    if InCombatBlocked() then return; end
    if not M.selected then SetStatus("Select a macro first.", 1,0.25,0.25); return; end
    if Util and Util.DuplicateBFMacro then local ok, name = Util.DuplicateBFMacro(M.selected); if ok then M.selected = name; SelectMacro(name,true); SetStatus("Duplicated macro.",0.65,1,0.35); Refresh(); end end
end

local function DeleteMacro()
    if InCombatBlocked() then return; end
    if not M.selected then SetStatus("Select a macro first.", 1,0.25,0.25); return; end
    local name = M.selected;
    local function runDelete()
        if Util and Util.DeleteBFMacro then Util.DeleteBFMacro(name); M.selected = nil; Refresh(); end
    end
    local needConfirm = true;
    if Util and Util.BFMMGetConfirmDeleteMacro then needConfirm = Util.BFMMGetConfirmDeleteMacro(); end
    if needConfirm then
        ConfirmAction("Delete ButtonForge macro '"..tostring(name).."'?\n\nAssigned buttons keep their last saved macro text fallback until changed.", runDelete);
    else
        runDelete();
    end
end

local function DeleteAllMacros()
    if InCombatBlocked() then return; end
    ConfirmAction("Delete ALL ButtonForge macros and folders?\n\nThis affects the global ButtonForge macro library.", function()
        ConfirmAction("Final confirmation. This removes every ButtonForge macro and folder. This cannot be undone unless the undo history is still available.", function()
            if Util and Util.DeleteAllBFMacros then Util.DeleteAllBFMacros(); end
            SetStatus("Deleted all ButtonForge macros.", 1, 0.25, 0.25);
            if ButtonForge_RefreshBFMacroManager then ButtonForge_RefreshBFMacroManager(); end
        end, "DELETE ALL");
    end);
end

local function CreateOrRenameFolder(mode)
    if InCombatBlocked() then return; end
    local typed = Trim(M.folderNameBox and M.folderNameBox:GetText() or "");
    if typed == "" then SetStatus("Type a folder name first.", 1,0.25,0.25); return; end
    if mode == "child" then
        local parent = (M.folder ~= "All folders" and M.folder ~= "Unfiled") and M.folder or nil;
        local path = parent and (parent .. " / " .. typed) or typed;
        if Util and Util.CreateBFMacroFolder then local ok, folder = Util.CreateBFMacroFolder(path); if ok then M.folder = folder; SetStatus("Created folder: "..folder,0.65,1,0.35); Refresh(); end end
    elseif mode == "rename" then
        if M.folder == "All folders" or M.folder == "Unfiled" then SetStatus("Select a real folder to rename.", 1,0.25,0.25); return; end
        local parent = string.match(M.folder, "^(.*)%s/%s[^/]+$");
        local newName = parent and (Trim(parent) .. " / " .. typed) or typed;
        if Util and (Util.RenameBFMacroFolderRecursive or Util.RenameBFMacroFolder) then
            local fn = Util.RenameBFMacroFolderRecursive or Util.RenameBFMacroFolder;
            local ok, folder = fn(M.folder, newName); if ok then M.folder = folder; SetStatus("Renamed folder.",0.65,1,0.35); Refresh(); end
        end
    else
        if Util and Util.CreateBFMacroFolder then local ok, folder = Util.CreateBFMacroFolder(typed); if ok then M.folder = folder; SetStatus("Created folder: "..folder,0.65,1,0.35); Refresh(); end end
    end
end

local function DeleteFolder()
    if InCombatBlocked() then return; end
    if M.folder == "All folders" or M.folder == "Unfiled" then SetStatus("Built-in folder filters cannot be deleted.", 1,0.25,0.25); return; end
    local target = M.folder;
    local function runDelete()
        if Util and (Util.DeleteBFMacroFolderRecursive or Util.DeleteBFMacroFolder) then
            local fn = Util.DeleteBFMacroFolderRecursive or Util.DeleteBFMacroFolder;
            if fn(target) then M.folder = "All folders"; M.folderOffset = 0; M.macroOffset = 0; SetStatus("Folder deleted; macros moved to Unfiled.", 1,0.82,0); Refresh(); end
        end
    end
    local needConfirm = true;
    if Util and Util.BFMMGetConfirmDeleteFolder then needConfirm = Util.BFMMGetConfirmDeleteFolder(); end
    if needConfirm then
        ConfirmAction("Delete folder tree '"..target.."'?\n\nMacros in this folder and its subfolders will move to Unfiled.", runDelete);
    else
        runDelete();
    end
end

local function MoveSelectedToFolder(folder)
    if InCombatBlocked() then return; end
    if not M.selected then SetStatus("Select a macro first.", 1,0.25,0.25); return; end
    if folder == "All folders" then SetStatus("Choose a real folder or Unfiled.", 1,0.82,0); return; end
    if Util and Util.MoveBFMacroToFolder then Util.MoveBFMacroToFolder(M.selected, folder ~= "Unfiled" and folder or nil); Refresh(); end
end

local function DragMacro()
    if not M.selected then SetStatus("Select a macro first.", 1,0.25,0.25); return; end
    if Util and Util.PickupBFMacro then
        GameTooltip:Hide();
        Util.PickupBFMacro(M.selected);
        SetStatus("Drag the macro icon onto a ButtonForge button. Click the world/background or press ESC to cancel.", 0.65, 1, 0.35);
    end
end

local function ExportSelected()
    if not M.selected then SetStatus("Select a macro first.", 1,0.25,0.25); return; end
    if Util and Util.ExportBFMacro then local text, summary = Util.ExportBFMacro(M.selected); if text and M.exportBox then M.exportBox:SetText(text); SetStatus(summary or "Exported selected BF macro.",0.65,1,0.35); end end
end
local function ExportAll()
    if Util and Util.ExportAllBFMacros then local text, summary = Util.ExportAllBFMacros(); if text and M.exportBox then M.exportBox:SetText(text); SetStatus(summary or "Exported all BF macros.",0.65,1,0.35); end end
end

local function ImportAllBlizzard()
    if InCombatBlocked() then return; end
    ConfirmAction("Import all Blizzard /macro entries into the global ButtonForge macro library?", function()
        if Util and Util.ImportAllBlizzardMacrosToBFMacros then Util.ImportAllBlizzardMacrosToBFMacros(); Refresh(); end
    end);
end
local function ImportSDM()
    if InCombatBlocked() then return; end
    ConfirmAction("Import loaded SuperDuperMacro saved data into the global ButtonForge macro library?", function()
        if Util and Util.ImportSuperDuperMacroToBFMacros then Util.ImportSuperDuperMacroToBFMacros(); Refresh(); end
    end);
end
local function ImportMacroBank()
    if InCombatBlocked() then return; end
    ConfirmAction("Import loaded MacroBank saved data into the global ButtonForge macro library?", function()
        if Util and Util.ImportMacroBankToBFMacros then Util.ImportMacroBankToBFMacros(); Refresh(); end
    end);
end
local function PreviewCache()
    if Util and Util.PreviewMacrosCacheText and M.cacheBox then local summary = Util.PreviewMacrosCacheText(M.cacheBox:GetText() or ""); SetStatus(summary or "Preview done.",0.86,0.88,0.9); end
end
local function ImportCache()
    if InCombatBlocked() then return; end
    ConfirmAction("Import pasted macros-cache.txt MACRO ... END blocks into ButtonForge?", function()
        if Util and Util.ImportMacrosCacheTextToBFMacros and M.cacheBox then Util.ImportMacrosCacheTextToBFMacros(M.cacheBox:GetText() or "", M.cacheFolderBox and M.cacheFolderBox:GetText() or nil); Refresh(); end
    end);
end
local function PreviewBFString()
    if Util and Util.PreviewBFMacroString and M.exportBox then local summary, err = Util.PreviewBFMacroString(M.exportBox:GetText() or ""); SetStatus(summary or ("Preview failed: "..tostring(err)), summary and 0.86 or 1, summary and 0.88 or 0.25, summary and 0.9 or 0.25); end
end
local function ImportBFString()
    if InCombatBlocked() then return; end
    ConfirmAction("Import the pasted ButtonForge macro export string?\n\nIf this is macros-cache.txt text, it will be routed to the cache parser.", function()
        if Util and Util.ImportBFMacroString and M.exportBox then Util.ImportBFMacroString(M.exportBox:GetText() or ""); Refresh(); end
    end);
end
local function UndoImport()
    if Util and Util.UndoBFMacroLibraryImport then
        Util.UndoBFMacroLibraryImport();
        Refresh();
    else
        SetStatus("Undo helper is not loaded.", 1, 0.25, 0.25);
    end
end
local function RedoImport()
    if Util and Util.RedoBFMacroLibraryImport then
        Util.RedoBFMacroLibraryImport();
        Refresh();
    else
        SetStatus("Redo helper is not loaded.", 1, 0.25, 0.25);
    end
end

local function ShowContextMenu(anchor)
    if not M.selected then return; end
    if not M.contextMenu then M.contextMenu = CreateFrame("Frame", "ButtonForgeMacroManagerContextMenu", UIParent, "UIDropDownMenuTemplate"); end
    M.contextMenu:SetFrameStrata("TOOLTIP"); M.contextMenu:SetFrameLevel(9300);
    UIDropDownMenu_Initialize(M.contextMenu, function(self, level)
        local info = UIDropDownMenu_CreateInfo();
        info.text = "Pick up for ButtonForge button"; info.func = DragMacro; UIDropDownMenu_AddButton(info, level);
        info = UIDropDownMenu_CreateInfo(); info.text = "Duplicate"; info.func = DuplicateMacro; UIDropDownMenu_AddButton(info, level);
        info = UIDropDownMenu_CreateInfo(); info.text = "Move to selected folder"; info.func = function() MoveSelectedToFolder(M.folder); end; UIDropDownMenu_AddButton(info, level);
        info = UIDropDownMenu_CreateInfo(); info.text = "Export selected"; info.func = ExportSelected; UIDropDownMenu_AddButton(info, level);
        info = UIDropDownMenu_CreateInfo(); info.text = "Delete"; info.func = DeleteMacro; UIDropDownMenu_AddButton(info, level);
    end, "MENU");
    ToggleDropDownMenu(1, nil, M.contextMenu, "cursor", 0, 0);
    BringDropDownsToFront(9300)
end

local function SetIcon(icon)
    icon = icon or "Interface\\Icons\\INV_Misc_Note_06";
    M.icon = icon;
    if M.iconButton and M.iconButton.Icon then M.iconButton.Icon:SetTexture(icon); end
    if M.iconPathBox then M.iconPathBox:SetText(icon); end
end

local IconCategories = {
    {"All", nil}, {"Mage", {"spell_fire", "spell_frost", "spell_arcane", "ability_mage"}},
    {"Druid", {"ability_druid", "spell_nature", "inv_misc_monsterclaw"}}, {"Warrior", {"ability_warrior", "ability_racial_bloodrage", "inv_sword", "ability_parry"}},
    {"Rogue", {"ability_rogue", "ability_stealth", "ability_backstab", "inv_throwingknife"}}, {"Priest", {"spell_holy", "spell_shadow", "spell_priest"}},
    {"Paladin", {"spell_holy", "ability_paladin", "spell_holy_seal"}}, {"Hunter", {"ability_hunter", "inv_weapon_bow", "ability_tracking", "inv_misc_monster"}},
    {"Shaman", {"spell_shaman", "spell_nature", "spell_fire", "spell_frost"}}, {"Warlock", {"ability_warlock", "spell_shadow", "spell_fire", "spell_fel"}},
    {"Death Knight", {"spell_deathknight", "ability_deathknight"}}, {"Items", {"inv_", "ability_mount", "trade_"}},
    {"Professions", {"trade_", "inv_misc_gear", "inv_ingot", "inv_fabric", "inv_potion"}}, {"Movement / Mounts", {"ability_mount", "inv_misc_foot", "ability_rogue_sprint", "spell_nature_swiftness"}},
    {"Misc", {"inv_misc", "spell_charge", "achievement_"}},
};

local function GetIconCategoryPatterns(name) for i=1,#IconCategories do if IconCategories[i][1] == name then return IconCategories[i][2]; end end return nil; end
local function IconMatchesCategory(path, category)
    if category == "All" then return true; end
    local patterns = GetIconCategoryPatterns(category); if not patterns then return true; end
    local p = string.lower(tostring(path or ""));
    for i=1,#patterns do if string.find(p, patterns[i], 1, true) then return true; end end
    return false;
end
local function BuildIconPool()
    local total = (GetNumMacroIcons and GetNumMacroIcons()) or 0; M.iconPool = {};
    for i=1,total do local tex = GetMacroIconInfo and GetMacroIconInfo(i) or nil; if tex then table.insert(M.iconPool, {Index=i, Texture=tex, Lower=string.lower(tostring(tex))}); end end
end
local function FilterIcons()
    if not M.iconPool then BuildIconPool(); end
    local q = string.lower(Trim(M.iconSearch or "")); local out = {};
    for i=1,#(M.iconPool or {}) do local it = M.iconPool[i]; if IconMatchesCategory(it.Texture, M.iconCategory or "All") and (q == "" or string.find(it.Lower, q, 1, true)) then table.insert(out, it); end end
    M.iconFiltered = out; return out;
end

local function UpdateIconPicker()
    if not M.iconPicker or not M.iconPicker.buttons then return; end
    local icons = FilterIcons(); local per = #M.iconPicker.buttons; local maxPage = math.max(1, math.ceil(#icons / per));
    M.iconPage = math.max(1, math.min(M.iconPage or 1, maxPage)); local start = (M.iconPage - 1) * per + 1;
    for i=1,per do local b = M.iconPicker.buttons[i]; local item = icons[start + i - 1]; if item then b.IconPath = item.Texture; b.Icon:SetTexture(item.Texture); b:Show(); else b.IconPath = nil; b:Hide(); end end
    for i=1,#(M.iconPicker.catRows or {}) do local row = M.iconPicker.catRows[i]; local cat = IconCategories[i] and IconCategories[i][1]; if cat then row.Category = cat; row.Text:SetText(((cat == M.iconCategory) and "|cffffff00> |r" or "  ")..cat); row:Show(); else row:Hide(); end end
    if M.iconPicker.pageText then M.iconPicker.pageText:SetText("Page "..tostring(M.iconPage).." / "..tostring(maxPage).."   "..tostring(#icons).." icon(s)"); end
end

local function OpenIconPicker(resetPosition)
    if not M.iconPicker then
        local f = CreateFrame("Frame", "ButtonForgeMacroManagerIconPicker", UIParent);
        f:SetWidth(840); f:SetHeight(600); f:SetPoint("CENTER"); BringToFront(f, 2850); f:SetToplevel(true); f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton"); f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing);
        if f.SetClampedToScreen then f:SetClampedToScreen(true); end
        f:SetBackdrop({ bgFile="Interface\\ChatFrame\\ChatFrameBackground", edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border", tile=true, tileSize=32, edgeSize=24, insets={left=8,right=8,top=8,bottom=8} });
        f:SetBackdropColor(0.015,0.018,0.024,1); f:SetBackdropBorderColor(0.65,0.15,0.15,1);
        local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); title:SetPoint("TOP", f, "TOP", 0, -18); title:SetText("ButtonForge Icon Library");
        local close = CustomButton(f, "Close", 66, 22, 754, -16, function() f:Hide(); end, {0.14,0.04,0.04,1,0.75,0.12,0.12,1}); ButtonTooltip(close, "Close", "Closes the icon picker. ESC also closes it.");
        CreateLabel(f, "Search", 22, -54, "GameFontNormalSmall"); f.searchBox = CreateEdit(f, 690, 22, 86, -50); f.searchBox:SetScript("OnTextChanged", function(self) M.iconSearch = self:GetText() or ""; M.iconPage = 1; UpdateIconPicker(); end);
        CreateLabel(f, "Categories", 24, -90, "GameFontNormalSmall"); f.catRows = {};
        for i=1,15 do local b = CreateFrame("Button", nil, f); b:SetWidth(180); b:SetHeight(24); b:SetPoint("TOPLEFT", f, "TOPLEFT", 22, -114 - (i-1)*26); b:SetFrameLevel(f:GetFrameLevel()+8); b:SetBackdrop({ bgFile="Interface\\ChatFrame\\ChatFrameBackground", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", tile=true, tileSize=8, edgeSize=6, insets={left=1,right=1,top=1,bottom=1} }); b:SetBackdropColor(0.04,0.045,0.055,1); b:SetBackdropBorderColor(0.16,0.18,0.22,1); b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.Text:SetAllPoints(b); b.Text:SetJustifyH("LEFT"); b:SetScript("OnClick", function(self) M.iconCategory = self.Category or "All"; M.iconPage = 1; UpdateIconPicker(); end); b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(0.8,0.65,0.2,1); end); b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(0.16,0.18,0.22,1); end); f.catRows[i] = b; end
        f.buttons = {}; local x0, y0, size, gap = 230, -98, 44, 10;
        for row=1,8 do for col=1,10 do local b = CreateFrame("Button", nil, f); b:SetWidth(size); b:SetHeight(size); b:SetPoint("TOPLEFT", f, "TOPLEFT", x0+(col-1)*(size+gap), y0-(row-1)*(size+gap)); b:SetFrameLevel(f:GetFrameLevel()+8); b.Icon = b:CreateTexture(nil, "ARTWORK"); b.Icon:SetAllPoints(b); b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square"); b:SetScript("OnClick", function(self) if self.IconPath then SetIcon(self.IconPath); end; f:Hide(); end); b:SetScript("OnEnter", function(self) if self.IconPath then ShowTooltip(self, self.IconPath, "Click to use this icon."); end end); b:SetScript("OnLeave", function() GameTooltip:Hide(); end); table.insert(f.buttons, b); end end
        CustomButton(f, "Prev", 80, 24, 270, -548, function() M.iconPage = (M.iconPage or 1) - 1; UpdateIconPicker(); end);
        CustomButton(f, "Next", 80, 24, 708, -548, function() M.iconPage = (M.iconPage or 1) + 1; UpdateIconPicker(); end);
        f.pageText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.pageText:SetPoint("TOP", f, "TOP", 248, -552); f.pageText:SetWidth(460); f.pageText:SetJustifyH("CENTER");
        EnsureSpecialFrame("ButtonForgeMacroManagerIconPicker"); M.iconPicker = f;
    end
    if resetPosition then M.iconPicker:ClearAllPoints(); M.iconPicker:SetPoint("CENTER"); end
    M.iconPicker:Show(); BringToFront(M.iconPicker, 2850); M.iconPage = M.iconPage or 1; UpdateIconPicker();
end

local function Build()
    local sw = (GetScreenWidth and GetScreenWidth()) or 1280; local sh = (GetScreenHeight and GetScreenHeight()) or 768;
    local w = math.min(1160, math.max(1040, sw - 86)); local h = math.min(760, math.max(720, sh - 20));
    local f = RegisterThemed(CreateFrame("Frame", "ButtonForgeBFMacroManager", UIParent), "main"); M.frame = f; f:SetWidth(w); f:SetHeight(h); f:SetPoint("CENTER"); BringToFront(f, 2500); f:SetToplevel(true); f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton"); f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing); f:SetScript("OnMouseDown", function(self, button) if button == "RightButton" and BFUILib and BFUILib.GetDragInfo then local cmd = BFUILib.GetDragInfo(); if cmd == "bfmacro" and BFUILib.StopDraggingIcon then BFUILib.StopDraggingIcon(); SetStatus("Macro drag cancelled.", 1,0.82,0); end end end); if f.SetClampedToScreen then f:SetClampedToScreen(true); end
    f:SetBackdrop({ bgFile="Interface\\ChatFrame\\ChatFrameBackground", edgeFile="Interface\\DialogFrame\\UI-DialogBox-Border", tile=true, tileSize=32, edgeSize=24, insets={left=8,right=8,top=8,bottom=8} }); local theme = GetTheme(); f:SetBackdropColor(theme.bg[1],theme.bg[2],theme.bg[3],theme.bg[4]); f:SetBackdropBorderColor(theme.border[1],theme.border[2],theme.border[3],theme.border[4]);
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); title:SetPoint("TOP", f, "TOP", 0, -16); title:SetText("ButtonForge Macro Manager");
    local close = CustomButton(f, "Close", 68, 22, w-92, -14, function() f:Hide(); end, {0.14,0.04,0.04,1,0.75,0.12,0.12,1}); ButtonTooltip(close, "Close", "Closes the Macro Manager. ESC also closes it.");
    M.themeButton = CustomButton(f, "Theme: Obsidian", 150, 22, w-250, -14, function(self) ShowThemeMenu(self); end); ButtonTooltip(M.themeButton, "Macro Manager theme", "Opens a theme selector. Dark themes are listed first, then a separator, then light themes.");
    M.statusText = CreateLabel(f, "Ready.", 24, -44, "GameFontHighlightSmall", w-56);
    CreateLabel(f, "Search library", 24, -70, "GameFontNormalSmall"); M.searchBox = CreateEdit(f, w-48, 22, 24, -88); M.searchBox:SetScript("OnTextChanged", function(self) M.search = self:GetText() or ""; M.selected = nil; M.macroOffset = 0; Refresh(); end);

    local topY, sideH = -120, 390; local folderW, macroW = 270, 330; local editorX = 22 + folderW + 14 + macroW + 14; local editorW = w - editorX - 22;
    local folderPanel = CreatePanel(f, "Folders", 22, topY, folderW, sideH); M.folderRowFrames = {};
    folderPanel:EnableMouseWheel(true); folderPanel:SetScript("OnMouseWheel", function(self, delta) if delta and delta < 0 then M.folderOffset = (M.folderOffset or 0) + 1; else M.folderOffset = math.max(0, (M.folderOffset or 0) - 1); end Refresh(); end);
    for i=1,M.folderRows do local b = CreateFrame("Button", nil, folderPanel); b:SetWidth(folderW-28); b:SetHeight(24); b:SetPoint("TOPLEFT", folderPanel, "TOPLEFT", 12, -32 - (i-1)*26); b:SetFrameLevel(folderPanel:GetFrameLevel()+8); b:SetBackdrop({ bgFile="Interface\\ChatFrame\\ChatFrameBackground", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", tile=true, tileSize=8, edgeSize=6, insets={left=1,right=1,top=1,bottom=1} }); b:SetBackdropColor(0.045,0.05,0.06,1); b:SetBackdropBorderColor(0.16,0.18,0.22,1); b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.Text:SetPoint("LEFT", b, "LEFT", 8, 0); b.Text:SetWidth(folderW-42); b.Text:SetJustifyH("LEFT"); b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); b:EnableMouseWheel(true); b:SetScript("OnMouseWheel", function(self, delta) if delta and delta < 0 then M.folderOffset = (M.folderOffset or 0) + 1; else M.folderOffset = math.max(0, (M.folderOffset or 0) - 1); end Refresh(); end); b:SetScript("OnClick", function(self, button) if self.FolderName then local combo = ComboFor(button); local foldersAll = GetFoldersFlat(); local key = string.upper(tostring(self.FolderName)); if combo == ActionCombo("FolderMoveCombo", "RightButton") then MoveSelectedToFolder(self.FolderName); elseif combo == ActionCombo("FolderToggleCombo", "CTRL-LeftButton") then if FolderHasChildren(self.FolderName, foldersAll) then M.collapsed[key] = not M.collapsed[key]; else SetStatus("Selected folder has no subfolders to collapse/expand.", 1,0.82,0); end; M.folder = self.FolderName; M.macroOffset = 0; Refresh(); else M.folder = self.FolderName; M.macroOffset = 0; Refresh(); end end end); b:SetScript("OnMouseUp", function(self) if self.FolderName and BFUILib and BFUILib.GetDragInfo then local cmd, data = BFUILib.GetDragInfo(); if cmd == "bfmacro" and data then M.selected = data; MoveSelectedToFolder(self.FolderName); if BFUILib.StopDraggingIcon then BFUILib.StopDraggingIcon(); end end end end); b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(0.8,0.65,0.2,1); ShowTooltip(self, "Folder", "Left-click selects the folder. The collapse/expand and move-to-folder mouse combos can be changed in Macros tab. Dragging a BF macro onto a folder also moves it there."); end); b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(0.16,0.18,0.22,1); GameTooltip:Hide(); end); b.BFMMThemeRole = "row"; M.folderRowFrames[i] = b; end
    CustomButton(folderPanel, "Up", 52, 22, 28, -296, function() M.folderOffset = math.max(0, (M.folderOffset or 0) - 1); Refresh(); end);
    CustomButton(folderPanel, "Down", 62, 22, 88, -296, function() M.folderOffset = (M.folderOffset or 0) + 1; Refresh(); end);
    CustomButton(folderPanel, "Toggle", 70, 22, 158, -296, function() local foldersAll = GetFoldersFlat(); if M.folder and FolderHasChildren(M.folder, foldersAll) then local key = string.upper(tostring(M.folder)); M.collapsed[key] = not M.collapsed[key]; Refresh(); else SetStatus("Selected folder has no subfolders to collapse/expand.", 1,0.82,0); end end);
    M.folderNameBox = CreateEdit(folderPanel, folderW-24, 22, 12, -324);
    CustomButton(folderPanel, "New", 52, 22, 8, -354, function() CreateOrRenameFolder("new") end);
    CustomButton(folderPanel, "Child", 58, 22, 64, -354, function() CreateOrRenameFolder("child") end);
    CustomButton(folderPanel, "Rename", 68, 22, 128, -354, function() CreateOrRenameFolder("rename") end);
    CustomButton(folderPanel, "Delete", 58, 22, 202, -354, DeleteFolder);

    local listPanel = CreatePanel(f, "Macros", 22+folderW+14, topY, macroW, sideH); M.macroRowFrames = {};
    CreateLabel(listPanel, "Configurable clicks. Drag = assign.", 92, -8, "GameFontDisableSmall", macroW-112);
    listPanel:EnableMouseWheel(true); listPanel:SetScript("OnMouseWheel", function(self, delta) if delta and delta < 0 then M.macroOffset = (M.macroOffset or 0) + 1; else M.macroOffset = math.max(0, (M.macroOffset or 0) - 1); end Refresh(); end);
    for i=1,M.macroRows do local b = CreateFrame("Button", nil, listPanel); b:SetWidth(macroW-28); b:SetHeight(24); b:SetPoint("TOPLEFT", listPanel, "TOPLEFT", 12, -32 - (i-1)*25); b:SetFrameLevel(listPanel:GetFrameLevel()+8); b:SetBackdrop({ bgFile="Interface\\ChatFrame\\ChatFrameBackground", edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", tile=true, tileSize=8, edgeSize=6, insets={left=1,right=1,top=1,bottom=1} }); b:SetBackdropColor(0.045,0.05,0.06,1); b:SetBackdropBorderColor(0.16,0.18,0.22,1); b.Icon = b:CreateTexture(nil, "ARTWORK"); b.Icon:SetWidth(18); b.Icon:SetHeight(18); b.Icon:SetPoint("LEFT", b, "LEFT", 4, 0); b.Text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.Text:SetPoint("LEFT", b.Icon, "RIGHT", 7, 0); b.Text:SetWidth(macroW-58); b.Text:SetJustifyH("LEFT"); b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); b:EnableMouseWheel(true); b:SetScript("OnMouseWheel", function(self, delta) if delta and delta < 0 then M.macroOffset = (M.macroOffset or 0) + 1; else M.macroOffset = math.max(0, (M.macroOffset or 0) - 1); end Refresh(); end); b:RegisterForDrag("LeftButton"); b:SetScript("OnClick", function(self, button) if self.MacroName then local combo = ComboFor(button); M.selected = self.MacroName; SelectMacro(self.MacroName, true); Refresh(); if combo == ActionCombo("MacroMenuCombo", "RightButton") then ShowContextMenu(self); elseif combo == ActionCombo("MacroPickupCombo", "MiddleButton") then DragMacro(); end end end); b:SetScript("OnDragStart", function(self) if self.MacroName then M.selected = self.MacroName; DragMacro(); end end); b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(0.8,0.65,0.2,1); if self.MacroName then ShowTooltip(self, self.MacroName, "Left-click selects. Menu/pickup combos can be changed in Macros tab. Drag to assign."); end end); b:SetScript("OnLeave", function(self) self:SetBackdropBorderColor(0.16,0.18,0.22,1); GameTooltip:Hide(); end); b.BFMMThemeRole = "row"; M.macroRowFrames[i] = b; end
    CustomButton(listPanel, "Up", 52, 22, 12, -354, function() M.macroOffset = math.max(0, (M.macroOffset or 0) - 1); Refresh(); end);
    CustomButton(listPanel, "Down", 64, 22, 72, -354, function() M.macroOffset = (M.macroOffset or 0) + 1; Refresh(); end);
    local macroDeleteBtn = CustomButton(listPanel, "Delete", 70, 22, 150, -354, DeleteMacro); ButtonTooltip(macroDeleteBtn, "Delete selected macro", "Deletes the selected ButtonForge macro. The confirmation behavior is controlled from the Macros tab.");
    CreateLabel(listPanel, "Mouse wheel scrolls list.", 230, -357, "GameFontDisableSmall", macroW-244);

    local editPanel = CreatePanel(f, "Macro Workbench", editorX, topY, editorW, sideH);
    M.iconButton = CreateFrame("Button", nil, editPanel); M.iconButton:SetWidth(50); M.iconButton:SetHeight(50); M.iconButton:SetPoint("TOPLEFT", editPanel, "TOPLEFT", 14, -34); M.iconButton:RegisterForDrag("LeftButton"); M.iconButton:SetFrameLevel(editPanel:GetFrameLevel()+8); M.iconButton.Icon = M.iconButton:CreateTexture(nil, "ARTWORK"); M.iconButton.Icon:SetAllPoints(M.iconButton); M.iconButton.Icon:SetTexture(M.icon); M.iconButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square"); M.iconButton:SetScript("OnClick", function() OpenIconPicker(true); end); M.iconButton:SetScript("OnDragStart", DragMacro); ButtonTooltip(M.iconButton, "Macro icon", "Click to choose. Drag to assign this macro to a ButtonForge button.");
    local choose = CustomButton(editPanel, "Choose Icon", 104, 24, 78, -36, function() OpenIconPicker(true); end); ButtonTooltip(choose, "Choose icon", "Opens the searchable icon library. If already open, it resets to the default center position.");
    local drag = CustomButton(editPanel, "Drag to Assign", 112, 24, 190, -36, DragMacro); ButtonTooltip(drag, "Drag selected macro", "Starts a ButtonForge drag icon for the selected saved BF macro.");
    CreateLabel(editPanel, "Name", 14, -92, "GameFontNormalSmall"); M.nameBox = CreateEdit(editPanel, editorW-104, 22, 90, -88);
    CreateLabel(editPanel, "Icon path", 14, -124, "GameFontNormalSmall"); M.iconPathBox = CreateEdit(editPanel, editorW-104, 22, 90, -120); M.iconPathBox:SetScript("OnTextChanged", function(self) M.icon = self:GetText() or M.icon; if M.iconButton and M.iconButton.Icon then M.iconButton.Icon:SetTexture(M.icon); end end);
    CreateLabel(editPanel, "Body", 14, -156, "GameFontNormalSmall"); M.countText = CreateLabel(editPanel, "", editorW-210, -156, "GameFontHighlightSmall", 190, "RIGHT");
    M.bodyBox = CreateLargeEdit(editPanel, "ButtonForgeMacroManagerBodyEditBox", editorW-28, 150, 14, -174); M.bodyBox:SetScript("OnTextChanged", function(self) local _, max = 64, 1024; if Util and Util.GetBFMacroLimits then _, max = Util.GetBFMacroLimits(); end; local n = string.len(self:GetText() or ""); if M.countText then M.countText:SetText(tostring(n).." / "..tostring(max)); end end);
    local by = -334; CustomButton(editPanel, "New", 50, 24, 14, by, NewMacro); CustomButton(editPanel, "Save", 56, 24, 70, by, SaveCurrentMacro); CustomButton(editPanel, "Duplicate", 78, 24, 132, by, DuplicateMacro); CustomButton(editPanel, "Delete", 60, 24, 216, by, DeleteMacro); CustomButton(editPanel, "Export", 62, 24, 282, by, ExportSelected); CustomButton(editPanel, "Manual", 78, 24, 350, by, function() SetStatus("Use drag-to-assign whenever possible. Manual exact assignment remains in the compact Macros tab.", 1,0.82,0); end);

    local bottomY = -538; local bottomH = h - 562; if bottomH < 184 then bottomH = 184; end
    local importPanel = CreatePanel(f, "Import / Export Dock", 22, bottomY, w-44, bottomH);
    local leftW = math.floor((w-82)/2); local rightX = leftW + 38;
    CreateLabel(importPanel, "External sources", 14, -26, "GameFontNormalSmall");
    CustomButton(importPanel, "Import Blizzard", 130, 24, 14, -48, ImportAllBlizzard); CustomButton(importPanel, "Import SuperDuperMacro", 176, 24, 152, -48, ImportSDM); CustomButton(importPanel, "Import MacroBank", 136, 24, 338, -48, ImportMacroBank);
    local undo = CustomButton(importPanel, "Undo Change", 104, 24, 492, -48, UndoImport); ButtonTooltip(undo, "Undo macro-library change", "Can undo: Blizzard macro imports, SuperDuperMacro imports, MacroBank imports, raw macros-cache.txt paste imports, ButtonForge macro-string imports, and Delete All macros while that history entry is still available."); undo.TooltipBodyFunc = function() return "Can undo: Blizzard macro imports, SuperDuperMacro imports, MacroBank imports, raw macros-cache.txt paste imports, ButtonForge macro-string imports, and Delete All macros while that history entry is still available.\n\nLast undoable change: "..((Util and Util.GetBFMacroImportUndoSummary and Util.GetBFMacroImportUndoSummary()) or "Nothing available."); end;
    local redo = CustomButton(importPanel, "Redo", 64, 24, 604, -48, RedoImport); ButtonTooltip(redo, "Redo macro-library change", "Can redo the most recently undone macro-library change from the same history: imports and Delete All macros while still available."); redo.TooltipBodyFunc = function() return "Can redo the most recently undone macro-library change from the same history: imports and Delete All macros while still available.\n\nLast redoable change: "..((Util and Util.GetBFMacroImportRedoSummary and Util.GetBFMacroImportRedoSummary()) or "Nothing available."); end;
    CustomButton(importPanel, "Delete All", 86, 24, 676, -48, DeleteAllMacros, {0.12,0.035,0.035,1,0.9,0.08,0.08,1});

    CreateLabel(importPanel, "Raw macros-cache.txt paste", 14, -84, "GameFontNormalSmall");
    CreateLabel(importPanel, "Target folder", 14, -108, "GameFontDisableSmall");
    M.cacheFolderBox = CreateEdit(importPanel, 226, 22, 104, -104); M.cacheFolderBox:SetText("Imported / macros-cache.txt");
    CustomButton(importPanel, "Preview Cache", 118, 24, 340, -104, PreviewCache); CustomButton(importPanel, "Import Cache", 108, 24, 466, -104, ImportCache);
    M.cacheBox = CreateLargeEdit(importPanel, "ButtonForgeMacroManagerCachePasteBox", leftW, bottomH-150, 14, -136);

    CreateLabel(importPanel, "ButtonForge macro strings", rightX, -84, "GameFontNormalSmall");
    CustomButton(importPanel, "Preview String", 116, 24, rightX, -104, PreviewBFString); CustomButton(importPanel, "Import String", 104, 24, rightX+126, -104, ImportBFString); CustomButton(importPanel, "Export All", 82, 24, rightX+240, -104, ExportAll);
    M.exportBox = CreateLargeEdit(importPanel, "ButtonForgeMacroManagerExportBox", leftW, bottomH-150, rightX, -136); M.importBox = M.exportBox;

    EnsureSpecialFrame("ButtonForgeBFMacroManager"); f:Hide();
end

Refresh = function()
    if not M.frame then return; end
    local folders = BuildVisibleFolders(); local allFolders = GetFoldersFlat(); local counts = GetFolderCounts();
    local exists = false; for i=1,#folders do if folders[i] == M.folder then exists = true; end end; if not exists then M.folder = "All folders"; M.folderOffset = 0; end
    if M.folderOffset > math.max(0, #folders - M.folderRows) then M.folderOffset = math.max(0, #folders - M.folderRows); end
    for i=1,M.folderRows do local b = M.folderRowFrames[i]; local name = folders[i + (M.folderOffset or 0)]; if name then b.FolderName = name; local selected = (name == M.folder); local theme = GetTheme(); local c = selected and theme.selected or theme.row; b:SetBackdropColor(c[1], c[2], c[3], c[4] or 1); b:SetBackdropBorderColor(selected and 0.95 or 0.16, selected and 0.78 or 0.18, selected and 0.18 or 0.22, 1); local depth = FolderDepth(name); local hasKids = FolderHasChildren(name, allFolders); local key = string.upper(tostring(name)); local mark = hasKids and (M.collapsed[key] and "+ " or "- ") or "  "; if name == "All folders" or name == "Unfiled" then mark = "  "; end; local label = (selected and "|cffffff00> |r" or "  ")..string.rep("  ", depth)..mark..FolderShortName(name).." |cff888888("..tostring(counts[name] or 0)..")|r"; b.Text:SetText(label); if b.Text.SetTextColor then if selected then b.Text:SetTextColor(1,0.95,0.25); else b.Text:SetTextColor(0.86,0.88,0.9); end end; b:Show(); else b.FolderName = nil; b:Hide(); end end
    if M.folderNameBox and (not M.folderNameBox:HasFocus()) then M.folderNameBox:SetText((M.folder ~= "All folders" and M.folder ~= "Unfiled") and FolderShortName(M.folder) or ""); end
    local macros = GetMacros(); if M.macroOffset > math.max(0, #macros - M.macroRows) then M.macroOffset = math.max(0, #macros - M.macroRows); end
    local selectedVisible = false; for i=1,#macros do if macros[i] == M.selected then selectedVisible = true; end end
    if M.selected and Util and Util.GetBFMacro and Util.GetBFMacro(M.selected) then
        -- keep the selected macro even while browsing another folder; this makes Move to selected folder work.
    elseif not selectedVisible then
        M.selected = macros[1]; SelectMacro(M.selected, false);
    end
    for i=1,M.macroRows do local b = M.macroRowFrames[i]; local name = macros[i + (M.macroOffset or 0)]; if name then local e = Util and Util.GetBFMacro and Util.GetBFMacro(name) or nil; local selected = (name == M.selected); local theme = GetTheme(); local c = selected and theme.selected or theme.row; b.MacroName = name; b:SetBackdropColor(c[1], c[2], c[3], c[4] or 1); b:SetBackdropBorderColor(selected and 0.95 or 0.16, selected and 0.78 or 0.18, selected and 0.18 or 0.22, 1); b.Icon:SetTexture((e and e.Icon) or "Interface\\Icons\\INV_Misc_Note_06"); b.Text:SetText((selected and "|cffffff00> |r" or "  ")..tostring(name)); if b.Text.SetTextColor then if selected then b.Text:SetTextColor(1,0.95,0.25); else b.Text:SetTextColor(0.86,0.88,0.9); end end; b:Show(); else b.MacroName = nil; b:Hide(); end end
    if M.countText and M.bodyBox then local _, max = 64, 1024; if Util and Util.GetBFMacroLimits then _, max = Util.GetBFMacroLimits(); end; M.countText:SetText(tostring(string.len(M.bodyBox:GetText() or "")).." / "..tostring(max)); end
    SetStatus(M.status or "Ready.");
end

function ButtonForge_OpenBFMacroManager()
    if not M.frame then Build(); end
    M.frame:Show(); BringToFront(M.frame, 2500); if M.frame.Raise then M.frame:Raise(); end
    SelectMacro(M.selected, true); Refresh();
end

function ButtonForge_RefreshBFMacroManager()
    if M.frame and M.frame:IsShown() then Refresh(); end
end
