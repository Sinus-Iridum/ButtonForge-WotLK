--[[
    Author: Alternator (Massiner of Nathrezim)
    Copyright 2010

	Notes:
]]

local UILib = BFUILib;
local Util = BFUtil;
local Const = BFConst;

local DragIcon = CreateFrame("FRAME", "ssasm", BFIconDragOverlay);
DragIcon:SetPoint("TOPLEFT", UIParent, "TOPLEFT");
DragIcon:SetFrameStrata("FULLSCREEN_DIALOG");
DragIcon.CornerTexture = DragIcon:CreateTexture();
DragIcon.CornerTexture:SetPoint("TOPLEFT", DragIcon, "TOPLEFT");
DragIcon.CornerTexture:SetPoint("BOTTOMRIGHT", DragIcon, "BOTTOMRIGHT");
DragIcon.CornerTexture:SetTexture(Const.ImagesDir.."Pickup.tga");
DragIcon.CornerTexture:SetDrawLayer("OVERLAY");
DragIcon.Texture = DragIcon:CreateTexture();
DragIcon.Texture:SetPoint("TOPLEFT", DragIcon, "TOPLEFT");
DragIcon.Texture:SetPoint("BOTTOMRIGHT", DragIcon, "BOTTOMRIGHT");

function UILib.StartDraggingIcon(Icon, Width, Height, Command, Data, Subvalue, TexCoords)
	DragIcon:SetScript("OnUpdate", DragIcon.OnUpdate);
	if (BFIconDragOverlay) then
		BFIconDragOverlay:SetFrameStrata("TOOLTIP");
		BFIconDragOverlay:SetFrameLevel(4950);
	end
	DragIcon:SetFrameStrata("TOOLTIP");
	DragIcon:SetFrameLevel(4960);
	if (Command ~= "bfmacro") then
		SetCursor("");
		if (BFIconDragOverlay) then BFIconDragOverlay:EnableMouse(true); end
	else
		SetCursor(nil);
		if (BFIconDragOverlay) then BFIconDragOverlay:EnableMouse(false); end
	end
	if (BFIconDragOverlay) then
		BFIconDragOverlay:SetScript("OnEnter", function()
			if (DragIcon.CustomCommand ~= "bfmacro") then SetCursor(""); else SetCursor(nil); end
		end);
	end
	DragIcon:EnableMouse(false);
	BFIconDragOverlay:Show();
	DragIcon.Texture:SetTexture(Icon);
	DragIcon:SetSize(Width, Height);
	if (TexCoords) then
		DragIcon.Texture:SetTexCoord(unpack(TexCoords));
	else
		DragIcon.Texture:SetTexCoord(0, 1, 0, 1);
	end
	DragIcon.CustomCommand = Command;
	DragIcon.CustomData = Data;
	DragIcon.CustomSubvalue = Subvalue;
	PlaySoundFile("Sound\\Interface\\Uspelliconpickup.Wav");
	Util.CursorAction = true;
	Util.RefreshGridStatus();
	--DragIcon:RegisterEvent("CURSOR_UPDATE");
	DragIcon.Started = true;
	if (Command == "bfmacro" and WorldFrame and not DragIcon.BFMacroWorldCancelHooked) then
		DragIcon.BFMacroWorldCancelHooked = true;
		WorldFrame:HookScript("OnMouseDown", function()
			if (DragIcon.CustomCommand == "bfmacro") then UILib.StopDraggingIcon(); end
		end);
	end
	if (Command == "bfmacro" and not DragIcon.BFMacroEscHooked) then
		DragIcon.BFMacroEscHooked = true;
		local esc = CreateFrame("Frame", "ButtonForgeBFMacroDragCancelFrame", UIParent);
		esc:Hide();
		esc:EnableKeyboard(true);
		if (esc.SetPropagateKeyboardInput) then esc:SetPropagateKeyboardInput(true); end
		esc:SetScript("OnKeyDown", function(self, key) if key == "ESCAPE" and DragIcon.CustomCommand == "bfmacro" then UILib.StopDraggingIcon(); end end);
		DragIcon.BFMacroEscFrame = esc;
	end
	if (Command == "bfmacro" and DragIcon.BFMacroEscFrame) then DragIcon.BFMacroEscFrame:Show(); end

end

-- Owned system ordering uses a pass-through cursor. Ordinary BF cursors keep
-- their original overlay and cancellation behavior.
function UILib.SetSystemDrag(Enabled)
    DragIcon.SystemDrag=Enabled and true or nil;
    if Enabled then DragIcon:UnregisterEvent("CURSOR_UPDATE");BFIconDragOverlay:EnableMouse(false);end
end
function UILib.IsSystemDrag() return DragIcon.SystemDrag and DragIcon.CustomCommand and true or false;end

function UILib.StopDraggingIcon()
    DragIcon.SystemDrag=nil;
	DragIcon:SetScript("OnUpdate", nil);
	if (DragIcon.CustomCommand) then
		DragIcon:UnregisterEvent("CURSOR_UPDATE");
		DragIcon:UnregisterEvent("CURSOR_UPDATE");
		DragIcon.CustomCommand = nil;
		DragIcon.CustomData = nil;
		DragIcon.CustomSubvalue = nil;
		PlaySoundFile("Sound\\Interface\\Uspellicondrop.Wav");
		SetCursor(nil);
		DragIcon:UnregisterEvent("CURSOR_UPDATE");
		Util.CursorAction = false;
		Util.RefreshGridStatus();
		if (DragIcon.BFMacroEscFrame) then DragIcon.BFMacroEscFrame:Hide(); end
		BFIconDragOverlay:Hide()
		if (BFIconDragOverlay) then
			BFIconDragOverlay:EnableMouse(true);
			BFIconDragOverlay:SetFrameStrata("LOW");
			BFIconDragOverlay:SetFrameLevel(1);
			BFIconDragOverlay:SetScript("OnEnter", function() SetCursor(""); end);
		end
	end
end

function UILib.GetDragInfo()
	return DragIcon.CustomCommand, DragIcon.CustomData, DragIcon.CustomSubvalue;
end

function DragIcon:OnEvent(Event)
	UILib.StopDraggingIcon();
end

function DragIcon:OnUpdate()
	local Left, Top = GetCursorPosition();
	local Scale = UIParent:GetEffectiveScale();

	if (DragIcon.Started) then
		if (DragIcon.CustomCommand ~= "bfmacro") then SetCursor(""); else SetCursor(nil); end
		DragIcon.Started = false;
		if not DragIcon.SystemDrag then DragIcon:RegisterEvent("CURSOR_UPDATE");end
	end
	if (self.Left ~= Left or self.Top ~= Top) then
		self.Left = Left;
		self.Top = Top;
		self:ClearAllPoints();
		self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", Left / Scale, Top / Scale);
	end
end


DragIcon:SetScript("OnEvent", DragIcon.OnEvent);
