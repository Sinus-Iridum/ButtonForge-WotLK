--[[
    Author: Alternator (Massiner of Nathrezim)
    Copyright 2010
	
	Notes:
]]

if (BFKeyBinder == nil) then BFKeyBinder = {}; end local KeyBinder = BFKeyBinder;
if (BFUILib == nil) then BFUILib = {}; end local UILib = BFUILib;

KeyBinder.SelectedBar = nil;
KeyBinder.SelectedButton = nil;
KeyBinder.ButtonMasks = KeyBinder.ButtonMasks or {};

local SystemMode;
local SystemKinds = {"Pet", "Stance", "Micro", "Bags"};

local function GetSystemTarget(Mask)
	local Widget = Mask and Mask.BFSystemWidget;
	if (Widget and Widget.EntryKey and Widget.BFBar.Active and Widget:IsVisible() and Mask:IsVisible()) then
		return Widget;
	end
end

local function ShowSystemBinding(Widget)
	local Key = BFUtil.SystemBars.Config(Widget.BFBar).Keys[Widget.EntryKey];
	local Text = Key and GetBindingText(Key, "KEY_", 1) or "No BF key assigned";
	SystemMode.Status:SetText((Widget.Label or Widget.EntryKey).."  |  "..Text);
end

local function SetSystemBinding(Mask, Key)
	local Widget = GetSystemTarget(Mask);
	if (not Widget) then return; end
	local OK, Why = BFUtil.SystemBars.SetKey(Widget.BFBar.Kind, Widget.EntryKey, Key);
	if (OK) then
		ShowSystemBinding(Widget);
	else
		SystemMode.Status:SetText(Why);
	end
end

-- v1.58.004: Bonus-bar buttons can fail to open the keybinding dialog when
-- relying on the original per-button OnEnter -> one moving click-mask flow.
-- Build explicit temporary click masks over every button in the selected bar
-- while keybind mode is active.  This makes bonusaction/custom bonus helper
-- buttons bindable exactly like normal buttons without touching secure actions.
local function BF_KeyBinder_GetMask(i)
	local mask = KeyBinder.ButtonMasks[i];
	if (not mask) then
		mask = CreateFrame("Button", nil, BFConfigureLayer);
		mask:RegisterForClicks("AnyUp");
		mask:SetFrameStrata("TOOLTIP");
		mask:SetToplevel(true);
		mask.HLTexture = mask:CreateTexture(nil, "OVERLAY");
		mask.HLTexture:SetTexture("Interface\\TARGETINGFRAME\\UI-RaidTargetingIcon_1");
		mask.HLTexture:SetTexCoord(0, 1, 0, 1);
		mask.HLTexture:SetAllPoints(mask);
		mask.HLTexture:SetBlendMode("ADD");
		mask.HLTexture:Hide();
		mask:SetScript("OnEnter", function(self)
			self.HLTexture:Show();
			SetCursor("CAST_CURSOR");
			local Widget = GetSystemTarget(self);
			if (Widget) then ShowSystemBinding(Widget); end
		end);
		mask:SetScript("OnLeave", function(self)
			self.HLTexture:Hide();
			SetCursor(nil);
		end);
		mask:SetScript("OnClick", function(self, button)
			if (self.BFSystemWidget) then
				if (button == "RightButton") then SetSystemBinding(self, nil);
				else KeyBinder.OnSystemBindingInput(self, button); end
			elseif (button == "RightButton") then
				KeyBinder.CancelButtonSelectorMode();
			elseif (button == "LeftButton" and self.BFButtonRef) then
				KeyBinder.ShowBindingDialog(self.BFButtonRef);
			end
		end);
		mask:SetScript("OnMouseWheel", function(self, delta)
			KeyBinder.OnSystemBindingInput(self, delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN");
		end);
		KeyBinder.ButtonMasks[i] = mask;
	end
	return mask;
end

local function HideMask(Mask)
	Mask:Hide();
	Mask.HLTexture:Hide();
	Mask.BFButtonRef = nil;
	Mask.BFSystemWidget = nil;
	Mask:ClearAllPoints();
end

function KeyBinder.HideButtonMasks()
	for _, Mask in ipairs(KeyBinder.ButtonMasks) do HideMask(Mask); end
end

local function PlaceMask(Mask, Widget, Parent, Index)
	Mask:SetParent(Parent);
	Mask:ClearAllPoints();
	Mask:SetAllPoints(Widget);
	Mask:SetFrameLevel(9000 + Index);
	Mask:Show();
end

function KeyBinder.ShowButtonMasks(Bar)
	KeyBinder.HideButtonMasks();
	if (not Bar or not Bar.Buttons) then return; end
	for i = 1, #Bar.Buttons do
		local button = Bar.Buttons[i];
		if (button and button.Widget) then
			local mask = BF_KeyBinder_GetMask(i);
			mask.BFButtonRef = button;
			mask:EnableMouseWheel(false);
			PlaceMask(mask, button.Widget, BFConfigureLayer, i);
		end
	end
end


function KeyBinder.SetButtonSelectorMode(Bar)
	if (KeyBinder.SelectedBar == Bar) then
		KeyBinder.CancelButtonSelectorMode();
		return;
	elseif (KeyBinder.SelectedBar or (SystemMode and SystemMode:IsShown())) then
		KeyBinder.CancelButtonSelectorMode();
	end
	BFBindingMode:Show();
	KeyBinder.SelectedBar = Bar;
	KeyBinder.ShowButtonMasks(Bar);
end
function KeyBinder.CancelButtonSelectorMode()
	if (SystemMode and SystemMode:IsShown()) then SystemMode:Hide(); end
	KeyBinder.HideButtonMasks();
	BFBindingMode:Hide();
end
function KeyBinder.OnHideBindingMode()
	KeyBinder.HideButtonMasks();
	KeyBinder.HideBindingDialog();	--This will chain through to clear the keybind input state

	if (KeyBinder.SelectedBar) then
		KeyBinder.SelectedBar:CancelKeyBindMode();
	end

	KeyBinder.SelectedBar = nil;
	KeyBinder.SelectedButton = nil;
end

function KeyBinder.ShowBindingDialog(Button)
	if (KeyBinder.SelectedButton == Button) then
		KeyBinder.HideBindingDialog();
		return;
	elseif (KeyBinder.SelectedButton) then
		KeyBinder.HideBindingDialog();
	end
	
	if (Button) then
		KeyBinder.SelectedButton = Button
		if (KeyBinder.SelectedButton.ButtonSave["KeyBinding"]) then
			BFBindingDialogBinding:SetText(KeyBinder.SelectedButton.ButtonSave["KeyBinding"]);
		else
			BFBindingDialogBinding:SetText(NORMAL_FONT_COLOR_CODE..NOT_BOUND..FONT_COLOR_CODE_CLOSE);
		end
		BFBindingDialog:Show();
		BFBindingDialog:ClearAllPoints();
		BFBindingDialog:SetPoint("RIGHT", KeyBinder.SelectedButton.Widget, "LEFT");
		UILib.LockMask();
	end
end
function KeyBinder.HideBindingDialog()
	BFBindingDialog:Hide();
end
function KeyBinder.OnHideBindingDialog()
	KeyBinder.CancelBindingMode();
	BFBindingDialog:ClearAllPoints();
	BFBindingDialog.Message.Text:SetText("");
	BFBindingDialogBinding:SetText(NORMAL_FONT_COLOR_CODE..NOT_BOUND..FONT_COLOR_CODE_CLOSE);
	UILib.UnlockMask();
	KeyBinder.SelectedButton = nil;
end

function KeyBinder.InputBindingMode()
	if (BFBindingOverlay:IsShown()) then
		KeyBinder.CancelBindingMode();
		return;
	end
	if (InCombatLockdown()) then
		BFBindingDialog.Message.Text:SetText("Bindings Cannot be Updated While in Combat");
		return;
	end
	BFBindingDialog.Message.Text:SetText("Press Key to Bind to Button");
	BFBindingDialogBinding:LockHighlight();
	BFBindingOverlay:Show();
end
function KeyBinder.CancelBindingMode()
	BFBindingDialog.Message.Text:SetText("");
	BFBindingOverlay:Hide();
end
function KeyBinder.OnHideBindingOverlay()
	BFBindingDialogBinding:UnlockHighlight();
end

function KeyBinder.UpdateBinding(Binding)
	if (not KeyBinder.SelectedButton:SetKeyBind(Binding)) then
		BFBindingDialog.Message.Text:SetText("Bindings Cannot be Updated While in Combat");
		return;
	end
	if (Binding ~= nil and Binding ~= "") then
		BFBindingDialogBinding:SetText(Binding);
		BFBindingDialog.Message.Text:SetText("Key Bound Successfully");
	else
		BFBindingDialogBinding:SetText(NORMAL_FONT_COLOR_CODE..NOT_BOUND..FONT_COLOR_CODE_CLOSE);
		BFBindingDialog.Message.Text:SetText("");
	end
	

end


local function BindingFromInput(Input)
	if (GetBindingFromClick(Input) == "SCREENSHOT") then
		RunBinding("SCREENSHOT");
		return;
	end
	
	--These are bindings that I won't allow
	if (Input == "UNKNOWN" or 
		Input == "LeftButton" or
		Input == "RightButton") then
		return;
	end
	
	--These are modifier keys so don't constitute bindings by themselves
	if (Input == "LSHIFT" or
		Input == "RSHIFT" or
		Input == "LCTRL" or
		Input == "RCTRL" or
		Input == "LALT" or
		Input == "RALT" ) then
		return;
	end
	
	--Translate button clicks
	if (Input == "MiddleButton") then
		Input = "BUTTON3";
	elseif (strfind(Input, "Button", 1, true)) then
		Input = strupper(Input);
	end
	
	--Prepend Modifiers
	if (IsShiftKeyDown()) then
		Input = "SHIFT-"..Input;
	end
	if (IsControlKeyDown()) then
		Input = "CTRL-"..Input;
	end
	if (IsAltKeyDown()) then
		Input = "ALT-"..Input;
	end
	return Input;
end

function KeyBinder.OnInputBindingOverlay(Input)
	if (not BFBindingOverlay:IsShown()) then return; end
	if (Input == "ESCAPE") then KeyBinder.CancelBindingMode(); return; end
	local Key = BindingFromInput(Input);
	if (not Key) then return; end
	KeyBinder.CancelBindingMode();
	KeyBinder.UpdateBinding(Key);
end

function KeyBinder.OnSystemBindingInput(Mask, Input)
	if (not SystemMode or not SystemMode:IsVisible()) then return; end
	if (Input == "ESCAPE") then SystemMode:Hide(); return; end
	local Key = BindingFromInput(Input);
	if (Key) then SetSystemBinding(Mask, Key); end
end

local function RefreshSystemMasks()
	local Count = 0;
	local Bars = BFUtil.SystemBars.Bars;
	for _, Kind in ipairs(SystemKinds) do
		local Bar = Bars[Kind];
		if (Bar and Bar.Active and Bar.Frame:IsVisible()) then
			for i = 1, Bar.Count do
				local Widget = Bar.Buttons[i];
				if (Widget.EntryKey and Widget:IsVisible()) then
					Count = Count + 1;
					local Mask = BF_KeyBinder_GetMask(Count);
					if (Mask.BFSystemWidget ~= Widget) then
						Mask.BFSystemWidget = Widget;
						Mask:EnableMouseWheel(true);
						PlaceMask(Mask, Widget, SystemMode, Count);
					end
				end
			end
		end
	end
	for i = Count + 1, #KeyBinder.ButtonMasks do
		local Mask = KeyBinder.ButtonMasks[i];
		if (Mask.BFSystemWidget) then HideMask(Mask); end
	end
	return Count;
end

local function CreateSystemMode()
	local Frame = CreateFrame("Frame", nil, UIParent);
	Frame:Hide();
	Frame:SetFrameStrata("DIALOG");
	Frame:SetPoint("TOP", UIParent, "TOP", 0, -72);
	Frame:SetWidth(535);
	Frame:SetHeight(58);
	Frame:SetBackdrop({bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12});
	local Hint = Frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall");
	Hint:SetPoint("TOPLEFT", Frame, "TOPLEFT", 12, -11);
	Hint:SetText("Hover a BF button and press a key. Right-click clears. Esc finishes.");
	Frame.Status = Frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall");
	Frame.Status:SetPoint("BOTTOMLEFT", Frame, "BOTTOMLEFT", 12, 12);
	local Done = CreateFrame("Button", nil, Frame, "UIPanelButtonTemplate");
	Done:SetPoint("RIGHT", Frame, "RIGHT", -10, 0);
	Done:SetWidth(72);
	Done:SetHeight(24);
	Done:SetText("Done");
	Done:SetScript("OnClick", function() Frame:Hide(); end);
	Frame:SetScript("OnKeyDown", function(_, Key) KeyBinder.OnSystemBindingInput(GetMouseFocus(), Key); end);
	Frame:SetScript("OnHide", function(self)
		self:EnableKeyboard(false);
		self:SetScript("OnUpdate", nil);
		self:UnregisterEvent("PLAYER_REGEN_DISABLED");
		if (self:IsShown()) then self:Hide(); end
		KeyBinder.HideButtonMasks();
		SetCursor(nil);
	end);
	Frame:SetScript("OnEvent", function(self) self:Hide(); end);
	return Frame;
end

function KeyBinder.ShowSystemBindingMode()
	if (InCombatLockdown()) then return false, "Set keys outside combat."; end
	KeyBinder.CancelButtonSelectorMode();
	if (not SystemMode) then SystemMode = CreateSystemMode(); end
	if (RefreshSystemMasks() == 0) then return false, "Show a BF Pet, Stance, Micro or Bag button first."; end
	if (ButtonForge_GUI_Hide) then ButtonForge_GUI_Hide(); end
	GameTooltip:Hide();
	SystemMode.Status:SetText("Pet Bar, Stance Bar, Micro Menu and Bag Bar");
	SystemMode.Elapsed = 0;
	SystemMode:SetScript("OnUpdate", function(self, Elapsed)
		self.Elapsed = self.Elapsed + Elapsed;
		if (self.Elapsed >= 0.1) then self.Elapsed = 0; RefreshSystemMasks(); end
	end);
	SystemMode:RegisterEvent("PLAYER_REGEN_DISABLED");
	SystemMode:Show();
	SystemMode:EnableKeyboard(true);
	return true;
end

SLASH_BUTTONFORGESYSTEMBIND1 = "/bfbind";
SlashCmdList.BUTTONFORGESYSTEMBIND = function()
	local OK, Why = KeyBinder.ShowSystemBindingMode();
	if (not OK) then DEFAULT_CHAT_FRAME:AddMessage("ButtonForge - "..Why); end
end;
