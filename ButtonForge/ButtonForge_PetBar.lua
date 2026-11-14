-- Owned BF pet controls: native compatibility slots plus spellbook expansion.
-- Protected actions execute only through secure hardware-click attributes.
local Util=BFUtil;local N=Util.BlizzardFrames;local S=Util.SystemBars;
local R=Util.SystemOrder;
local P={Book={},ByKey={},Slots={},Tokens={},Dirty=true};Util.PetBar=P;
local Events=CreateFrame("Frame");local RangeFrame=CreateFrame("Frame");local Pending=false;
local Commands={
    {"petattack","PET_ACTION_ATTACK","/petattack","PET_ATTACK_TEXTURE"},
    {"petfollow","PET_ACTION_FOLLOW","/petfollow","PET_FOLLOW_TEXTURE"},
    {"petstay","PET_ACTION_WAIT","/petstay","PET_WAIT_TEXTURE"},
    {"petaggressive","PET_MODE_AGGRESSIVE","/petaggressive","PET_AGGRESSIVE_TEXTURE"},
    {"petdefensive","PET_MODE_DEFENSIVE","/petdefensive","PET_DEFENSIVE_TEXTURE"},
    {"petpassive","PET_MODE_PASSIVE","/petpassive","PET_PASSIVE_TEXTURE"},
};
P.Commands=Commands;
local function Full(Name,Rank) return Name and (Rank and Rank~="" and Name.."("..Rank..")" or Name) or nil;end
local function BookName(Index)
    if Util.GetPetSpellName then return Util.GetPetSpellName(Index);end
    if GetSpellName then return GetSpellName(Index,BOOKTYPE_PET or "pet");end
end
local function ID(Index)
    if not GetSpellLink then return;end
    local Link=GetSpellLink(Index,BOOKTYPE_PET or "pet");return type(Link)=="string" and tonumber(string.match(Link,"spell:(%d+)")) or nil;
end
function P.Scan()
    local Book,ByKey,ByFull,ByName={}, {}, {}, {};
    local Limit=tonumber(HasPetSpells and HasPetSpells()) or 1024;Limit=math.max(0,math.min(1024,Limit));
    for Index=1,Limit do
        local Name,Rank=BookName(Index);if not Name then break;end
        local SpellID=ID(Index);local Key=SpellID and "spell:"..SpellID or "spell:"..Full(Name,Rank);
        local E={Key=Key,ID=SpellID,Name=Name,Rank=Rank,NameRank=Full(Name,Rank),Index=Index,
            Texture=GetSpellTexture and GetSpellTexture(Index,BOOKTYPE_PET or "pet"),Passive=IsPassiveSpell and IsPassiveSpell(Index,BOOKTYPE_PET or "pet") and true or false};
        Book[#Book+1]=E;ByKey[Key]=E;ByFull[E.NameRank]=E;
        if ByName[Name]==nil then ByName[Name]=E;else ByName[Name]=false;end
    end
    local Slots,Tokens,OnBar={}, {}, {};
    if GetPetActionInfo then
        for Slot=1,(NUM_PET_ACTION_SLOTS or 10) do
            local Name,Rank,Texture,Token,Active,Allowed,Enabled=GetPetActionInfo(Slot);
            local E={Slot=Slot,Name=Name,Rank=Rank,Texture=Token and _G[Texture] or Texture,Token=Token,Active=Active,AutoAllowed=Allowed,AutoEnabled=Enabled};
            if Name then
                if Token then Tokens[Name]=E;
                else local Spell=ByFull[Full(Name,Rank)] or ByName[Name];if Spell then E.SpellKey=Spell.Key;OnBar[Spell.Key]=true;end end
            end
            Slots[Slot]=E;
        end
    end
    local Signature={};for _,E in ipairs(Book) do Signature[#Signature+1]=E.Key..":"..E.Index;end
    for i,E in ipairs(Slots) do Signature[#Signature+1]=i..":"..(E.Name or "")..":"..(E.Rank or "");end
    P.Signature=table.concat(Signature,"|");
    P.Book,P.ByKey,P.ByFull,P.ByName,P.Slots,P.Tokens,P.OnBar=Book,ByKey,ByFull,ByName,Slots,Tokens,OnBar;P.Dirty=false;
end
local function Pins()
    local Settings=N.GetSettings();if type(Settings.PetPinned)~="table" then Settings.PetPinned={};end;return Settings.PetPinned;
end
function P.Pin(IndexOrKey)
    if P.Dirty then P.Scan();end
    local E=type(IndexOrKey)=="number" and P.Book[IndexOrKey] or P.ByKey[IndexOrKey];
    if not E or E.Passive then return false;end
    local Saved=Pins();for _,Pin in ipairs(Saved) do if type(Pin)=="table" and Pin.Key==E.Key then return true;end end
    Saved[#Saved+1]={Key=E.Key,ID=E.ID,Name=E.Name,Rank=E.Rank,NameRank=E.NameRank,Texture=E.Texture};N.Queue();return true;
end
function P.Unpin(Key)
    local Saved=Pins();for i=#Saved,1,-1 do if type(Saved[i])=="table" and Saved[i].Key==Key then table.remove(Saved,i);end end;N.Queue();
end
function P.MovePin(Key,Delta)
    local Saved=Pins();for i,Pin in ipairs(Saved) do if type(Pin)=="table" and Pin.Key==Key then
        local To=math.max(1,math.min(#Saved,i+Delta));Saved[i],Saved[To]=Saved[To],Saved[i];N.Queue();return;
    end end
end
function P.ClearPins()
    if InCombatLockdown() then return false;end
    local T=N.GetSettings();T.PetPinsUndo=Pins();T.PetPinned={};N.Queue();return true;
end
function P.UndoClearPins()
    if InCombatLockdown() then return false;end
    local T=N.GetSettings();if type(T.PetPinsUndo)~="table" then return false;end
    local Current=Pins();T.PetPinned=T.PetPinsUndo;T.PetPinsUndo=Current;N.Queue();return true;
end
function P.Entries(C)
    local Entries,Seen={},{};
    if C.PetLayout~="Spellbook" then for Slot=1,(NUM_PET_ACTION_SLOTS or 10) do Entries[#Entries+1]={Kind="slot",Key="slot:"..Slot,Slot=Slot};end
    else for _,Cmd in ipairs(Commands) do Entries[#Entries+1]={Kind="command",Key="command:"..Cmd[1],Command=Cmd,Name=_G[Cmd[2]] or Cmd[1]};end end
    if C.PetLayout~="Native" then
        if C.PetLayout=="Hybrid" then for _,Pin in ipairs(Pins()) do if type(Pin)=="table" and type(Pin.Key)=="string" and not Seen[Pin.Key] then
            Entries[#Entries+1]={Kind="spell",Key=Pin.Key,Saved=P.ByKey[Pin.Key] or Pin};Seen[Pin.Key]=true;
        end end end
        for _,E in ipairs(P.Book) do
            if not Seen[E.Key] and (not E.Passive or C.ShowPassive) and (C.PetLayout=="Spellbook" or not P.OnBar[E.Key]) then
                Entries[#Entries+1]={Kind="spell",Key=E.Key,Saved=E};Seen[E.Key]=true;
            end
        end
        for _,Pin in ipairs(Pins()) do if type(Pin)=="table" and type(Pin.Key)=="string" and not Seen[Pin.Key] then
            local E=P.ByKey[Pin.Key] or Pin;
            if C.PetLayout=="Spellbook" or not P.OnBar[Pin.Key] then Entries[#Entries+1]={Kind="spell",Key=Pin.Key,Saved=E};Seen[Pin.Key]=true;end
        end end
    end
    return Entries;
end
local function Current(Entry)
    if Entry.Kind=="slot" then return P.Slots[Entry.Slot];
    elseif Entry.Kind=="command" then return P.Tokens[Entry.Command[2]];
    else return P.ByKey[Entry.Key];end
end
local function PetKey(C,E)
    return C.Keys[E.Key] or (E.Kind=="slot" and GetBindingKey("BONUSACTIONBUTTON"..E.Slot));
end
local function PetTooltip(Self)
    local E=Self.PetEntry;local Live=Current(E);
    if E.Kind=="spell" and not Live and not Util.ShouldShowMissingTooltip("petAbilities") then return;end
    GameTooltip:SetOwner(Self,"ANCHOR_RIGHT");
    -- Native command slots report tokens. SetPetAction is for actual abilities.
    local Token=E.Kind=="command" and E.Command[2] or Live and Live.Token and Live.Name;
    if Token then
        local Title=_G[Token] or E.Name or Token;
        local Key=PetKey(S.Config(Self.BFBar),E);
        if Key and Key~="" then Title=Title.." ("..GetBindingText(Key,"KEY_")..")";end
        GameTooltip:SetText(Title,1,1,1);
        local Subtext=Live and Live.Rank; -- GetPetActionInfo returns command help in this field.
        if Subtext and Subtext~="" then GameTooltip:AddLine(Subtext,.5,.5,.5,true);end
    elseif E.Kind=="slot" and Live and Live.Name and GameTooltip.SetPetAction then GameTooltip:SetPetAction(E.Slot);
    elseif E.Kind=="spell" and Live and GameTooltip.SetSpell then GameTooltip:SetSpell(Live.Index,BOOKTYPE_PET or "pet");
    else GameTooltip:SetText(Self.Label or "Empty pet slot");end
    if E.Kind=="spell" and not Live then GameTooltip:AddLine("Saved pet ability: unavailable on the current pet.",1,.5,.2,true);end
    if Live and (Live.AutoAllowed or (GetSpellAutocast and Live.Index and GetSpellAutocast(Live.Index,BOOKTYPE_PET or "pet"))) then
        GameTooltip:AddLine("Right-click toggles autocast.",.5,1,.5,true);
    end
    GameTooltip:Show();
end
local function Pickup(Self)
    if InCombatLockdown() then return;end
    local C=N.GetBarConfig("Pet");if C.ButtonsLocked and not (IsModifiedClick and IsModifiedClick("PICKUPACTION")) then return;end
    local E=Self.PetEntry;
    local Live=Current(E);local Spell=E.Kind=="spell" and Live or Live and Live.SpellKey and P.ByKey[Live.SpellKey];
    if IsAltKeyDown and IsAltKeyDown() then
        if E.Kind=="slot" then PickupPetAction(E.Slot);elseif Spell then PickupSpell(Spell.Index,BOOKTYPE_PET or "pet");
        elseif E.Kind=="command" and BFCustomAction then BFCustomAction.SetCursor(E.Command[1]);end;P.Queue(true);return;
    end
    local Command=E.Kind=="command" and E.Command[1];
    if E.Kind=="slot" and Live and Live.Token then for _,Cmd in ipairs(Commands) do if Cmd[2]==Live.Name then Command=Cmd[1];break;end end end
    if Spell then R.Start(Self,"spell",Spell.Index,BOOKTYPE_PET or "pet",Spell.Texture);
    elseif Command then R.Start(Self,"customaction",Command,nil,_G[(E.Command or {})[4]] or Live and Live.Texture);
    else R.Start(Self);end
end
local function Receive(Self)
    if InCombatLockdown() then return;end
    local C=N.GetBarConfig("Pet");if C.ButtonsLocked and not (IsModifiedClick and IsModifiedClick("PICKUPACTION")) then return;end
    if R.Active then R.Drop(Self);return;end
    if Self.PetEntry.Kind=="slot" then PickupPetAction(Self.PetEntry.Slot);P.Queue(true);return;end
    local Kind,Data,Book=Util.GetDraggedAction();
    local Live=Kind=="spell" and Book==(BOOKTYPE_PET or "pet") and P.Book[Data];
    if Live and R.Move(Self.BFBar,Live.Key,Self.OrderKey,R.AfterButton(Self)) then
        if Util.RestorePetActionSource then Util.RestorePetActionSource();end;ClearCursor();BFUILib.StopDraggingIcon();
    end
end
local function Attributes(W,E)
    for _,Key in ipairs({"type","type1","type2","spell","spell1","spell2","action","macrotext","macrotext1","macrotext2"}) do W:SetAttribute(Key,nil);end
    local Live=Current(E);
    if E.Kind=="slot" then
        W:SetAttribute("type1","pet");W:SetAttribute("action",E.Slot);
        if Live and Live.Name and not Live.Token and Live.AutoAllowed then W:SetAttribute("type2","macro");W:SetAttribute("macrotext2","/petautocasttoggle "..Full(Live.Name,Live.Rank));end
    elseif E.Kind=="command" then W:SetAttribute("type1","macro");W:SetAttribute("macrotext1",E.Command[3]);
    elseif Live and not Live.Passive then
        -- Match the existing BF pet-spell casting path. IDs identify saved
        -- abilities; the current learned name/rank drives the secure cast.
        W:SetAttribute("type1","spell");W:SetAttribute("spell",Live.NameRank);
        if GetSpellAutocast and GetSpellAutocast(Live.Index,BOOKTYPE_PET or "pet") then W:SetAttribute("type2","macro");W:SetAttribute("macrotext2","/petautocasttoggle "..Live.NameRank);end
    end
end
local function PaintPetHighlight(W, Active)
    Active = Active and true or false;
    if (W:GetChecked() and true or false) ~= Active then W:SetChecked(Active); end
end

local function RestorePetHighlightAfterClick(W)
    local Live = Current(W.PetEntry);
    if Live and Live.Slot and GetPetActionInfo then
        local _, _, _, _, Selected = GetPetActionInfo(Live.Slot);
        PaintPetHighlight(W, Selected);
    else
        PaintPetHighlight(W, Live and Live.Active);
    end
end

local function Show(F,Enabled) if Enabled then if not F:IsShown() then F:Show();end;elseif F:IsShown() then F:Hide();end end
local function Shine(W,Enabled)
    Enabled=Enabled and true or false;if W.Shine and W.ShineActive~=Enabled then
        W.ShineActive=Enabled;if Enabled then AutoCastShine_AutoCastStart(W.Shine);else AutoCastShine_AutoCastStop(W.Shine);end
    end
end
local function StopShines(B) if B then for _,W in ipairs(B.Buttons) do Shine(W,false);end end end
local function UnitInfo(B,C)
    if not B.Info then B.Info=B.Frame:CreateFontString(nil,"OVERLAY","GameFontNormalSmall");B.Info:SetPoint("BOTTOMLEFT",B.Frame,"TOPLEFT",0,4);end
    if not C.PetInfo then B.Info:Hide();return;end
    local Name=UnitName and UnitName("pet");local Family=UnitCreatureFamily and UnitCreatureFamily("pet");
    local HP=UnitHealth and UnitHealth("pet") or 0;local Max=UnitHealthMax and UnitHealthMax("pet") or 0;
    local Power=UnitPower and UnitPower("pet") or UnitMana and UnitMana("pet") or 0;
    local Happiness=GetPetHappiness and GetPetHappiness();
    local Text=Name or "No controllable pet";if Family then Text=Text.." - "..Family;end
    if Max>0 then Text=Text.."  "..HP.."/"..Max.." HP  "..Power.." power";end
    if Happiness then Text=Text.."  "..(_G["PET_HAPPINESS"..Happiness] or "");end
    if B.Info:GetText()~=Text then B.Info:SetText(Text);end;B.Info:Show();
end
function P.Paint(OnlyRange)
    local B=S.Bars.Pet;if not B or not B.Active then return;end
    local C=N.GetBarConfig("Pet");local Usable=not GetPetActionsUsable or GetPetActionsUsable();
    for i=1,(B.Count or 0) do
        local W=B.Buttons[i];local E=W.PetEntry;local Live=Current(E);local Texture,Allowed,Enabled;
        local Start,Duration,Enable=0,0,0;
        if E.Kind=="command" then Texture=_G[E.Command[4]];
        elseif Live then
            Texture=Live.Texture;Allowed,Enabled=Live.AutoAllowed,Live.AutoEnabled;
            if E.Kind=="slot" then if not OnlyRange and GetPetActionCooldown then Start,Duration,Enable=GetPetActionCooldown(E.Slot);end
            else
                if not OnlyRange and GetSpellCooldown then Start,Duration,Enable=GetSpellCooldown(Live.Index,BOOKTYPE_PET or "pet");end
                if not OnlyRange and GetSpellAutocast then Allowed,Enabled=GetSpellAutocast(Live.Index,BOOKTYPE_PET or "pet");end
            end
        end
        local Range;
        if C.Range and Live and not Live.Token and IsSpellInRange then
            local Spell=E.Kind=="spell" and Live or Live.SpellKey and P.ByKey[Live.SpellKey];
            if Spell then Range=IsSpellInRange(Spell.Index,BOOKTYPE_PET or "pet","target");end
        end
        local Available=Live and (Live.Name or E.Kind=="command");local SlotUsable=Usable;
        if E.Kind=="slot" and GetPetActionSlotUsable then SlotUsable=GetPetActionSlotUsable(E.Slot);end
        local Desaturated=(not SlotUsable or (Live and Live.Passive)) and true or false;
        if SetDesaturation and W.PetDesaturated~=Desaturated then SetDesaturation(W.Icon,Desaturated);W.PetDesaturated=Desaturated;end
        local V=Available and 1 or .6;if E.Kind=="command" then V=1;end
        local Red,Green,Blue=V,V,V;if Range==0 then Red,Green,Blue=1,.2,.2;end
        if W.PetRed~=Red or W.PetGreen~=Green or W.PetBlue~=Blue then W.Icon:SetVertexColor(Red,Green,Blue);W.PetRed,W.PetGreen,W.PetBlue=Red,Green,Blue;end
        if not OnlyRange then
            Texture=Texture or "Interface\\Icons\\INV_Misc_QuestionMark";if W.PetTexture~=Texture then W.Icon:SetTexture(Texture);W.PetTexture=Texture;end
            PaintPetHighlight(W,Live and Live.Active);
            W.Label=E.Kind=="command" and E.Name or Live and (Live.Token and _G[Live.Name] or Live.Name) or E.Saved and E.Saved.Name or "Pet slot "..(E.Slot or i);
            local Text=C.Names and (W.Label or "") or "";if W.NameText:GetText()~=Text then W.NameText:SetText(Text);end
            Start,Duration,Enable=Start or 0,Duration or 0,Enable or 0;
            if W.PetCDStart~=Start or W.PetCDDuration~=Duration or W.PetCDEnable~=Enable then
                CooldownFrame_SetTimer(W.Cooldown,Start,Duration,Enable);W.PetCDStart,W.PetCDDuration,W.PetCDEnable=Start,Duration,Enable;
            end
            Show(W.Auto,Allowed and not Enabled);Show(W.AutoOn,Enabled);
            Shine(W,Enabled and C.AutoShine and B.Frame:IsVisible());
            W.HotKey:SetText(C.Hotkeys and S.KeyLabel(PetKey(C,E)) or "");
        end
    end
    if not OnlyRange then UnitInfo(B,C);end
end
local function RangeTick(Self,Elapsed)
    Self.Timer=(Self.Timer or 0)+Elapsed;if Self.Timer<.2 then return;end;Self.Timer=0;
    local B=S.Bars.Pet;if not B or not B.Active or not B.Frame:IsVisible() or not N.GetBarConfig("Pet").Range then Self:SetScript("OnUpdate",nil);return;end
    P.Paint(true);
end
function P.Apply()
    local C=N.GetBarConfig("Pet");if not C.Enabled then StopShines(S.Bars.Pet);S.Stop("Pet");N.Active.Pet=false;RangeFrame:SetScript("OnUpdate",nil);return;end
    P.Scan();local B=S.NewBar("Pet");local Entries=R.Entries(B,P.Entries(C));
    if not B.RangeWakeHook then B.RangeWakeHook=true;B.Frame:HookScript("OnShow",function() P.Queue(false);end);B.Frame:HookScript("OnHide",function() StopShines(B);end);end
    for i,E in ipairs(Entries) do
        local W=S.NewButton(B,i,true);W.PetEntry=E;W.EntryKey=E.Key;W.Tooltip=PetTooltip;
        R.Bind(W,E.Key,Pickup,Receive);
        if not W.PetHighlightHooked then
            W:HookScript("PostClick",RestorePetHighlightAfterClick);
            W.PetHighlightHooked=true;
        end
        if C.AutoShine and not W.Shine then W.Shine=CreateFrame("Frame",W:GetName().."Shine",W,"AutoCastShineTemplate");W.Shine:SetPoint("CENTER",W,"CENTER",0,0);end
        Attributes(W,E);S.Style(W,C);
        if W.Shine then local Size=C.ButtonSize*28/30;if W.Shine:GetWidth()~=Size then W.Shine:SetWidth(Size);W.Shine:SetHeight(Size);end end
    end
    for i=#Entries+1,#B.Buttons do Shine(B.Buttons[i],false);end
    B.AppliedSignature=P.Signature;S.Layout(B,C,#Entries);S.SetDriver(B,S.Visibility(C));S.ApplyKeys(B,C);N.Active.Pet=true;P.Paint();
    if C.Range and B.Frame:IsVisible() then RangeFrame:SetScript("OnUpdate",RangeTick);end
end
function P.Queue(Changed)
    if Changed then P.Dirty=true;end
    if Pending then return;end;Pending=true;Events:SetScript("OnUpdate",function(Self)
        Self:SetScript("OnUpdate",nil);Pending=false;
        if P.Dirty then P.Scan();end
        local Applied=S.Bars.Pet;if Applied and Applied.Active and Applied.AppliedSignature~=P.Signature then N.Queue();end
        P.Paint();
        local B=S.Bars.Pet;if B and B.Active and N.GetBarConfig("Pet").Range and B.Frame:IsVisible() then RangeFrame:SetScript("OnUpdate",RangeTick);end
    end);
end
Events:SetScript("OnEvent",function(Self,Event,Unit)
    if Event=="SPELLS_CHANGED" or (Event=="UNIT_PET" and Unit=="player") then P.Dirty=true;end
    local Saved=N.GetSettings().Bars.Pet;if type(Saved)~="table" or Saved.Enabled~=true then return;end
    if (Event=="UNIT_PET" and Unit~="player") or ((Event=="UNIT_AURA" or Event=="UNIT_FLAGS" or Event=="UNIT_HEALTH" or Event=="UNIT_MANA" or Event=="UNIT_FOCUS" or Event=="UNIT_HAPPINESS" or Event=="UNIT_NAME_UPDATE") and Unit~="pet") then return;end
    P.Queue(Event=="PET_BAR_UPDATE" or Event=="SPELLS_CHANGED" or Event=="UNIT_PET" or Event=="PLAYER_ENTERING_WORLD" or Event=="PET_UI_UPDATE");
end);
for _,Event in ipairs({"UNIT_PET","PET_BAR_UPDATE","PET_BAR_UPDATE_COOLDOWN","PET_BAR_UPDATE_USABLE","PET_UI_UPDATE","PET_UI_CLOSE","SPELLS_CHANGED","PLAYER_ENTERING_WORLD","UNIT_AURA","UNIT_FLAGS","UNIT_HEALTH","UNIT_MANA","UNIT_FOCUS","UNIT_HAPPINESS","UNIT_NAME_UPDATE","UPDATE_BINDINGS","PLAYER_CONTROL_LOST","PLAYER_CONTROL_GAINED","PLAYER_TARGET_CHANGED"}) do Events:RegisterEvent(Event);end
