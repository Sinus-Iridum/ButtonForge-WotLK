--[[
    Author: Alternator (Massiner of Nathrezim)
    Copyright 2010
	
Notes:
	- Texture retrieval on Spells will not return different state textures for a spell (e.g. Wisp, when a Hunter Aspect is selected)
	- Texture retrieval on Macros will however return the different state textures - I do not believe this can be leveraged to fix the above
	- Index refers to the players index to a macro, spell, Companion etc...
	- Id refers to the universal Id where one exists
	- I would have liked to add operations to the CheckButton instances, but this may or may not be safe, so instead I create an instance with a CheckButton member
	- Because Frames can be dynamically created, abandoned Frames need to be managed... This could lead to recycling them, but consider that later on
	- OnClick of the SecureButtonTemplate has some subtle but important behaviour as follows
		- Clears the Cursor
		- If the Cursor is a Spell and the button type is spell it wont trigger the action, other situations it does (workaround is to temporarily clear the type attribute)
	- Querying Companion information is dicey when the player first enters the gameworld (during a new session, or perhaps empty cache??)
		- A COMPANION_UPDATE event triggers when this data is available for query, unfortunately other things can trigger the same event before this as well, making it not as useful
		- A work around is to continually try to create the companion cache until it successfully runs to completetion
	- Macros with Companions as the action, will return the action as though it were a spell :S
		- Since basically none of the spell functions actually work with companions (even though they have a spell id!?!?) we need to detect if it really is a spell or not
		- This is done by creating a reverse cache of the companions for easy lookup
	- MouseOver macro conditional changed has the following considerations
		- The Event CURSOR_UPDATE is not sufficient for this, since if the cursor does not change such as mousing from one enemy to the next, or moving onto the enemy name plate (cursor changes but mouseover hasn't, but now we wont get a cursor_update when they move completely off)
		- The Event UPDATE_MOUSEOVER_UNIT would have done the trick, except it does not fire when the player mouses off a target to nothing
		- The solution is to check the players mouseover target on a per frame basis, and put a 1 frame delay in before refreshing, so far this does not appear to incur a big penalty (i'd still like to avoid doing it however)

	- Button is inherited for each Button created
		- each created Button has a table entry called Widget, this is the actual button widget shown on screen
		- The above is important to remember since sometimes a Button function called be called with the first parameter as the Widget (not the Button, in these cases, the : operator has not been used
			and the first parameter will be Widget)... This is due to the setting of some Button functions as Scripts for events on the Widget.
]]

--Create a mapping to the needed elements (allocate the item if necessary)

local Util = BFUtil;
local Const = BFConst;
local Button = BFButton;
local UILib = BFUILib;
local CustomAction = BFCustomAction;
local KeyBinder = BFKeyBinder;
Button.__index = Button;

local IsUsableSpell = IsUsableSpell;

function Util.ShouldShowMissingTooltip(Category)
	local Settings = ButtonForgeGlobalSettings and ButtonForgeGlobalSettings.MissingActionTooltips;
	return type(Settings) ~= "table" or Settings[Category] ~= false;
end

-- v1.52.003: trim the outer pixels of normal spell/item/macro icons.
-- At small bar scale + UI scale, the uncropped icon edges can expose rough
-- black seams from old Blizzard/ButtonForge textures. Keep the change narrow:
-- it only adjusts icon texcoords, not button frames, borders, or layers.
local BF_ICON_CROP = 0.07;
local function BF_ApplyDefaultIconCrop(Icon)
	if (Icon) then
		Icon:SetTexCoord(BF_ICON_CROP, 1 - BF_ICON_CROP, BF_ICON_CROP, 1 - BF_ICON_CROP);
	end
end


-- WotLK throws a hard Lua usage error when GetCompanionInfo/GetCompanionCooldown
-- is called with nil or out-of-range values. Saved profiles from other characters,
-- old ButtonForge versions, or missing mounts/critters can legitimately produce
-- nil companion type/index during startup. Keep companion buttons fail-safe.
local function BF_IsValidCompanionType(Type)
	return (Type == "MOUNT" or Type == "CRITTER");
end

local function BF_SafeGetCompanionInfo(Type, Index)
	Index = tonumber(Index);
	if (not BF_IsValidCompanionType(Type) or not Index or Index < 1) then
		return nil;
	end
	local Count = 0;
	if (GetNumCompanions) then
		local Ok, Result = pcall(GetNumCompanions, Type);
		if (Ok and Result) then
			Count = Result;
		end
	end
	if (Count and Count > 0 and Index > Count) then
		return nil;
	end
	local Ok, Id, Name, SpellId, Texture, Active = pcall(GetCompanionInfo, Type, Index);
	if (Ok) then
		return Id, Name, SpellId, Texture, Active;
	end
	return nil;
end

local function BF_SafeGetCompanionCooldown(Type, Index)
	Index = tonumber(Index);
	if (not BF_IsValidCompanionType(Type) or not Index or Index < 1) then
		return nil, nil, nil;
	end
	local Ok, Start, Duration, Enable = pcall(GetCompanionCooldown, Type, Index);
	if (Ok) then
		return Start, Duration, Enable;
	end
	return nil, nil, nil;
end

local function BF_LookupCompanion(Name)
	if (Name and Util.LookupCompanion) then
		local Ok, LookupType, LookupIndex = pcall(Util.LookupCompanion, Name);
		if (Ok) then
			return LookupType, tonumber(LookupIndex);
		end
	end
	return nil, nil;
end



-- WotLK companion mounts do not expose a clean "is flying mount" flag, but
-- Blizzard action buttons can still know when a flying mount is not currently
-- usable. Use the best signal available, then fall back to a conservative name
-- heuristic for flying mounts. This keeps ground mounts lit in normal outdoor
-- areas while darkening flyers in no-fly areas such as old-world zones or
-- restricted Dalaran subareas.
local function BF_TextLower(Text)
	if (Text) then
		return string.lower(Text);
	end
	return "";
end

local function BF_IsProbablyFlyingMountName(Name, SpellName)
	local Text = BF_TextLower((Name or "").." "..(SpellName or ""));
	if (Text == " ") then
		return false;
	end
	if (string.find(Text, "raven lord", 1, true)) then
		return false;
	end
	return (string.find(Text, "gryphon", 1, true)
		or string.find(Text, "wind rider", 1, true)
		or string.find(Text, "wyvern", 1, true)
		or string.find(Text, "hippogryph", 1, true)
		or string.find(Text, "dragonhawk", 1, true)
		or string.find(Text, "drake", 1, true)
		or string.find(Text, "proto%-drake")
		or string.find(Text, "nether ray", 1, true)
		or string.find(Text, "netherwing", 1, true)
		or string.find(Text, "frostbrood", 1, true)
		or string.find(Text, "frost wyrm", 1, true)
		or string.find(Text, "frostwyrm", 1, true)
		or string.find(Text, "phoenix", 1, true)
		or string.find(Text, "ashes of al", 1, true)
		or string.find(Text, "flying carpet", 1, true)
		or string.find(Text, "carpet", 1, true)
		or string.find(Text, "flying machine", 1, true)
		or string.find(Text, "gyrocopter", 1, true)
		or string.find(Text, "rocket", 1, true)
		or string.find(Text, "mimiron", 1, true)
		or string.find(Text, "invincible", 1, true)
		or string.find(Text, "celestial steed", 1, true)
		or string.find(Text, "x%-51"));
end

local function BF_SafeIsFlyableArea()
	if (IsFlyableArea) then
		local Ok, Flyable = pcall(IsFlyableArea);
		if (Ok) then
			return Flyable and true or false;
		end
	end
	return false;
end

local function BF_SafeIsUsableSpell(SpellName)
	if (SpellName and SpellName ~= "" and IsUsableSpell) then
		local Ok, Usable, NotEnoughMana = pcall(IsUsableSpell, SpellName);
		if (Ok) then
			return Usable, NotEnoughMana;
		end
	end
	return nil, nil;
end

local function BF_GetCompanionSpellName(Type, Index)
	local Id, Name, SpellId, Texture = BF_SafeGetCompanionInfo(Type, Index);
	if (SpellId) then
		return GetSpellInfo(SpellId), Name;
	end
	return nil, Name;
end

-- All mount buttons share the same action-slot map. Invalidate it on
-- action/companion changes and zone entry, never by allocating another frame.
local BF_CompanionActions;
local BF_CompanionActionEvents = CreateFrame("Frame");
for _, event in ipairs({"ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "COMPANION_UPDATE", "COMPANION_LEARNED", "PLAYER_ENTERING_WORLD"}) do
    BF_CompanionActionEvents:RegisterEvent(event);
end
BF_CompanionActionEvents:SetScript("OnEvent", function() BF_CompanionActions = nil; end);

local function BF_FindMatchingCompanionActionSlot(Type, Index, Name, SpellName)
    if not GetActionInfo then return nil; end
    if not BF_CompanionActions then
        local actions = { indexes = {}, names = {}, spells = {} };
        for slot = 1, 120 do
            local ok, kind, id, subtype = pcall(GetActionInfo, slot);
            if ok and kind == "companion" then
                local index = tonumber(id);
                if subtype and index then
                    local key = subtype..":"..index;
                    if not actions.indexes[key] then actions.indexes[key] = slot; end
                end
                local spell, name = BF_GetCompanionSpellName(subtype, index);
                if name and not actions.names[name] then actions.names[name] = slot; end
                if spell and not actions.spells[spell] then actions.spells[spell] = slot; end
            elseif ok and kind == "spell" and id then
                local spell = GetSpellInfo(id);
                if spell and not actions.spells[spell] then actions.spells[spell] = slot; end
            end
        end
        BF_CompanionActions = actions;
    end
    local actions = BF_CompanionActions;
    Index = tonumber(Index);
    local best = Type and Index and actions.indexes[Type..":"..Index] or nil;
    local byName = Name and actions.names[Name];
    local bySpell = SpellName and actions.spells[SpellName];
    if byName and (not best or byName < best) then best = byName; end
    if bySpell and (not best or bySpell < best) then best = bySpell; end
    return best;
end

local function BF_SafeIsUsableAction(Slot)
	if (Slot and IsUsableAction) then
		local Ok, Usable, NotEnoughMana = pcall(IsUsableAction, Slot);
		if (Ok) then
			return Usable, NotEnoughMana;
		end
	end
	return nil, nil;
end

local function BF_ResolveCompanion(Type, Index, Id, Name, SpellName)
	Index = tonumber(Index);
	local LookupType, LookupIndex = BF_LookupCompanion(Name);
	if LookupIndex and (not Type or LookupType == Type) then
		Type = LookupType;
		Index = tonumber(LookupIndex);
	end
	local CurrentId, CurrentName, SpellId, Texture = BF_SafeGetCompanionInfo(Type, Index);
	if CurrentId and CurrentName and SpellId then
		local CurrentSpellName = GetSpellInfo(SpellId);
		local NoSavedIdentity = not (Id or Name or SpellName);
		local SameId = Id and tostring(Id) == tostring(CurrentId);
		if NoSavedIdentity or SameId or Name == CurrentName or (SpellName and SpellName == CurrentSpellName) then
			return CurrentId, Type, Index, CurrentName, CurrentSpellName or SpellName, Texture, false;
		end
	end
	return nil, Type, Index, Name, SpellName, nil, true;
end

--[[--------------------------------------------------------------
		Create a New Button
----------------------------------------------------------------]]
function Button.New(Parent, ButtonSave, ButtonLocked, TooltipEnabled)
	if (InCombatLockdown()) then
		return;
	end
	local NewButton = {};
	setmetatable(NewButton, Button);		

	NewButton.Widget = Button.CreateButtonWidget(Parent);
	local Name = NewButton.Widget:GetName();
	NewButton.WIcon 			= _G[Name.."Icon"];
	NewButton.WNormalTexture 	= _G[Name.."NormalTexture"];
	NewButton.WCooldown 		= _G[Name.."Cooldown"];	
	if (NewButton.WCooldown) then
		NewButton.WCooldown.ParentButton = NewButton;
		NewButton.WCooldown.noCooldownCount = true; -- BF owns/blocks cooldown number integrations until the Integrations tab enables one.
	end
	NewButton.WCount 			= _G[Name.."Count"];
	NewButton.WBorder 			= _G[Name.."Border"];
	NewButton.WFlashTexture 	= _G[Name.."Flash"];
	NewButton.WHotKey 			= _G[Name.."HotKey"];
	NewButton.WName 			= _G[Name.."Name"];
	NewButton.Widget.ParentButton = NewButton;
	if (Util.ApplyTextStyleToButton) then
		Util.ApplyTextStyleToButton(NewButton);
	end
	
	NewButton.WNormalTexture:SetVertexColor(1.0, 1.0, 1.0, 0.5);	

	NewButton.UpdateTooltip = Button.Empty;
	NewButton:Configure(Parent, ButtonSave, ButtonLocked, TooltipEnabled);
	
	return NewButton;
end

function Button.ApplyClickRegistration(Widget)
	if (not Widget) then
		return;
	end
	-- v1.53.000: ButtonForge-only Snowfall-style activation.
	-- AnyDown makes ButtonForge keybinds/clicks fire on press instead of release.
	-- Keep this scoped to ButtonForge widgets; do not hijack Blizzard/Bartender binds.
	if (ButtonForgeSave and ButtonForgeSave["CastOnKeyDown"]) then
		Widget:RegisterForClicks("AnyDown");
	else
		Widget:RegisterForClicks("AnyUp");
	end
end

function Button.CreateButtonWidget(Parent)
	local Widget = CreateFrame("CheckButton", Const.ButtonNaming..Const.ButtonSeq, Parent, "SecureActionButtonTemplate, ActionButtonTemplate");
	Const.ButtonSeq = Const.ButtonSeq + 1;
	Widget:SetAttribute("checkselfcast", true);
	Widget:SetAttribute("checkfocuscast", true);
	Widget:RegisterForDrag("LeftButton", "RightButton");
	Button.ApplyClickRegistration(Widget);
	Widget:SetScript("OnReceiveDrag", Button.OnReceiveDrag);
	Widget:SetScript("OnDragStart", Button.OnDragStart);
	Widget:SetScript("PostClick", Button.PostClick);
	Widget:SetScript("PreClick", Button.PreClick);
	
	return Widget;
end

--[[ Configure the button for use --]]
function Button:Configure(Parent, ButtonSave, ButtonLocked, TooltipEnabled)
	self.Widget:SetParent(Parent);
	Button.ApplyClickRegistration(self.Widget);
	self.ButtonSave = ButtonSave;
	
	local Mode = ButtonSave["Mode"];
	if (Mode == "spell") then
		self:SetCommandExplicitSpell(ButtonSave["SpellId"], ButtonSave["SpellNameRank"], ButtonSave["SpellName"], ButtonSave["SpellBook"]);	--the util functions will get both the index and the book
		
	elseif (Mode == "item") then
		self:SetCommandExplicitItem(ButtonSave["ItemId"], ButtonSave["ItemName"], ButtonSave["ItemLink"]);
	
	elseif (Mode == "macro") then
		self:SetCommandExplicitMacro(ButtonSave["MacroIndex"], ButtonSave["MacroName"], ButtonSave["MacroBody"]);

	elseif (Mode == "bfmacro") then
		self:SetCommandExplicitBFMacro(ButtonSave["BFMacroLibraryName"] or ButtonSave["BFMacroName"], ButtonSave["BFMacroBody"], ButtonSave["BFMacroIcon"]);
		
	elseif (Mode == "companion") then
		self:SetCommandExplicitCompanion(ButtonSave["CompanionId"], ButtonSave["CompanionType"], ButtonSave["CompanionIndex"], ButtonSave["CompanionName"], ButtonSave["CompanionSpellName"], ButtonSave["CompanionTexture"]);
		
	elseif (Mode == "equipmentset") then
		self:SetCommandExplicitEquipmentSet(ButtonSave["EquipmentSetId"], ButtonSave["EquipmentSetName"]);
	
	elseif (Mode == "bonusaction") then
		self:SetCommandExplicitBonusAction(ButtonSave["BonusActionId"]);
		
	elseif (Mode == "customaction") then
		self:SetCommandExplicitCustomAction(ButtonSave["CustomActionName"]);
		
	else
		self:ClearCommand();
	end
	
	if (ButtonForgeSave["RightClickSelfCast"]) then
		self.Widget:SetAttribute("unit2", "player");
	else
		self.Widget:SetAttribute("unit2", nil);
	end
	self:SetButtonLock(ButtonLocked);
	self:SetTooltipEnabled(TooltipEnabled);
	self:SetKeyBind(ButtonSave["KeyBinding"]);
	self:Show();
	self:FullRefresh();
	if (Util.ApplyTextStyleToButton) then
		Util.ApplyTextStyleToButton(self);
	end
end





--[[--------------------------------------------------------------
	Deallocate the Button
----------------------------------------------------------------]]
function Button:Deallocate()
	self:ClearCommand();
	self:SetKeyBind(nil);
	self:Hide();
end





--[[--------------------------------------------------------------
	Set functions
----------------------------------------------------------------]]
function Button:SetButtonLock(Value)
	self.Locked = Value;
end

function Button:SetTooltipEnabled(Value)
	self.TooltipEnabled = Value;
	self:SetOnEnter();
	if not Value then
		self.UpdateTooltip = Button.Empty;
		if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self.Widget) then GameTooltip:Hide(); end
	end
end

function Button:SetKeyBind(Key)
	if (InCombatLockdown()) then
		return false;
	end
	
	-- Keep each saved key, but only a shown/eligible bar may install its override.
	ClearOverrideBindings(self.Widget);
	if (Key ~= "" and Key ~= nil) then
		self.ButtonSave["KeyBinding"] = Key;
		local Parent = self.Widget:GetParent();
		local Bonus = Parent and Parent:GetAttribute("BFBonusBar");
		local Active = not Bonus or Parent:GetAttribute("state-bfbonus") == "active";
		if ((not Parent or Parent:IsShown()) and Active) then
			SetOverrideBindingClick(self.Widget, Bonus and true or false, Key, self.Widget:GetName());
		end
		self.WHotKey:SetText(GetBindingText(Key, "KEY_", 1));
		self.WHotKey:ClearAllPoints();
		self.WHotKey:SetPoint("TOPLEFT", self.Widget, "TOPLEFT", -2, -2);
		self.WHotKey:SetVertexColor(0.6, 0.6, 0.6);
		self.Widget:SetAttribute("KeyBindValue", Key);
		self.WHotKey:Show();
	else
		--clear the binding
		self.ButtonSave["KeyBinding"] = nil;
		self.WHotKey:SetText(RANGE_INDICATOR);
		self.WHotKey:ClearAllPoints();
		self.WHotKey:SetPoint("TOPLEFT", self.Widget, "TOPLEFT", 1, -2);
		self.Widget:SetAttribute("KeyBindValue", nil);
		self.WHotKey:Hide();
	end

	if (Util.ApplyTextStyleToButton) then
		Util.ApplyTextStyleToButton(self, true);
	end

	return true;
end

function Button:SetOnEnter(Value)
	if (Value == "KeyBind") then
		self.Widget:SetScript("OnEnter", Button.OnEnterKeyBind);
		self.Widget:SetScript("OnLeave", nil);
	elseif (self.TooltipEnabled) then
		self.Widget:SetScript("OnEnter", Button.OnEnterTooltip);
		self.Widget:SetScript("OnLeave", Button.OnLeaveTooltip);
	else
		self.Widget:SetScript("OnEnter", nil);		
		self.Widget:SetScript("OnLeave", nil);
	end
end





--[[-------------------------------------------------------------------------
	OnEnter / OnLeave handlers
---------------------------------------------------------------------------]]
function Button.OnLeaveTooltip(Widget)
	GameTooltip:Hide();
	Widget.ParentButton.UpdateTooltip = Button.Empty;
end

function Button.OnEnterTooltip(Widget)
	local self = Widget.ParentButton;
	GameTooltip_SetDefaultAnchor(GameTooltip, Widget);
	self.UpdateTooltip = Button.UpdateHoveredTooltip;
	self.Widget.UpdateTooltip = self.UpdateTooltip;
	self:UpdateTooltip();
end

function Button:UpdateHoveredTooltip()
	self = self.ParentButton or self;
	if GameTooltip.IsOwned and not GameTooltip:IsOwned(self.Widget) then
		GameTooltip_SetDefaultAnchor(GameTooltip, self.Widget);
	end
	self:UpdateTooltipFunc();
end

function Button.OnEnterKeyBind(Widget)
	UILib.SetMask(Widget.ParentButton, KeyBinder.ShowBindingDialog, KeyBinder.CancelButtonSelectorMode, Widget, "CAST_CURSOR","Interface/TARGETINGFRAME/UI-RaidTargetingIcon_1", {0, 1, 0, 1});
	GameTooltip_SetDefaultAnchor(GameTooltip, Widget);
end





--[[----------------------------------------------------------------------------------
		Button Display altering functions (used when reducing cols/rows or hiding 
		such as when the grid is not always on, or the button is deallocated
------------------------------------------------------------------------------------]]
function Button:Fade(Value)
	if (Value) then
		self.Widget:SetAlpha(0.5);
	else
		self.Widget:SetAlpha(1);
	end
end

function Button:Hide()
	if (InCombatLockdown()) then
		return;
	end
	self.Widget:Hide();
end

function Button:Show()
	if (InCombatLockdown()) then
		return;
	end
	self.Widget:Show();
end





--[[------------------------------------------------------------------------------------------
	Functions that manage setting the action for the button, including the script handlers
	for the player drag/dropping actions
--------------------------------------------------------------------------------------------]]

--[[ Script Handlers --]]
local function BF_ButtonLockedEditAllowed(self, Widget)
	return (not self or not self.Locked or (Widget and Widget.BFAllowLockedEditThisClick) or (Util.IsCtrlShiftLockedDragEditActive and Util.IsCtrlShiftLockedDragEditActive()));
end

function Button.PreClick(Widget)
	if (InCombatLockdown()) then
		return;
	end
	
	local self = Widget.ParentButton;
	local Command, Data, Subvalue = Util.GetDraggedAction();
	Util.StoreCursor(Command, Data, Subvalue);			--Always store this, so that if it is nil PostClick wont try to use it
	Widget.BFLockedEditBlocked = nil;
	Widget.BFCtrlShiftLockedDragNoCast = nil;
	Widget.BFAllowLockedEditThisClick = nil;

	-- v1.54.001: CTRL+SHIFT locked-button drag-edit must not also fire the action.
	-- With key-down activation enabled, the protected click happens before the drag
	-- can begin. Temporarily blank the action type while the modifier is held on a
	-- locked button, then restore it in PostClick if no cursor/edit payload existed.
	-- v1.56.001: remember CTRL+SHIFT state for this click/drop. On some clients the
	-- modifier state can be gone by PostClick/OnReceiveDrag, making locked bars feel
	-- like they swallowed the dragged spell. If CTRL+SHIFT was valid at PreClick,
	-- honor it through the whole drop operation.
	local CtrlShiftLockedDragEdit = (self and self.Locked and Util.IsCtrlShiftLockedDragEditActive and Util.IsCtrlShiftLockedDragEditActive());
	if (CtrlShiftLockedDragEdit) then
		Widget.BFAllowLockedEditThisClick = true;
	end
	if (Command or CtrlShiftLockedDragEdit) then
		Widget.BackupType = Widget:GetAttribute("type");
		Widget:SetAttribute("type", "");	--Temp unset the type to prevent any action happening
		if (Command and not BF_ButtonLockedEditAllowed(self, Widget)) then
			Widget.BFLockedEditBlocked = true;
		elseif (CtrlShiftLockedDragEdit and not Command) then
			Widget.BFCtrlShiftLockedDragNoCast = true;
		end
	end
end

function Button.PostClick(Widget)
	local self = Widget.ParentButton;
	if (not InCombatLockdown()) then
		local Command, Data, Subvalue = Util.GetStoredCursor();
		if (Command) then
			if (Widget.BFLockedEditBlocked) then
				Widget.BFLockedEditBlocked = nil;
				Util.SetCursor(Command, Data, Subvalue);
				self.Widget:SetAttribute("type", Widget.BackupType);
			elseif (BF_ButtonLockedEditAllowed(self, Widget)) then
				Util.StoreCursor(self:GetCursor());		--Store the info from the button for later setting the cursor
				if (self:SetCommandFromTriplet(Command, Data, Subvalue)) then	--Set the button to the cursor
					Util.SetCursor(Util.GetStoredCursor());					--On success set the cursor to the stored button info
				else
					Util.SetCursor(Command, Data, Subvalue);				--On fail set the cursor to what ever it was
					self.Widget:SetAttribute("type", Widget.BackupType);			--and restore the button mode
				end
			else
				Util.SetCursor(Command, Data, Subvalue);
				self.Widget:SetAttribute("type", Widget.BackupType);
			end
		elseif (Widget.BFCtrlShiftLockedDragNoCast) then
			Widget.BFCtrlShiftLockedDragNoCast = nil;
			self.Widget:SetAttribute("type", Widget.BackupType);
		end
	end
	Widget.BFAllowLockedEditThisClick = nil;
	self:UpdateChecked();
end

function Button.OnReceiveDrag(Widget)
    local self = Widget.ParentButton;
    if not InCombatLockdown() and BF_ButtonLockedEditAllowed(self, Widget) then
        local Command, Data, Subvalue = Util.GetDraggedAction();
        if Command then
            Util.StoreCursor(self:GetCursor());
            if self:SetCommandFromTriplet(Command, Data, Subvalue) then
                Util.SetCursor(Util.GetStoredCursor());
            end
        end
    end
end

function Button.OnDragStart(Widget)
    local self = Widget.ParentButton;
    if not InCombatLockdown() and BF_ButtonLockedEditAllowed(self, Widget) then
        local Command, Data, Subvalue = Util.GetDraggedAction();
        Util.StoreCursor(self:GetCursor());
        if self:SetCommandFromTriplet(Command, Data, Subvalue) then
            Util.SetCursor(Util.GetStoredCursor());
        end
    end
end

--[[ Set up the buttons action based on the triplet of data provided from the cursor --]]
function Button:SetCommandFromTriplet(Command, Data, Subvalue)
	if (InCombatLockdown()) then
		return false;
	end
	
	local OldMode = self.Mode;
	
	if (Command == "spell") then
		if self:SetCommandSpell(Data, Subvalue) == false then return false; end -- Index and spellbook
    elseif Command == "petaction" then
        if not self:SetCommandPetAction(Data) then return false; end
	elseif (Command == "item") then
		self:SetCommandItem(Data, Subvalue);   --Data = Id, Subvalue = Link
	elseif (Command == "macro") then
		self:SetCommandMacro(Data);            --Data = Index
	elseif (Command == "bfmacro") then
		self:SetCommandBFMacro(Data);          --Data = ButtonForge macro library name
    elseif (Command == "companion") then
        self:SetCommandCompanion(Data, Subvalue);	--Data = Index, Subvalue = MOUNT/CRITTER
	elseif (Command == "equipmentset") then
		self:SetCommandEquipmentSet(Data);			--Data = Name
	elseif (Command == "bonusaction") then
		self:SetCommandBonusAction(Data);			--Data = Id (1 to 12)
	elseif (Command == "customaction") then
		self:SetCommandCustomAction(Data);			--Data = Action
	elseif (Command == nil or Command == "") then
		self:ClearCommand();
	else
		return false;
	end
	
	self:FullRefresh();
	return true;
end

--[[ Function to clear the command on the button --]]
function Button:ClearCommand()
	self:SetEnvClear();
	self:SetAttributes(nil, nil);
	self:SaveClear();
	self:ResetAppearance();
end

--[[ Set the individual types of actions including obtained any extra data they may need --]]
function Button:SetCommandSpell(Index, Book)
    local Name, Rank;
    if Book == BOOKTYPE_PET then Name, Rank = Util.GetPetSpellName(Index);
    else Name, Rank = GetSpellInfo(Index, Book); end
    if not Name then return false; end
    local NameRank = Util.GetFullSpellName(Name, Rank);
    local Id = Util.GetSpellId(Index, Book) or Util.GetSpellId(NameRank);
    if Book == BOOKTYPE_PET then Util.CachePetSpellIndexes(); end
    self:SetCommandExplicitSpell(Id, NameRank, Name, Book);
    return true;
end

-- Native command tokens use the existing custom-action persistence path;
-- learned abilities retain the normal pet-spell feedback and execution path.
function Button:SetCommandPetAction(Slot)
    Slot = tonumber(Slot);
    if not Slot or Slot < 1 or Slot > (NUM_PET_ACTION_SLOTS or 10) or Slot ~= math.floor(Slot) or not GetPetActionInfo then return false; end
    local Name, Rank, Texture, IsToken = GetPetActionInfo(Slot);
    if not Name then return false; end
    if IsToken then
        local Action = CustomAction.GetPetCommandAction and CustomAction.GetPetCommandAction(Name);
        if not Action then return false; end
        self:SetCommandExplicitCustomAction(Action);
        return true;
    end
    local Index = Util.GetPetActionSpellIndex(Name, Rank);
    if not Index then return false; end
    return self:SetCommandSpell(Index, BOOKTYPE_PET);
end
function Button:SetCommandItem(Id, Link)
	local Name, CleanLink = GetItemInfo(Id);
	self:SetCommandExplicitItem(Id, Name, CleanLink or Link);
end
function Button:SetCommandMacro(Index)
	local Name, Texture, Body = GetMacroInfo(Index);
	self:SetCommandExplicitMacro(Index, Name, Body);
end
function Button:SetCommandBFMacro(Name)
	local Entry = nil;
	if (Util and Util.GetBFMacro) then Entry = Util.GetBFMacro(Name); end
	local Body = Entry and Entry.Body or nil;
	local Icon = Entry and Entry.Icon or nil;
	local DisplayName = Entry and Entry.Name or Name;
	self:SetCommandExplicitBFMacro(DisplayName, Body, Icon);
end
function Button:SetCommandCompanion(Index, Type)
	Index = tonumber(Index);
	local Id, Name, SpellId, Texture = BF_SafeGetCompanionInfo(Type, Index);
	local SpellName = SpellId and GetSpellInfo(SpellId) or nil;
	-- Do not clear the button if the companion cache is not ready. Keep the
	-- type/index so RefreshCompanion can reconnect it when the list becomes available.
	self:SetCommandExplicitCompanion(Id, Type, Index, Name, SpellName, Texture);
	return (Id and Name and SpellName) and true or false;
end
function Button:SetCommandEquipmentSet(Name)
	local Id = select(2, GetEquipmentSetInfoByName(Name));	--Id isn't really used, but since it is available and appears reliable (i.e. doesn't change??) I will store it away just in case
	self:SetCommandExplicitEquipmentSet(Id, Name);
end
function Button:SetCommandBonusAction(Id)
	self:SetCommandExplicitBonusAction(Id);
end
function Button:SetCommandCustomAction(Name)
	self:SetCommandExplicitCustomAction(Name);
end

--[[ Set the individual types of actions (all data needed is supplied to the functions as args) --]]
function Button:SetCommandExplicitSpell(Id, NameRank, Name, Book)
	if type(NameRank) ~= "string" or NameRank == "" then
		local ClientName, Rank;
		if tonumber(Id) then ClientName, Rank = GetSpellInfo(tonumber(Id)); end
		Name = Name or ClientName;
		NameRank = Util.GetFullSpellName(Name, Rank);
	end
	self:SetEnvSpell(Id, NameRank, Name, Book);
	self:SetAttributes(NameRank and "spell", NameRank);
	self:SaveSpell(Id, NameRank, Name, Book);
end
function Button:SetCommandExplicitItem(Id, Name, Link)
	local ItemId = tonumber(Id) or (type(Link) == "string" and tonumber(string.match(Link, "item:(%d+)")));
	self:SetEnvItem(ItemId or Id or Name, Name, Link);
	local Item = Name or (ItemId and "item:"..ItemId) or (type(Id) == "string" and Id ~= "" and Id);
	self:SetAttributes(Item and "item", Item);
	self:SaveItem(Id, Name, Link);
end

local function FindMacro(Index, Name, Body)
	local NamedIndex = Name and Name ~= "" and GetMacroIndexByName(Name);
	if NamedIndex and NamedIndex > 0 then
		return NamedIndex;
	end
	if type(Body) == "string" and Body ~= "" then
		local AccountCount, CharacterCount = GetNumMacros();
		for Offset = 1, AccountCount + CharacterCount do
			local Slot = Offset;
			if Offset > AccountCount then Slot = Const.MAX_ACCOUNT_MACROS + Offset - AccountCount; end
			if GetMacroBody(Slot) == Body then return Slot; end
		end
	elseif (not Name or Name == "") and Index and GetMacroInfo(Index) then
		-- A legacy profile can store only the character-local macro slot.
		return Index;
	end
end

function Button:SetCommandExplicitMacro(Index, Name, Body)
	local Resolved = FindMacro(Index, Name, Body);
	if Resolved then
		local LiveName, _, LiveBody = GetMacroInfo(Resolved);
		Name, Body = LiveName or Name, LiveBody or Body;
	end
	self:SetEnvMacro(Resolved, Name, Body);
	self:SetAttributes(Resolved and "macro", Resolved);
	self:SaveMacro(Resolved or Index, Name, Body);
end
function Button:SetCommandExplicitBFMacro(Name, Body, Icon)
	local Entry = nil;
	if (Util and Util.GetBFMacro) then Entry = Util.GetBFMacro(Name); end
	if (Entry) then
		Name = Entry.Name or Name;
		Body = Entry.Body or Body;
		Icon = Entry.Icon or Icon;
	end
	self:SetEnvBFMacro(Name, Body, Icon);
	self:SetAttributes("bfmacro", Body or "");
	self:SaveBFMacro(Name, Body, Icon);
end
function Button:SetCommandExplicitCompanion(Id, Type, Index, Name, SpellName, Texture)
	Index = tonumber(Index);
	local ResolvedId, ResolvedType, ResolvedIndex, ResolvedName, ResolvedSpellName, ResolvedTexture, Unresolved = BF_ResolveCompanion(Type, Index, Id, Name, SpellName);

	if (not Unresolved) then
		Id = ResolvedId;
		Type = ResolvedType;
		Index = ResolvedIndex;
		Name = ResolvedName;
		SpellName = ResolvedSpellName;
		Texture = ResolvedTexture or Texture;
		self:SetEnvCompanion(Id, Type, Index, Name, SpellName, Texture, false);
		self:SetAttributes("companion", SpellName);
		self:SaveCompanion(Id, Type, Index, Name, SpellName, Texture, false);
		return true;
	end

	-- Preserve missing mounts/critters rather than clearing the button. WotLK
	-- companions are character-specific list indexes, so a profile can reference
	-- a valid mount from another character that does not exist here. The button
	-- stays saved and disabled until RefreshCompanion can resolve it by name.
	self:SetEnvCompanion(Id, ResolvedType or Type, ResolvedIndex or Index, Name, SpellName, Texture, true);
	self:SetAttributes(nil, nil);
	self:SaveCompanion(Id, ResolvedType or Type, ResolvedIndex or Index, Name, SpellName, Texture, true);
	return false;
end
function Button:SetCommandExplicitEquipmentSet(Id, Name)
	self:SetEnvEquipmentSet(Id, Name);
	self:SetAttributes(self.Texture and "equipmentset", Name);
	self:SaveEquipmentSet(Id, Name);
end
function Button:SetCommandExplicitBonusAction(Id)
	self:SetEnvBonusAction(Id);
	self:SetAttributes("bonusaction", Id);
	self:SaveBonusAction(Id);
end
function Button:SetCommandExplicitCustomAction(Name)
	self:SetEnvCustomAction(Name);
	self:SetAttributes("customaction", Name);
	self:SaveCustomAction(Name);
end

--[[ The following functions will configure the button to operate correctly for the specific type of action (these functions must be able to handle the player not knowing spells/macros etc) --]]
local function GetAssignedSpellTexture(Id, NameRank, Book)
	local Index, LiveBook = Util.LookupSpellIndex(NameRank, Book);
	if LiveBook == BOOKTYPE_PET then
		return Index and GetSpellTexture(Index, LiveBook);
	end
	return (Index and GetSpellTexture(Index, LiveBook)) or (NameRank and GetSpellTexture(NameRank)) or (Id and GetSpellTexture(Id));
end

function Button:SetEnvSpell(Id, NameRank, Name, Book)
	self.UpdateTexture 	= Button.Empty;	
	self.UpdateChecked 	= Button.UpdateCheckedSpell;
	self.UpdateEquipped = Button.Empty;
	self.UpdateCooldown	= Button.UpdateCooldownSpell;
	self.UpdateUsable 	= Button.UpdateUsableSpell;
	self.UpdateTextCount = Button.Empty;	
	self.UpdateTooltipFunc = Button.UpdateTooltipSpell;
	self.UpdateRangeTimer = Button.UpdateRangeTimerSpell;
	self.CheckRangeTimer = Button.CheckRangeTimerSpell;
	self.UpdateFlash	= Button.UpdateFlashSpell;

	self.GetCursor 		= Button.GetCursorSpell;

	self.FullRefresh 	= Button.FullRefresh;

	-- v1.58.003: saved profiles can contain spells from another class/profile.
	-- On WotLK those spells may have a saved name/rank but no usable texture in the
	-- current spellbook. The old path called DisplayActive() with a nil texture,
	-- which looked like random black/half-empty buttons. Treat that as a real
	-- missing action and show the question-mark placeholder consistently.
	local Matched = false;
	if (Name) then
		for k, v in pairs(Util.GetLocaleString("SpellWispContains")) do
			if (strfind(Name, v)) then
				Matched = true;
			end
		end
		for k, v in pairs(Util.GetLocaleString("SpellWispExcludes")) do
			if (strfind(Name, v)) then
				Matched = false;
			end
		end
	end
	if (Matched) then
		-- This spell may update its icon to the wisp state...
		self.UpdateTexture = Button.UpdateTextureWispSpell;
	end
	
	self.Mode 			= "spell";
	self.SpellId 		= Id;
	self.SpellNameRank 	= NameRank;
	self.SpellName 		= Name;
	self.SpellBook 		= Book;
	self.Texture = GetAssignedSpellTexture(Id, NameRank, Book);
	self.Target			= "target";
	self.SpellMissing = not self.Texture;
	if NameRank and self.Texture and IsConsumableSpell(NameRank) then
		self.UpdateTextCount = Button.UpdateTextCountSpell;
	end
	
	if (self.SpellMissing) then
		self.UpdateTexture = Button.Empty;
		self.UpdateChecked = Button.UpdateChecked;
		self.UpdateCooldown = Button.Empty;
		self.UpdateUsable = Button.Empty;
		self.UpdateTextCount = Button.Empty;
		self.UpdateRangeTimer = Button.Empty;
		self.CheckRangeTimer = Button.Empty;
		self.UpdateFlash = Button.Empty;
	end
	
	self:ResetAppearance();
	if (self.SpellMissing) then
		self:DisplayMissing();
	else
		self:DisplayActive();
		Util.AddSpell(self);
	end
end
function Button:SetEnvItem(Id, Name, Link)
	self.UpdateTexture 		= Button.Empty;
	self.UpdateChecked 	= Button.UpdateCheckedItem;
	self.UpdateEquipped = Button.UpdateEquippedItem;
	self.UpdateCooldown = Button.UpdateCooldownItem;
	self.UpdateUsable 	= Button.UpdateUsableItem;
	self.UpdateTextCount = Button.UpdateTextCountItem;
	self.UpdateTooltipFunc 	= Button.UpdateTooltipItem;	
	self.UpdateRangeTimer = Button.UpdateRangeTimerItem;
	self.CheckRangeTimer = Button.CheckRangeTimerItem;
	self.UpdateFlash	= Button.Empty;
	
	self.GetCursor 		= Button.GetCursorItem;


	self.FullRefresh 	= Button.FullRefresh;
	
	self.Mode 			= "item";
	self.ItemId 		= Id;
	self.ItemName 		= Name;
	self.ItemLink 		= Link;
	self.Texture		= (Id and GetItemIcon(Id)) or "Interface/Icons/INV_Misc_QuestionMark";
	self.Target			= "target";
	
	self:ResetAppearance();
	if Id then
		self:DisplayActive();
		Util.AddItem(self);
	else
		self.UpdateChecked = Button.UpdateChecked;
		self.UpdateEquipped = Button.Empty;
		self.UpdateCooldown = Button.Empty;
		self.UpdateUsable = Button.Empty;
		self.UpdateTextCount = Button.Empty;
		self.UpdateRangeTimer = Button.Empty;
		self.GetCursor = Button.Empty;
		self:DisplayMissing();
	end
end
function Button:SetEnvMacro(Index, Name, Body)
	self.UpdateTexture 		= Button.UpdateTextureMacro;
	self.UpdateChecked 	= Button.UpdateCheckedMacro;
	self.UpdateEquipped = Button.UpdateEquippedMacro;
	self.UpdateCooldown	= Button.UpdateCooldownMacro;
	self.UpdateUsable 	= Button.UpdateUsableMacro;
	self.UpdateTextCount = Button.Empty;	
	self.UpdateTooltipFunc	 	= Button.UpdateTooltipMacro;
	self.UpdateRangeTimer = Button.UpdateRangeTimerMacro;
	self.CheckRangeTimer = Button.CheckRangeTimerMacro;
	self.UpdateFlash	= Button.UpdateFlashMacro;
	self.TranslateMacro = Button.TranslateMacro;
	self.GetCursor		= Button.GetCursorMacro;


	self.FullRefresh 	= Button.FullRefreshMacro;
	
	self.Mode 			= "macro";
	self.MacroIndex 	= Index;
	self.MacroName 		= Name;
	self.MacroBody 		= Body;
	self.MacroMode 		= nil;
	self.MacroAction 	= nil;
	self.MacroTargetName = nil;
	self.MacroTargetDead = nil;
	self.Texture		= nil;	--set in translate macro
	self.Target			= "target";
	
	self:ResetAppearance();
	if Index then
		self:DisplayActive();
		Util.AddMacro(self);
	else
		self:DisplayMissing();
	end
	self.WName:SetText(Name);
end
function Button:SetEnvBFMacro(Name, Body, Icon)
	self.UpdateTexture 		= Button.UpdateTextureBFMacro;
	self.UpdateChecked 	= Button.UpdateChecked;
	self.UpdateEquipped = Button.Empty;
	self.UpdateCooldown	= Button.Empty;
	self.UpdateUsable 	= Button.UpdateUsableBFMacro;
	self.UpdateTextCount = Button.Empty;
	self.UpdateTooltipFunc 	 	= Button.UpdateTooltipBFMacro;
	self.UpdateRangeTimer = Button.Empty;
	self.CheckRangeTimer = Button.Empty;
	self.UpdateFlash	= Button.Empty;
	self.GetCursor		= Button.GetCursorBFMacro;
	self.FullRefresh 	= Button.FullRefresh;

	self.Mode 			= "bfmacro";
	self.BFMacroLibraryName = Name;
	self.BFMacroName 	= Name;
	self.BFMacroBody 	= Body or "";
	self.BFMacroIcon 	= Icon or "Interface\\Icons\\INV_Misc_Note_06";
	self.Texture		= self.BFMacroIcon;
	self.Target			= "target";

	self:ResetAppearance();
	self:DisplayActive();
	self.WName:SetText(Name or "BF Macro");
end

function Button:SetEnvCompanion(Id, Type, Index, Name, SpellName, Texture, Unresolved)
	self.UpdateTexture 		= Button.Empty;
	self.UpdateChecked 	= Button.UpdateCheckedCompanion;	
	self.UpdateEquipped = Button.Empty;
	self.UpdateCooldown	= Button.UpdateCooldownCompanion;
	self.UpdateUsable 	= Button.UpdateUsableCompanion;
	self.UpdateTextCount = Button.Empty;
	self.UpdateTooltipFunc 	= Button.UpdateTooltipCompanion;
	self.UpdateRangeTimer = Button.Empty;
	self.CheckRangeTimer = Button.Empty;
	self.UpdateFlash	= Button.Empty;
	
	self.GetCursor 		= Button.GetCursorCompanion;

	self.FullRefresh 	= Button.FullRefresh;
	
	self.Mode 				= "companion";
	self.CompanionId 		= Id;
	self.CompanionType 		= Type;
	self.CompanionIndex 	= Index;
	self.CompanionName 		= Name;
	self.CompanionSpellName = SpellName;
	self.CompanionUnresolved = Unresolved and true or false;
	local CurrentId, CurrentName, CurrentSpellId, CurrentTexture = BF_SafeGetCompanionInfo(Type, Index);
	self.Texture 			= Texture or CurrentTexture or "Interface/Icons/INV_Misc_QuestionMark";
	self.Target			= "target";
	
	self:ResetAppearance();
	if (self.CompanionUnresolved) then
		self:DisplayMissing();
	else
		self:DisplayActive();
	end
end
function Button:SetEnvEquipmentSet(Id, Name)
	self.UpdateTexture 		= Button.Empty;
	self.UpdateChecked 	= Button.UpdateChecked;
	self.UpdateEquipped = Button.Empty;
	self.UpdateCooldown = Button.Empty;
	self.UpdateUsable 	= Button.Empty;
	self.UpdateTextCount = Button.Empty;
	self.UpdateTooltipFunc = Button.UpdateTooltipEquipmentSet;
	self.UpdateRangeTimer = Button.Empty;
	self.CheckRangeTimer = Button.Empty;
	self.UpdateFlash	= Button.Empty;
	
	self.GetCursor 		= Button.GetCursorEquipmentSet;

	self.FullRefresh 	= Button.FullRefresh;
	
	self.Mode 			= "equipmentset";
	self.EquipmentSetId	= Id;
	self.EquipmentSetName 	= Name;
	local TextureName = Name and GetEquipmentSetInfoByName(Name);
	self.Texture 		= TextureName and "Interface/Icons/"..TextureName;
	self.Target			= "target";
	
	self:ResetAppearance();
	if self.Texture then self:DisplayActive(); else self:DisplayMissing(); end
	self.WName:SetText(Name);
end
function Button:SetEnvBonusAction(Id)
	self.UpdateTexture 		= Button.UpdateTextureBonusAction;
	self.UpdateChecked 		= Button.UpdateCheckedBonusAction;
	self.UpdateEquipped 	= Button.Empty;
	self.UpdateCooldown 	= Button.UpdateCooldownBonusAction;
	self.UpdateUsable 		= Button.UpdateUsableBonusAction;
	self.UpdateTextCount 	= Button.UpdateTextCountBonusAction;
	self.UpdateTooltipFunc = Button.UpdateTooltipBonusAction;
	self.UpdateRangeTimer = Button.UpdateRangeTimerBonusAction;
	self.CheckRangeTimer = Button.CheckRangeTimerBonusAction;
	self.UpdateFlash	= Button.UpdateFlashBonusAction;
	
	self.GetCursor 		= Button.GetCursorBonusAction;

	self.FullRefresh 	= Button.FullRefresh;
	
	self.Mode 			= "bonusaction";
	self.BonusActionId	= Id;
	self.HideEmptyBonusAction = (self.ButtonSave and self.ButtonSave["HideEmptyBonusAction"]) and true or false;
	self.BonusActionSlot = Id + 120;
	self.Texture 		= GetActionTexture(self.BonusActionSlot);-- "Interface/Icons/"..(GetEquipmentSetInfoByName(Name) or "");	--safe provided Name ~= nil
	self.Target			= "target";
	self.Tooltip		= Util.GetLocaleString("BonusActionTooltip")..Id;
	self:ResetAppearance();
	self:DisplayActive();
	Util.AddBonusAction(self);
end
function Button:SetEnvCustomAction(Name)
	local TexCoords;
	self.UpdateTexture 		= Button.UpdateTextureCustomAction;
	self.UpdateChecked 	= Button.UpdateCheckedCustomAction;
	self.UpdateEquipped = Button.Empty;
	self.UpdateCooldown = Button.Empty;
	self.UpdateUsable 	= Button.UpdateUsableCustomAction;
	self.UpdateTextCount = Button.Empty;
	self.UpdateTooltipFunc = Button.UpdateTooltipCustomAction;
	self.UpdateRangeTimer = Button.Empty;
	self.CheckRangeTimer = Button.Empty;
	self.UpdateFlash	= Button.Empty;
	
	self.GetCursor 		= Button.GetCursorCustomAction;

	self.FullRefresh 	= Button.FullRefresh;
	
	self.Mode 			= "customaction";
	self.CustomActionName	= Name;
	self.Texture, TexCoords	= CustomAction.GetTexture(Name);
	self.Target			= "target";
	
	self:ResetAppearance();
	self:DisplayActive(TexCoords);
	Util.AddBonusAction(self);
end
function Button:SetEnvClear()
	self.UpdateTexture 		= Button.Empty;
	self.UpdateChecked 	= Button.UpdateChecked;
	self.UpdateEquipped = Button.Empty;
	self.UpdateCooldown = Button.Empty;
	self.UpdateUsable 	= Button.Empty;
	self.UpdateTextCount = Button.Empty;
	self.UpdateTooltipFunc 	= Button.Empty;
	self.UpdateRangeTimer = Button.Empty;
	self.CheckRangeTimer = Button.Empty;
	self.UpdateFlash	= Button.Empty;

	self.GetCursor 		= Button.Empty;

	self.FullRefresh 	= Button.Empty;
	
	self.Mode			= nil;
	self.HideEmptyBonusAction = nil;

	self:ResetAppearance();
	self:DisplayEmpty();
end

--[[ These functions will update the save data for the button action --]]
function Button:SaveSpell(Id, NameRank, Name, Book)
	self:SaveClear();
	self.ButtonSave["Mode"] 			= "spell";
	self.ButtonSave["SpellId"] 			= Id;
	self.ButtonSave["SpellNameRank"] 	= NameRank;
	self.ButtonSave["SpellName"] 		= Name;
	self.ButtonSave["SpellBook"] 		= Book;
end
function Button:SaveItem(Id, Name, Link)
	self:SaveClear();
	self.ButtonSave["Mode"] 			= "item";
	self.ButtonSave["ItemId"] 			= Id;
	self.ButtonSave["ItemName"] 		= Name;
	self.ButtonSave["ItemLink"] 		= Link;
end
function Button:SaveMacro(Index, Name, Body)
	self:SaveClear();
	self.ButtonSave["Mode"] 			= "macro";
	self.ButtonSave["MacroIndex"] 		= Index;
	self.ButtonSave["MacroName"] 		= Name;
	self.ButtonSave["MacroBody"] 		= Body;
end
function Button:SaveBFMacro(Name, Body, Icon)
	self:SaveClear();
	self.ButtonSave["Mode"] 			= "bfmacro";
	self.ButtonSave["BFMacroLibraryName"] = Name;
	self.ButtonSave["BFMacroName"] 		= Name;
	self.ButtonSave["BFMacroBody"] 		= Body;
	self.ButtonSave["BFMacroIcon"] 		= Icon;
end
function Button:SaveCompanion(Id, Type, Index, Name, SpellName, Texture, Unresolved)
	self:SaveClear();
	self.ButtonSave["Mode"]				= "companion";
	self.ButtonSave["CompanionId"]		= Id;
	self.ButtonSave["CompanionType"]	= Type;
	self.ButtonSave["CompanionIndex"]	= Index;
	self.ButtonSave["CompanionName"]	= Name;
	self.ButtonSave["CompanionSpellName"] = SpellName;
	self.ButtonSave["CompanionTexture"] = Texture;
	self.ButtonSave["CompanionUnresolved"] = Unresolved and true or nil;
end
function Button:SaveEquipmentSet(Id, Name)
	self:SaveClear();
	self.ButtonSave["Mode"]				= "equipmentset";
	self.ButtonSave["EquipmentSetId"]		= Id;
	self.ButtonSave["EquipmentSetName"]	= Name;
end
function Button:SaveBonusAction(Id)
	self:SaveClear();
	self.ButtonSave["Mode"]				= "bonusaction";
	self.ButtonSave["BonusActionId"]	= Id;
	if (self.HideEmptyBonusAction) then
		self.ButtonSave["HideEmptyBonusAction"] = true;
	end
end
function Button:SaveCustomAction(Name)
	self:SaveClear();
	self.ButtonSave["Mode"]				= "customaction";
	self.ButtonSave["CustomActionName"]	= Name;
end
function Button:SaveClear()
	self.ButtonSave["SpellId"] 			= nil;
	self.ButtonSave["SpellNameRank"] 	= nil;
	self.ButtonSave["SpellName"] 		= nil;
	self.ButtonSave["SpellBook"] 		= nil;
	self.ButtonSave["ItemId"] 			= nil;
	self.ButtonSave["ItemName"] 		= nil;
	self.ButtonSave["ItemLink"] 		= nil;
	self.ButtonSave["MacroIndex"] 		= nil;
	self.ButtonSave["MacroName"] 		= nil;
	self.ButtonSave["MacroBody"] 		= nil;
	self.ButtonSave["BFMacroLibraryName"] = nil;
	self.ButtonSave["BFMacroName"] 		= nil;
	self.ButtonSave["BFMacroBody"] 		= nil;
	self.ButtonSave["BFMacroIcon"] 		= nil;
	self.ButtonSave["CompanionId"]		= nil;
	self.ButtonSave["CompanionType"]	= nil;
	self.ButtonSave["CompanionIndex"]	= nil;
	self.ButtonSave["CompanionName"]	= nil;
	self.ButtonSave["CompanionSpellName"] = nil;
	self.ButtonSave["CompanionTexture"] = nil;
	self.ButtonSave["CompanionUnresolved"] = nil;
	self.ButtonSave["EquipmentSetId"]		= nil;
	self.ButtonSave["EquipmentSetName"]	= nil;
	self.ButtonSave["BonusActionId"]	= nil;
	self.ButtonSave["HideEmptyBonusAction"] = nil;
	self.ButtonSave["CustomActionName"]	= nil;
	self.ButtonSave["Mode"] = nil;
end

--[[ Set the buttons attributes (When I get some spare time this could be put in the secure env to allow changing the button during combat) --]]
function Button:SetAttributes(Type, Value)
	--Firstly clear all relevant fields
	self.Widget:SetAttribute("type", nil);
	self.Widget:SetAttribute("spell", nil);
	self.Widget:SetAttribute("item", nil);
	self.Widget:SetAttribute("macro", nil);
	self.Widget:SetAttribute("macrotext", nil);
	self.Widget:SetAttribute("action", nil);
	
	--Now if a valid type is passed in set it
	if (Type == "spell" or Type == "item" or Type == "macro") then
		self.Widget:SetAttribute("type", Type);
		self.Widget:SetAttribute(Type, Value);
	elseif (Type == "bfmacro") then
		self.Widget:SetAttribute("type", "macro");
		self.Widget:SetAttribute("macrotext", Value or "");
		
	elseif (Type == "companion") then
		self.Widget:SetAttribute("type", "spell");
		self.Widget:SetAttribute("spell", Value);
		
	elseif (Type == "equipmentset") then
		self.Widget:SetAttribute("type", "macro");
		self.Widget:SetAttribute("macrotext", "/equipset "..Value);
	elseif (Type == "bonusaction") then
		self.Widget:SetAttribute("type", "action");
		self.Widget:SetAttribute("action", Value + 120);
	elseif (Type == "customaction") then
		CustomAction.SetAttributes(Value, self.Widget);
	end
end





--[[--------------------------------------------------------------------------
	Tidy up the display state for a button (does not include the icon itself)
----------------------------------------------------------------------------]]
function Button:ResetAppearance()
	self.Widget:SetChecked(0);
	
	self.WBorder:Hide();
	
	BF_SafeCooldownFrame_SetTimer(self.WCooldown, 0, 0, 0);
	self.WCooldown:Hide();
	
	self.WIcon:SetAlpha(1);
	self.WIcon:SetVertexColor(1.0, 1.0, 1.0);
	-- Start from a clean full texture; active/missing displays apply the normal
	-- icon crop afterward. Empty buttons hide the icon entirely.
	self.WIcon:SetTexCoord(0, 1, 0, 1);
	self.WNormalTexture:SetVertexColor(1.0, 1.0, 1.0);

	self.WCount:SetText("");
	self.WName:SetText("");
	Util.RemoveMacro(self);
	Util.RemoveSpell(self);
	Util.RemoveItem(self);
	Util.RemoveBonusAction(self);
	self:RemoveFromRangeTimer();
	self:RemoveFromFlash();
	if (self.TooltipEnabled and GetMouseFocus() == self.Widget) then
		Button.OnEnterTooltip(self.Widget);
	end
end





--[[--------------------------------------------------------------------------
	Functions to do a full refresh of the display info for the Button
----------------------------------------------------------------------------]]
function Button:FullRefresh()
	self:UpdateTexture();
	self:UpdateChecked();
	self:UpdateEquipped();
	self:UpdateCooldown();
	self:UpdateUsable();
	self:UpdateTextCount();
	self:UpdateRangeTimer();
	self:UpdateFlash();
	
	self:UpdateTooltip();	

end

function Button:FullRefreshMacro()
	self:TranslateMacro();
	Button.FullRefresh(self);
end





--[[------------------------------------------------------------------------------
	Since macros have to masquerade as potentially several different types this
	function will cache what the macro currently is
--------------------------------------------------------------------------------]]
function Button:TranslateMacro()
	if not self.MacroIndex then return; end
	local Texture = select(2, GetMacroInfo(self.MacroIndex));
	--self.Texture = select(2, GetMacroInfo(self.MacroIndex));
	local Action, Target = SecureCmdOptionParse(self.MacroBody or "");
	self.Target = Target or "target";			--check into if this is the best thing to do or leaving it nil would be better?
	local TargetName = UnitName(self.Target);
	local TargetDead = UnitIsDead(self.Target);
	if (self.Texture ~= Texture or self.MacroAction ~= Action or self.MacroTargetName ~= TargetName or self.MacroTargetDead ~= TargetDead) then
		self.Texture = Texture;
		self.MacroAction = Action;
		self.MacroTargetName = TargetName;
		self.MacroTargetDead = TargetDead;
		local SpellName, SpellRank = GetMacroSpell(self.MacroIndex);
		if (SpellName) then
				local CompanionType, CompanionIndex = Util.LookupCompanion(SpellName);
				local Id, Name, SpellId = BF_SafeGetCompanionInfo(CompanionType, CompanionIndex);
				if (CompanionType and CompanionIndex and SpellId) then
					self.CompanionType = CompanionType;
					self.CompanionIndex = CompanionIndex;
					self.CompanionSpellName = GetSpellInfo(SpellId);
					self.MacroMode = "companion";
				else
					self.SpellNameRank = Util.GetFullSpellName(SpellName, SpellRank);
					self.MacroMode = "spell";
				end
		else
			local ItemName, ItemLink = GetMacroItem(self.MacroIndex);
			if (ItemName) then
				self.ItemId = ItemName; --Util.GetItemId(ItemLink); --basically we can't easily get the id, but for the item function calls below, itemid in the context of a macro should be fine
				self.ItemName = ItemName;
				self.ItemLink = ItemLink;
				self.MacroMode = "item";
			else
				self.MacroMode = "";
			end
		end
		Button.FullRefresh(self);
	end
end





--[[---------------------------------------------------------------------------------
	Texture functions
-----------------------------------------------------------------------------------]]
function Button:UpdateTexture()

end
function Button:UpdateTextureWispSpell()
	if (not self.Texture) then
		self:DisplayMissing();
	elseif (UnitBuff("player", self.SpellName)) then			--NOTE: This works in en-US, hopefully it will be fine for other locales as well??
		self.WIcon:SetTexture("Interface/Icons/Spell_Nature_WispSplode");
	else
		self.WIcon:SetTexture(self.Texture);
	end
end
function Button:UpdateTextureMacro()
	if self.MacroIndex then self.WIcon:SetTexture(self.Texture); end
end
function Button:UpdateTextureBFMacro()
	self.WIcon:SetTexture(self.Texture or "Interface/Icons/INV_Misc_Note_06");
end
function Button:UpdateTextureBonusAction()
	if (GetBonusBarOffset() == 5) then
		local Texture = GetActionTexture(self.BonusActionSlot);
		if (not Texture) then
			if (self.HideEmptyBonusAction) then
				-- v1.71.016: vehicle/control bars should not show a row of faint
				-- numbered placeholder bonus buttons.  Keep the secure button alive,
				-- but make empty slots visually disappear until Blizzard assigns
				-- an action/texture to that bonus slot.
				self.Widget:SetAlpha(0);
				self.Widget:SetNormalTexture("Interface/Buttons/UI-Quickslot2");
				self.WIcon:Hide();
				return;
			end
			self.Widget:SetAlpha(1);
			self.Widget:SetNormalTexture("Interface/Buttons/UI-Quickslot2");
			self.WIcon:SetTexture(Const.ImagesDir.."Bonus"..self.BonusActionId);
			self.WIcon:SetAlpha(0.1);
			self.WIcon:Show();
		else
			self.Widget:SetAlpha(1);
			self.Widget:SetNormalTexture("Interface/Buttons/UI-Quickslot2");
			self.WIcon:SetTexture(Texture);
			self.WIcon:SetAlpha(1);
			self.WIcon:Show();
		end

	else
		if (self.HideEmptyBonusAction) then
			-- v1.71.018: control-bar bonusaction buttons must not draw
			-- placeholder numbers while no vehicle/possess bonus page is active.
			self.Widget:SetAlpha(0);
			-- Keep the normal texture object alive; SetNormalTexture(nil) crashes
			-- WotLK during later usability refreshes on cached WNormalTexture.
			self.Widget:SetNormalTexture("Interface/Buttons/UI-Quickslot2");
			self.WIcon:SetTexture(nil);
			self.WIcon:SetAlpha(0);
			self.WIcon:Hide();
			return;
		end
		self.Widget:SetAlpha(1);
		self.Widget:SetNormalTexture("Interface/Buttons/UI-Quickslot2");
		self.WIcon:SetTexture(Const.ImagesDir.."Bonus"..self.BonusActionId);
		self.WIcon:SetAlpha(1);
		self.WIcon:Show();
	end
end
function Button:UpdateTextureCustomAction()
	self.WIcon:SetTexture(CustomAction.GetTexture(self.CustomActionName));
end

function Button:DisplayActive(TexCoords)
	local Icon = self.WIcon;
	
	Icon:SetTexture(self.Texture);
	self.Widget:SetNormalTexture("Interface/Buttons/UI-Quickslot2");
	if (TexCoords) then
		Icon:SetTexCoord(unpack(TexCoords));
	else
		BF_ApplyDefaultIconCrop(Icon);
	end
	Icon:SetVertexColor(1.0, 1.0, 1.0, 1.0);
	Icon:Show();
	
end
function Button:DisplayMissing()
	local Icon = self.WIcon;

	Icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark");
	self.Widget:SetNormalTexture("Interface\\Buttons\\UI-Quickslot2");
	BF_ApplyDefaultIconCrop(Icon);
	Icon:SetVertexColor(1.0, 1.0, 1.0, 0.5);
	Icon:Show();

end
function Button:DisplayEmpty()
	self.WIcon:Hide();
	self.Widget:SetNormalTexture("Interface/Buttons/UI-Quickslot");
	self.WCooldown:Hide();	
	if (BFUtil and BFUtil.ClearNativeCooldownText) then BFUtil.ClearNativeCooldownText(self); end
end






--[[--------------------------------------------------------------------------
		Checked functions
----------------------------------------------------------------------------]]
function Button:UpdateChecked()
    self.Widget:SetChecked(0);
end
function Button:UpdateCheckedSpell()
    if (IsCurrentSpell(self.SpellNameRank) or IsAutoRepeatSpell(self.SpellNameRank)) then
        self.Widget:SetChecked(1);
    else
		self.Widget:SetChecked(0);
	end
end
function Button:UpdateCheckedItem()
    if (IsCurrentItem(self.ItemId)) then
        self.Widget:SetChecked(1);
    else
		self.Widget:SetChecked(0);
	end
end
function Button:UpdateCheckedMacro()
	if (self.MacroMode == "spell") then
		self:UpdateCheckedSpell();	
	elseif (self.MacroMode == "item") then
		self:UpdateCheckedItem();	
	elseif (self.MacroMode == "companion") then
		self:UpdateCheckedCompanion();	
	else
		self.Widget:SetChecked(0);
	end
end
function Button:UpdateCheckedCompanion()
	if self.Mode == "companion" and self.CompanionUnresolved then
		self.Widget:SetChecked(0);
		return;
	end
	local Id, Name, SpellId, Texture, Active = BF_SafeGetCompanionInfo(self.CompanionType, self.CompanionIndex);
	local SpellName = UnitCastingInfo("player");
	self.Widget:SetChecked(Active or SpellName == self.CompanionSpellName);
end
function Button:UpdateCheckedBonusAction()
	if (GetBonusBarOffset() == 5 and (IsCurrentAction(self.BonusActionSlot) or IsAutoRepeatAction(self.BonusActionSlot))) then
		self.Widget:SetChecked(1);
	else
		self.Widget:SetChecked(0);
	end
end
function Button:UpdateCheckedCustomAction()
	self.Widget:SetChecked(CustomAction.GetChecked(self.CustomActionName));
end





--[[---------------------------------------------------------------------------------------
	Equipped functions
-----------------------------------------------------------------------------------------]]
function Button:UpdateEquipped()

end

function Button:UpdateEquippedItem()
	if (IsEquippedItem(self.ItemId)) then
		self.WBorder:SetVertexColor(0, 1.0, 0, 0.35);
		self.WBorder:Show();
	else
		self.WBorder:Hide();
	end
end
function Button:UpdateEquippedMacro()
	if (self.MacroMode == "item") then
		self:UpdateEquippedItem();
	else
		self.WBorder:Hide();
	end
end
-- In future it may be an idea to do an equip set check although I question the value






--[[-------------------------------------------------------------------------------------------
	Cooldown functions	(great care is needed with the cooldowns...)
---------------------------------------------------------------------------------------------]]
function BF_SafeCooldownFrame_SetTimer(cooldownFrame, start, duration, enable)
	-- WotLK's CooldownFrame_SetTimer errors if any argument is nil.
	-- This can happen while loading profiles/saved bars that contain invalid spells,
	-- items, companions, bonus actions, or buttons from another character.
	if (not cooldownFrame) then
		return;
	end
	start = tonumber(start) or 0;
	duration = tonumber(duration) or 0;
	if (enable == nil) then
		enable = 0;
	end
	CooldownFrame_SetTimer(cooldownFrame, start, duration, enable);
	if (cooldownFrame.ParentButton and BFUtil and BFUtil.NotifyNativeCooldownChanged) then
		BFUtil.NotifyNativeCooldownChanged(cooldownFrame.ParentButton, start, duration, enable);
	end
	if (start == 0 or duration == 0 or enable == 0) then
		cooldownFrame:Hide();
	end
end

function Button:UpdateCooldown()

end
function Button:UpdateCooldownSpell()
	local Start, Duration, Enable;
	if (self.SpellNameRank) then
        if self.Mode == "spell" and self.SpellBook == BOOKTYPE_PET then
            local Index = Util.LookupSpellIndex(self.SpellNameRank, BOOKTYPE_PET);
            if Index then Start, Duration, Enable = GetSpellCooldown(Index, BOOKTYPE_PET); end
        else
            Start, Duration, Enable = GetSpellCooldown(self.SpellNameRank);
        end
	end
	BF_SafeCooldownFrame_SetTimer(self.WCooldown, Start, Duration, Enable);
end
function Button:UpdateCooldownItem()
	local Start, Duration, Enable;
	if (self.ItemId) then
		Start, Duration, Enable = GetItemCooldown(self.ItemId);
	end
	BF_SafeCooldownFrame_SetTimer(self.WCooldown, Start, Duration, Enable);
end
function Button:UpdateCooldownMacro()
	if (self.MacroMode == "spell") then
		self:UpdateCooldownSpell();	
	elseif (self.MacroMode == "item") then
		self:UpdateCooldownItem();	
	elseif (self.MacroMode == "companion") then
		self:UpdateCooldownCompanion();	
	else
		BF_SafeCooldownFrame_SetTimer(self.WCooldown, 0, 0, 0);
	end
end
function Button:UpdateCooldownCompanion()
	local Start, Duration, Enable;
	if (self.CompanionType and self.CompanionIndex) then
		Start, Duration, Enable = BF_SafeGetCompanionCooldown(self.CompanionType, self.CompanionIndex);
	end
	BF_SafeCooldownFrame_SetTimer(self.WCooldown, Start, Duration, Enable);
end
function Button:UpdateCooldownBonusAction()
	if (GetBonusBarOffset() == 5 and self.BonusActionSlot) then
		local Start, Duration, Enable = GetActionCooldown(self.BonusActionSlot);
		BF_SafeCooldownFrame_SetTimer(self.WCooldown, Start, Duration, Enable);
	else
		BF_SafeCooldownFrame_SetTimer(self.WCooldown, 0, 0, 0);
	end
end




--[[-------------------------------------------------------------------------------------
	Usable Functions
---------------------------------------------------------------------------------------]]
function Button:UpdateUsable()

end
function Button:UpdateUsableSpell()
	local IsUsable, NotEnoughMana = IsUsableSpell(self.SpellNameRank);
	if (IsUsable) then
		self.WIcon:SetVertexColor(1.0, 1.0, 1.0);
		self.WNormalTexture:SetVertexColor(1.0, 1.0, 1.0);
	elseif (NotEnoughMana) then
		self.WIcon:SetVertexColor(0.5, 0.5, 1.0);
		self.WNormalTexture:SetVertexColor(0.5, 0.5, 1.0);
	else
		self.WIcon:SetVertexColor(0.4, 0.4, 0.4);
		self.WNormalTexture:SetVertexColor(1.0, 1.0, 1.0);
	end
end
function Button:UpdateUsableItem()
	local IsUsable, NotEnoughMana = IsUsableItem(self.ItemId);
	if (IsUsable) then
		self.WIcon:SetVertexColor(1.0, 1.0, 1.0);
		self.WNormalTexture:SetVertexColor(1.0, 1.0, 1.0);
	elseif (NotEnoughMana) then
		self.WIcon:SetVertexColor(0.5, 0.5, 1.0);
		self.WNormalTexture:SetVertexColor(0.5, 0.5, 1.0);
	else
		self.WIcon:SetVertexColor(0.4, 0.4, 0.4);
		self.WNormalTexture:SetVertexColor(1.0, 1.0, 1.0);
	end
end
function Button:UpdateUsableMacro()
	if (self.MacroMode == "spell") then
		self:UpdateUsableSpell();
	elseif (self.MacroMode == "item") then
		self:UpdateUsableItem();	
	elseif (self.MacroMode == "companion") then
		self:UpdateUsableCompanion();
	else
		self.WIcon:SetVertexColor(1.0, 1.0, 1.0);
		self.WNormalTexture:SetVertexColor(1.0, 1.0, 1.0);
	end
end
function Button:UpdateUsableBFMacro()
	self.WIcon:SetVertexColor(1.0, 1.0, 1.0);
	self.WNormalTexture:SetVertexColor(1.0, 1.0, 1.0);
end
function Button:UpdateUsableCompanion()
	local IsUsable = true;
	local NotEnoughMana = false;

	if (self.CompanionUnresolved) then
		IsUsable = false;
	elseif (self.CompanionType == "MOUNT") then
		if (IsIndoors and IsIndoors()) then
			IsUsable = false;
		else
			local FlyingMount = BF_IsProbablyFlyingMountName(self.CompanionName, self.CompanionSpellName);
			local ActionSlot = BF_FindMatchingCompanionActionSlot(self.CompanionType, self.CompanionIndex, self.CompanionName, self.CompanionSpellName);
			local ActionUsable, ActionNotEnoughMana = BF_SafeIsUsableAction(ActionSlot);
			if (ActionUsable ~= nil) then
				IsUsable = ActionUsable;
				NotEnoughMana = ActionNotEnoughMana;
			else
				-- Spell usability catches some mount restrictions on WotLK clients,
				-- but older companion spell paths are inconsistent. Trust it when it
				-- says a spell is usable, and combine false results with the flying
				-- mount/no-fly-area heuristic to avoid greying every mount by mistake.
				local SpellUsable, SpellNotEnoughMana = BF_SafeIsUsableSpell(self.CompanionSpellName or self.CompanionName);
				if (SpellUsable == true) then
					IsUsable = true;
					NotEnoughMana = SpellNotEnoughMana;
				elseif (FlyingMount and not BF_SafeIsFlyableArea()) then
					IsUsable = false;
				elseif (FlyingMount and SpellUsable == false) then
					IsUsable = false;
				else
					IsUsable = true;
					NotEnoughMana = SpellNotEnoughMana;
				end
			end
		end
	end

	if (IsUsable) then
		self.WIcon:SetVertexColor(1.0, 1.0, 1.0);
		self.WNormalTexture:SetVertexColor(1.0, 1.0, 1.0);
	elseif (NotEnoughMana) then
		self.WIcon:SetVertexColor(0.5, 0.5, 1.0);
		self.WNormalTexture:SetVertexColor(0.5, 0.5, 1.0);
	else
		self.WIcon:SetVertexColor(0.4, 0.4, 0.4);
		self.WNormalTexture:SetVertexColor(1.0, 1.0, 1.0);
	end
end
local function BF_SafeButtonVertexColor(texture, r, g, b, a)
	if (texture and texture.SetVertexColor) then
		pcall(texture.SetVertexColor, texture, r, g, b, a);
	end
end
function Button:UpdateUsableBonusAction()
	
	local IsUsable, NotEnoughMana = IsUsableAction(self.BonusActionSlot or 0);
	local BonusOffset = (GetBonusBarOffset and GetBonusBarOffset()) or 0;
	if (IsUsable or BonusOffset ~= 5) then
		BF_SafeButtonVertexColor(self.WIcon, 1.0, 1.0, 1.0);
		BF_SafeButtonVertexColor(self.WNormalTexture, 1.0, 1.0, 1.0);
	elseif (NotEnoughMana) then
		BF_SafeButtonVertexColor(self.WIcon, 0.5, 0.5, 1.0);
		BF_SafeButtonVertexColor(self.WNormalTexture, 0.5, 0.5, 1.0);
	else
		BF_SafeButtonVertexColor(self.WIcon, 0.4, 0.4, 0.4);
		BF_SafeButtonVertexColor(self.WNormalTexture, 1.0, 1.0, 1.0);
	end
end
function Button:UpdateUsableCustomAction()
	local IsUsable, NotEnoughMana = CustomAction.IsUsable(self.CustomActionName);
	if (IsUsable) then
		self.WIcon:SetVertexColor(1.0, 1.0, 1.0);
		self.WNormalTexture:SetVertexColor(1.0, 1.0, 1.0);
	elseif (NotEnoughMana) then
		self.WIcon:SetVertexColor(0.5, 0.5, 1.0);
		self.WNormalTexture:SetVertexColor(0.5, 0.5, 1.0);
	else
		self.WIcon:SetVertexColor(0.4, 0.4, 0.4);
		self.WNormalTexture:SetVertexColor(1.0, 1.0, 1.0);
	end
end



--[[----------------------------------------------------------------------------
	Text functions
------------------------------------------------------------------------------]]
function Button:UpdateTextCount()

end
function Button:UpdateTextCountSpell()
	self.WCount:SetText(GetSpellCount(self.SpellNameRank));
end
function Button:UpdateTextCountItem()
	local ItemCount = GetItemCount(self.ItemId);
	if (IsConsumableItem(self.ItemId) or ItemCount > 1) then
		self.WCount:SetText(ItemCount);
	else
		self.WCount:SetText("");
	end
end
function Button:UpdateTextCountBonusAction()
	if (GetBonusBarOffset() == 5 and (IsConsumableAction(self.BonusActionSlot) or IsStackableAction(self.BonusActionSlot))) then
		self.WCount:SetText(GetActionCount(self.BonusActionSlot));
	else
		self.WCount:SetText("");
	end
end






function Button:UpdateTooltip()

end

function Button:UpdateTooltipFunc()

end

local function SavedActionTooltip(Category, Name, Fallback, Status, Id)
	if not Util.ShouldShowMissingTooltip(Category) then
		GameTooltip:Hide();
		return;
	end
	local Title = type(Name) == "string" and Name ~= "" and Name or Fallback;
	GameTooltip:SetText(Title, 1, 1, 1, 1, true);
	GameTooltip:AddLine(Title == Fallback and Status or Fallback.." - "..Status, 1, .82, 0, true);
	if tonumber(Id) then GameTooltip:AddLine("ID "..Id, .7, .7, .7); end
	GameTooltip:Show();
end

function Button:UpdateTooltipSpell()
	self = self.ParentButton or self;	--This is a sneaky cheat incase the widget was used to get here...
	local Index, BookType = Util.LookupSpellIndex(self.SpellNameRank, self.SpellBook);

	if (Index) then
		GameTooltip:SetSpell(Index, BookType);
	else
		local Category = self.SpellBook == BOOKTYPE_PET and "petAbilities" or "spells";
		local Fallback = self.SpellBook == BOOKTYPE_PET and "Saved pet ability" or "Saved spell";
		local Status = self.SpellBook == BOOKTYPE_PET and "Unavailable on the current pet" or "Unavailable on this character";
		local Name = self.SpellNameRank or self.SpellName;
		if type(Name) == "string" then Name = string.gsub(Name, "%(%s*%)$", ""); end
		SavedActionTooltip(Category, Name, Fallback, Status, self.SpellId);
	end
end
function Button:UpdateTooltipItem()
	self = self.ParentButton or self;	--This is a sneaky cheat incase the widget was used to get here...
	local EquippedSlot = Util.LookupItemIdEquippedSlot(self.ItemId);
	if (EquippedSlot ~= nil) then
		GameTooltip:SetInventoryItem("player", EquippedSlot);
	else
		local Bag, BagSlot = Util.LookupItemIdBagSlot(self.ItemId);
		if (Bag ~= nil) then
			GameTooltip:SetBagItem(Bag, BagSlot);
		elseif self.ItemLink and GetItemInfo(self.ItemLink) then
			GameTooltip_SetDefaultAnchor(GameTooltip, self.Widget);
			GameTooltip:SetHyperlink(self.ItemLink);
		else
			local Name, Link = GetItemInfo(self.ItemId or self.ItemName or 0);
			if Link then
				GameTooltip_SetDefaultAnchor(GameTooltip, self.Widget);
				GameTooltip:SetHyperlink(Link);
			else
				local LinkedName = type(self.ItemLink) == "string" and string.match(self.ItemLink, "|h%[([^%]]+)%]|h");
				SavedActionTooltip("items", self.ItemName or Name or LinkedName, "Saved item", "Item details are unavailable", self.ItemId);
			end
		end
	end
end
function Button:UpdateTooltipMacro()
	self = self.ParentButton or self;	--This is a sneaky cheat incase the widget was used to get here...

	if not self.MacroIndex then
		SavedActionTooltip("macros", self.MacroName, "Saved Blizzard macro", "Unavailable on this character");
		return;
	end
	if (self.MacroMode == "spell") then
		local Index, BookType = Util.LookupSpellIndex(self.SpellNameRank);
		if (Index) then
			GameTooltip:SetSpell(Index, BookType);
			return;
		end
	elseif (self.MacroMode == "item") then
		local EquippedSlot = Util.LookupItemNameEquippedSlot(self.ItemId);
		if (EquippedSlot ~= nil) then
			GameTooltip:SetInventoryItem("player", EquippedSlot);
			return;
		else
			local Bag, BagSlot = Util.LookupItemNameBagSlot(self.ItemId);
			if (Bag ~= nil) then
				GameTooltip:SetBagItem(Bag, BagSlot);
				return;
			elseif self.ItemLink and GetItemInfo(self.ItemLink) then
				GameTooltip_SetDefaultAnchor(GameTooltip, self.Widget);		--It appears that the sethyperlink (specifically this one) requires that the anchor be constantly refreshed!?
				GameTooltip:SetHyperlink(self.ItemLink);
				return;
			end
		end
	elseif (self.MacroMode == "companion") then
		local Id, Name, SpellId = BF_SafeGetCompanionInfo(self.CompanionType, self.CompanionIndex);
		if (SpellId) then
			GameTooltip:SetHyperlink("spell:"..SpellId);
			return;
		end
	end
	GameTooltip:SetText(self.MacroName or "Blizzard macro", 1, 1, 1, 1, true);
	GameTooltip:Show();
end
function Button:UpdateTooltipBFMacro()
	self = self.ParentButton or self;
	GameTooltip_SetDefaultAnchor(GameTooltip, self.Widget);
	if not self.BFMacroBody or self.BFMacroBody == "" then
		local Entry = Util.GetBFMacro and Util.GetBFMacro(self.BFMacroName);
		if not Entry then
			SavedActionTooltip("macros", self.BFMacroName, "Saved ButtonForge macro", "Macro entry is unavailable");
			return;
		end
	end
	GameTooltip:SetText(self.BFMacroName or "ButtonForge Macro", 1, 0.82, 0, 1, 1);
	GameTooltip:AddLine("ButtonForge macro library entry", 0.7, 1, 0.2);
	local body = tostring(self.BFMacroBody or "");
	if string.len(body) > 0 then
		local preview = body;
		if string.len(preview) > 360 then preview = string.sub(preview, 1, 360).."..."; end
		GameTooltip:AddLine(preview, 0.85, 0.85, 0.85, true);
	end
	GameTooltip:Show();
end
function Button:UpdateTooltipCompanion()
	self = self.ParentButton or self;	--This is a sneaky cheat incase the widget was used to get here...

	local SpellId;
	if not self.CompanionUnresolved then
		local _, _, LiveSpellId = BF_SafeGetCompanionInfo(self.CompanionType, self.CompanionIndex);
		SpellId = LiveSpellId;
	end
	GameTooltip_SetDefaultAnchor(GameTooltip, self.Widget);
	if SpellId then
		GameTooltip:SetHyperlink("spell:"..SpellId);
	else
		local Category = self.CompanionType == "MOUNT" and "mounts" or "companions";
		local Fallback = self.CompanionType == "MOUNT" and "Saved mount" or "Saved companion";
		SavedActionTooltip(Category, self.CompanionName or self.CompanionSpellName, Fallback, "Unavailable on this character", self.CompanionId);
	end
end
function Button:UpdateTooltipEquipmentSet()
	self = self.ParentButton or self;	--This is a sneaky cheat incase the widget was used to get here...

	if self.Texture then
		GameTooltip:SetEquipmentSet(self.EquipmentSetName);
	else
		SavedActionTooltip("equipmentSets", self.EquipmentSetName, "Saved equipment set", "Unavailable on this character", self.EquipmentSetId);
	end
end
function Button:UpdateTooltipBonusAction()
	self = self.ParentButton or self;	--This is a sneaky cheat incase the widget was used to get here...

	if (GetBonusBarOffset() == 5) then
		GameTooltip:SetAction(self.BonusActionSlot);
	else
		GameTooltip:SetText(self.Tooltip, nil, nil, nil, nil, 1);
	end
end
function Button:UpdateTooltipCustomAction()
	self = self.ParentButton or self;	--This is a sneaky cheat incase the widget was used to get here...

	CustomAction.UpdateTooltip(self.CustomActionName);
end




--[[---------------------------------------------------------------------
	Cursor functions
-----------------------------------------------------------------------]]
function Button:GetCursor()

end
function Button:GetCursorSpell()
	return self.Mode, self.SpellNameRank, self.SpellBook;
end
function Button:GetCursorItem()
	return self.Mode, self.ItemId, nil;
end
function Button:GetCursorMacro()
	if not self.MacroIndex then return; end
	return self.Mode, self.MacroIndex, nil;
end
function Button:GetCursorBFMacro()
	return "bfmacro", self.BFMacroLibraryName or self.BFMacroName, nil;
end
function Button:GetCursorCompanion()
	if (self.CompanionUnresolved) then
		return nil, nil, nil;
	end
	return self.Mode, self.CompanionIndex, self.CompanionType;
end
function Button:GetCursorEquipmentSet()
	if not self.Texture then return; end
	return self.Mode, self.EquipmentSetName, nil;
end
function Button:GetCursorBonusAction()
	return self.Mode, self.BonusActionId, nil;
end
function Button:GetCursorCustomAction()
	return self.Mode, self.CustomActionName, nil;
end




--[[------------------------------------------------------------------------
		Flash functions
--------------------------------------------------------------------------]]
function Button:UpdateFlash()

end
function Button:UpdateFlashSpell()
	if ((IsAttackSpell(self.SpellNameRank) and IsCurrentSpell(self.SpellNameRank)) or IsAutoRepeatSpell(self.SpellNameRank)) then
		if (not self.FlashOn) then
			self:AddToFlash();
		end
	elseif (self.FlashOn) then
		self:RemoveFromFlash();
	end
end
function Button:UpdateFlashMacro()
	if (self.MacroMode == "spell") then
		self:UpdateFlashSpell();
	elseif (self.FlashOn) then
		self:RemoveFromFlash();
	end
end
function Button:UpdateFlashBonusAction()
	if (GetBonusBarOffset() == 5 and ((IsAttackAction(self.BonusActionSlot) and IsCurrentAction(self.BonusActionSlot)) or IsAutoRepeatAction(self.BonusActionSlot))) then
		if (not self.FlashOn) then
			self:AddToFlash();
		end
	elseif (self.FlashOn) then
		self:RemoveFromFlash();
	end
end
function Button:AddToFlash()
	Util.AddToFlash(self);
	self.FlashOn = true;
end
function Button:RemoveFromFlash()
	Util.RemoveFromFlash(self);
	self.FlashOn = false;
	self.WFlashTexture:Hide();
end

function Button:FlashShow()
	self.WFlashTexture:Show();
end

function Button:FlashHide()
	self.WFlashTexture:Hide();
end





--[[------------------------------------------------------------------------
		Range Timer functions
--------------------------------------------------------------------------]]
function Button:UpdateRangeTimer()
	
end
function Button:UpdateRangeTimerSpell()
	if (IsSpellInRange(self.SpellNameRank, self.Target)) then
		if (not self.RangeTimerOn) then
			self:AddToRangeTimer();
		end
	elseif (self.RangeTimerOn) then
		self:RemoveFromRangeTimer();
	end
end
function Button:UpdateRangeTimerItem()
	if (IsItemInRange(self.ItemId, self.Target)) then
		if (not self.RangeTimerOn) then
			self:AddToRangeTimer();
		end
	elseif (self.RangeTimerOn) then
		self:RemoveFromRangeTimer();
	end
end
function Button:UpdateRangeTimerMacro()
	if (self.MacroMode == "spell") then
		self:UpdateRangeTimerSpell();
	elseif (self.MacroMode == "item") then
		self:UpdateRangeTimerItem();
	elseif (self.RangeTimerOn) then
		self:RemoveFromRangeTimer();
	end
end
function Button:UpdateRangeTimerBonusAction()
	if (GetBonusBarOffset() == 5 and IsActionInRange(self.BonusActionSlot)) then
		if (not self.RangeTimerOn) then
			self:AddToRangeTimer();
		end
	elseif (self.RangeTimerOn) then
		self:RemoveFromRangeTimer();
	end
end

function Button:AddToRangeTimer()
	Util.AddToRangeTimer(self);
	self.RangeTimerOn = true;
	if (self.WHotKey:GetText() == RANGE_INDICATOR) then
		self.WHotKey:Show();
	end
	self:CheckRangeTimer();
end
function Button:RemoveFromRangeTimer()
	Util.RemoveFromRangeTimer(self);
	self.RangeTimerOn = false;
	if (self.WHotKey:GetText() == RANGE_INDICATOR) then
		self.WHotKey:Hide();
	else
		self.WHotKey:SetVertexColor(0.6, 0.6, 0.6);
	end
end

function Button:CheckRangeTimerSpell()
	if (IsSpellInRange(self.SpellNameRank, self.Target) == 1) then
		self.WHotKey:SetVertexColor(0.6, 0.6, 0.6);
	else
		self.WHotKey:SetVertexColor(1.0, 0.1, 0.1);
	end
end
function Button:CheckRangeTimerItem()
	if (IsItemInRange(self.ItemId, self.Target) == 1) then
		self.WHotKey:SetVertexColor(0.6, 0.6, 0.6);
	else
		self.WHotKey:SetVertexColor(1.0, 0.1, 0.1);
	end
end
function Button:CheckRangeTimerMacro()
	if (self.MacroMode == "spell") then
		self:CheckRangeTimerSpell();
	elseif (self.MacroMode == "item") then
		self:CheckRangeTimerItem();
	else
		self:RemoveFromRangeTimer();
	end
end
function Button:CheckRangeTimerBonusAction()
	if (IsActionInRange(self.BonusActionSlot) == 1) then
		self.WHotKey:SetVertexColor(0.6, 0.6, 0.6);
	else
		self.WHotKey:SetVertexColor(1.0, 0.1, 0.1);
	end
end




--[[--------------------------------------------------------------------------

----------------------------------------------------------------------------]]


--[[
		Make sure the Macro is up to date
--]]
function Button:RefreshMacro()
	if (InCombatLockdown()) then
		return;
	end
	
	if self.Mode ~= "macro" then return; end
	self:SetCommandExplicitMacro(self.ButtonSave.MacroIndex, self.MacroName, self.MacroBody);
	self:FullRefresh();
end


--[[
		
--]]
function Button:PromoteSpell()
	if (InCombatLockdown()) then
		return;
	end
	
	if self.Mode == "spell" and self.SpellName and self.SpellNameRank then
		local Name, Rank = GetSpellInfo(self.SpellName);		--This will actually retrieve for the highest rank of the spell
		if (Name) then
			if (Util.LookupNewSpellIndex(Name.."("..Rank..")")) then
				if (strfind(Rank, Util.GetLocaleString("SpellRank"), 1, true) and strfind(self.SpellNameRank, Util.GetLocaleString("SpellRank"), 1, true)) then
					if (Name.."("..Rank..")" ~= self.SpellNameRank) then
						self:SetCommandSpell(Util.LookupNewSpellIndex(Name.."("..Rank..")"));	--It is important to note that to get here we have a valid spell
						self:FullRefresh();
					end
				end
			end
		end
	end
end
function Button:RefreshSpell()
	if self.Mode ~= "spell" then return; end
	local Texture = GetAssignedSpellTexture(self.SpellId, self.SpellNameRank, self.SpellBook);
	if Texture == self.Texture then
		self:UpdateTooltip();
		return;
	end
	self:SetEnvSpell(self.SpellId, self.SpellNameRank, self.SpellName, self.SpellBook);
	self:FullRefresh();
end

function Button:RefreshCompanion()
	if (InCombatLockdown()) then
		return;
	end
	if (self.Mode == "companion") then
	local Type, Index = BF_LookupCompanion(self.CompanionName);

	if Type and Index and (not self.CompanionType or Type == self.CompanionType) then
			if (Index ~= self.CompanionIndex or Type ~= self.CompanionType or self.CompanionUnresolved) then
			if self:SetCommandExplicitCompanion(self.CompanionId, Type, Index, self.CompanionName, self.CompanionSpellName, self.Texture) then
					self:FullRefresh();
				end
			end
	elseif not self.CompanionUnresolved then
			-- Keep the unresolved profile entry. Do not clear it.
			self.CompanionUnresolved = true;
			self:SetAttributes(nil, nil);
			self:SaveCompanion(self.CompanionId, self.CompanionType, self.CompanionIndex, self.CompanionName, self.CompanionSpellName, self.Texture, true);
			self:DisplayMissing();
		self:UpdateTooltip();
		end
	end
end

function Button:RefreshEquipmentSet()
	if (InCombatLockdown()) then
		return;
	end
	if self.Mode ~= "equipmentset" then return; end
	self:SetCommandExplicitEquipmentSet(self.EquipmentSetId, self.EquipmentSetName);
	self:FullRefresh();
end


--[[
--			Empty functions
--																]]
function Button:Empty()

end
