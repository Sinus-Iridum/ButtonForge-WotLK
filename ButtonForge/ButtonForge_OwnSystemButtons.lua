-- Independent BF stance, menu and bag widgets. No native bar widgets are moved.
local Util=BFUtil;local N=Util.BlizzardFrames;local S=Util.SystemBars;
local O={};Util.OwnSystemButtons=O;local R=Util.SystemOrder;
local Events=CreateFrame("Frame");local Pending=false;
local Menus={
    {Key="character",Label="Character",Global="CHARACTER_BUTTON",Icon="INV_Chest_Chain_04",Binding="TOGGLECHARACTER0",Panel="CharacterFrame",Action="ToggleCharacter",Argument="PaperDollFrame"},
    {Key="spellbook",Label="Spellbook",Global="SPELLBOOK_ABILITIES_BUTTON",Icon="INV_Misc_Book_09",Binding="TOGGLESPELLBOOK",Panel="SpellBookFrame",Action="ToggleSpellBook",Argument="spell"},
    {Key="talents",Label="Talents",Global="TALENTS_BUTTON",Icon="Ability_Marksmanship",Binding="TOGGLETALENTS",Panel="PlayerTalentFrame",Action="ToggleTalentFrame",Level=10},
    {Key="achievements",Label="Achievements",Global="ACHIEVEMENT_BUTTON",Icon="Achievement_General",Binding="TOGGLEACHIEVEMENT",Panel="AchievementFrame",Action="ToggleAchievementFrame"},
    {Key="quests",Label="Quest Log",Global="QUESTLOG_BUTTON",Icon="INV_Misc_QuestScroll",Binding="TOGGLEQUESTLOG",Panel="QuestLogFrame",Action="ToggleQuestLog"},
    {Key="social",Label="Social",Global="SOCIAL_BUTTON",Icon="INV_Misc_GroupNeedMore",Binding="TOGGLESOCIAL",Panel="FriendsFrame",Action="ToggleFriendsFrame"},
    {Key="pvp",Label="PvP",Global="PLAYER_V_PLAYER",Icon="Achievement_PVP_A_01",Binding="TOGGLECHARACTER4",Panel="PVPParentFrame",Action="TogglePVPFrame",Level=10},
    {Key="dungeons",Label="Dungeon Finder",Global="DUNGEONS_BUTTON",Icon="INV_Helmet_08",Binding="TOGGLELFGPARENT",Panel="LFDParentFrame",Action="ToggleLFDParentFrame",Level=15},
    {Key="menu",Label="Game Menu",Global="MAINMENU_BUTTON",Icon="INV_Misc_Gear_01",Binding="TOGGLEGAMEMENU",Panel="GameMenuFrame",Action="ToggleGameMenu"},
    {Key="help",Label="Help",Global="HELP_BUTTON",Icon="INV_Misc_QuestionMark",Binding="TOGGLEHELP",Panel="HelpFrame",Action="ToggleHelpFrame"},
};
O.Menus=Menus;
local MicroNames={"CharacterMicroButton","SpellbookMicroButton","TalentMicroButton","AchievementMicroButton","QuestLogMicroButton","SocialsMicroButton","PVPMicroButton","LFDMicroButton","MainMenuMicroButton","HelpMicroButton"};
local MicroArt={"Character","Spellbook","Talents","Achievement","Quest","Socials","PVP","LFG","MainMenu","Help"};
-- Native OnClick actions must run through the secure hardware dispatcher.
-- Calling ToggleSpellBook from addon Lua taints bookType, even outside combat.
local NativeClicks={spellbook=true,talents=true,achievements=true,quests=true,social=true,dungeons=true,help=true};
local MouseMenus={character=true,pvp=true,menu=true};
local MouseGuard=[[if self:GetParent():GetAttribute("bf-order-drag") then return false;end]];
local MenuClock=CreateFrame("Frame");local PortraitDirty=true;
local Newbie={"CHARACTER","SPELLBOOK","TALENTS","ACHIEVEMENT","QUESTLOG","SOCIAL","PVP","LFGPARENT","MAINMENU","HELP"};
local function MenuButton(B,Index)
    for i=1,(B.Count or 0) do if B.Buttons[i].MenuIndex==Index then return B.Buttons[i];end end
end
local function UpdateDungeonEye()
    local Bar = S.Bars.Micro;
    local Button = Bar and Bar.MenuWidgets and Bar.MenuWidgets.dungeons;
    if not Button or not Button.DungeonEye then return; end

    local Mode = Bar.Active and Button:IsVisible() and Button:IsEnabled() and GetLFGMode();
    local Active = Mode == "queued" or Mode == "rolecheck" or Mode == "proposal";
    local Eye = Button.DungeonEye;
    if (Eye:IsShown() and true or false) == Active and Eye.QueueMode == Mode then return; end
    Eye.QueueMode = Mode;
    if Active then
        Eye:Show();
        if Mode == "proposal" then EyeTemplate_StopAnimating(Eye); else EyeTemplate_StartAnimating(Eye); end
    else
        EyeTemplate_StopAnimating(Eye);
        Eye:Hide();
    end
end
local function MenuTooltip(W)
    local E=W.Menu;local Source=_G[MicroNames[W.MenuIndex]];
    W.tooltipText=MicroButtonTooltipText and MicroButtonTooltipText(W.Label,E.Binding) or W.Label;
    local OwnKey=N.GetBarConfig("Micro").Keys[W.EntryKey];if OwnKey then W.tooltipText=W.Label.." ("..GetBindingText(OwnKey,"KEY_",1)..")";end
    W.newbieText=(Source and Source.newbieText) or _G["NEWBIE_TOOLTIP_"..Newbie[W.MenuIndex]];
    W.minLevel=(Source and Source.minLevel) or E.Level;
    if E.Key=="menu" and MainMenuBarPerformanceBarFrame_OnEnter then MainMenuBarPerformanceBarFrame_OnEnter(W);
    elseif GameTooltip_AddNewbieTip then GameTooltip_AddNewbieTip(W,W.tooltipText,1,1,1,W.newbieText,W.minLevel);
    else GameTooltip:SetOwner(W,"ANCHOR_RIGHT");GameTooltip:SetText(W.tooltipText);if W.newbieText then GameTooltip:AddLine(W.newbieText,1,.82,0,true);end;GameTooltip:Show();end
    if W.minLevel and UnitLevel("player")<W.minLevel then
        GameTooltip:AddLine(string.format(FEATURE_BECOMES_AVAILABLE_AT_LEVEL or "Available at level %d",W.minLevel),1,0,0,true);GameTooltip:Show();
    end
    W.MenuTooltipOpen=true;
end
local function MenuArtwork(W,C)
    W.MicroVisual=true;W.Icon:Hide();W.Cooldown:Hide();W.Auto:Hide();W.AutoOn:Hide();
    if W.Performance then W.Performance:Hide();end
    W.Icon:SetAlpha(1);local Art=MicroArt[W.MenuIndex];local Prefix="Interface\\Buttons\\UI-MicroButton-"..Art;
    if Art=="Character" or Art=="PVP" then Prefix="Interface\\Buttons\\UI-MicroButtonCharacter";end
    W:SetNormalTexture(Prefix.."-Up");W:SetPushedTexture(Prefix.."-Down");
    if Art~="Character" and Art~="PVP" then W:SetDisabledTexture(Prefix.."-Disabled");end
    W:SetHighlightTexture("Interface\\Buttons\\UI-MicroButton-Hilight");
    W:SetHeight(C.ButtonSize*40/28);W:SetHitRectInsets(0,0,0,0);
    for _,T in ipairs({W:GetNormalTexture(),W:GetPushedTexture(),W:GetHighlightTexture(),W:GetDisabledTexture()}) do
        T:ClearAllPoints();T:SetAllPoints(W);T:SetTexCoord(0,1,18/58,1);
    end
    local Checked=W:GetCheckedTexture();if Checked then Checked:SetAlpha(0);end
    local K=C.ButtonSize/28;
    if Art=="Character" then
        W.Icon:ClearAllPoints();W.Icon:SetPoint("TOP",W,"TOP",0,-10*K);W.Icon:SetWidth(18*K);W.Icon:SetHeight(25*K);W.Icon:SetDrawLayer("OVERLAY");W.Icon:Show();
        if SetPortraitTexture then SetPortraitTexture(W.Icon,"player");end
    elseif Art=="PVP" then
        W.Icon:ClearAllPoints();W.Icon:SetPoint("TOP",W,"TOP",6*K,-12*K);W.Icon:SetWidth(36*K);W.Icon:SetHeight(36*K);W.Icon:SetDrawLayer("OVERLAY");W.Icon:Show();
        local Faction=UnitFactionGroup and UnitFactionGroup("player");W.Icon:SetTexture(Faction and "Interface\\TargetingFrame\\UI-PVP-"..Faction or nil);
    elseif Art=="LFG" and GetLFGMode and EyeTemplate_StartAnimating and EyeTemplate_StopAnimating then
        if not W.DungeonEye then
            W.DungeonEye=CreateFrame("Frame",W:GetName().."QueueEye",W,"EyeTemplate");
            W.DungeonEye:EnableMouse(false);
            W.DungeonEye:Hide();
            EyeTemplate_StopAnimating(W.DungeonEye);
        end
        W.DungeonEye:SetWidth(22*K);W.DungeonEye:SetHeight(22*K);
        W.DungeonEye:ClearAllPoints();
        W.DungeonEye:SetPoint("CENTER",W,"CENTER",0,-3*K);
    elseif Art=="MainMenu" then
        if not W.Performance then W.Performance=W:CreateTexture(nil,"OVERLAY");W.Performance:SetTexture("Interface\\MainMenuBar\\UI-MainMenuBar-PerformanceBar");end
        W.Performance:SetWidth(14*K);W.Performance:SetHeight(7*K);W.Performance:Show();
    end
end
local function MenuPerformance()
    local B=S.Bars.Micro;if not B or not B.Active or not B.Frame:IsVisible() then MenuClock:SetScript("OnUpdate",nil);return;end
    local W=MenuButton(B,9);if W and W.Performance and GetNetStats then
        local In,Out,Latency=GetNetStats();Latency=Latency or 0;W.Performance:SetVertexColor(Latency>300 and 1 or 0,Latency>600 and 0 or 1,0);
    end
    if W and W.MenuTooltipOpen and N.GetBarConfig("Micro").Tooltips then MenuTooltip(W);end
end
local function WakeMenuClock()
    local B=S.Bars.Micro;if not B or not B.Active or not B.Frame:IsVisible() then return;end
    if MenuClock:GetScript("OnUpdate") then return;end
    MenuClock.Timer=10;MenuClock:SetScript("OnUpdate",function(Self,Elapsed) Self.Timer=Self.Timer+Elapsed;if Self.Timer>=10 then Self.Timer=0;MenuPerformance();end end);
end
local function Pulse(W,Duration,Rate)
    if not W or not SetButtonPulse then return;end
    local Registered=false;for _,Button in ipairs(PULSEBUTTONS or {}) do if Button==W then Registered=true;break;end end
    if Registered and (W.pulseTimeLeft or 0)>0 and W.pulseRate==Rate then W.pulseTimeLeft=Duration;return;end
    SetButtonPulse(W,Duration,Rate);
end
if hooksecurefunc and type(SetButtonPulse)=="function" then
    hooksecurefunc("SetButtonPulse",function(Source,Duration,Rate)
        local B=S.Bars.Micro;if not B or not B.Active then return;end
        for i,Name in ipairs(MicroNames) do if Source==_G[Name] and MenuButton(B,i) then Pulse(MenuButton(B,i),Duration,Rate);break;end end
    end);
end
if hooksecurefunc and type(ButtonPulse_StopPulse)=="function" then
    hooksecurefunc("ButtonPulse_StopPulse",function(Source)
        local B=S.Bars.Micro;if not B then return;end
        for i,Name in ipairs(MicroNames) do if Source==_G[Name] and MenuButton(B,i) then ButtonPulse_StopPulse(MenuButton(B,i));break;end end
    end);
end
local function Label(E) return E.Global and _G[E.Global] or E.Label;end
local function Tooltip(Self)
    if Self.Menu then MenuTooltip(Self);return;end
    GameTooltip:SetOwner(Self,"ANCHOR_RIGHT");
    local CurrentName;if Self.FormName then local Texture;Texture,CurrentName=GetShapeshiftFormInfo(Self.FormIndex);end
    if CurrentName and CurrentName==Self.FormName and GameTooltip.SetShapeshift then GameTooltip:SetShapeshift(Self.FormIndex);else GameTooltip:SetText(Self.Label or "ButtonForge");end
    if Self.BagID and Self.BagID>0 and GameTooltip.SetInventoryItem then GameTooltip:SetInventoryItem("player",Self.InventoryID);end
    if Self.Hint then GameTooltip:AddLine(Self.Hint,.8,.8,.8,true);end;GameTooltip:Show();
end
-- Keep the original mouse handler functions as the event handlers themselves.
-- A Lua closure calling them would reintroduce insecure execution. Pair them
-- at click time so dragging never leaves the native `down` field half pressed.
local function MouseHandlers(W,E,B)
    local Source=_G[MicroNames[W.MenuIndex]];
    local Down=Source and Source:GetScript("OnMouseDown");local Up=Source and Source:GetScript("OnMouseUp");
    if type(Down)~="function" or type(Up)~="function" then return false;end
    W:SetScript("PreClick",Down);W:SetScript("PostClick",Up);
    B.Frame:WrapScript(W,"PreClick",MouseGuard);B.Frame:WrapScript(W,"PostClick",MouseGuard);
    W.NativeBinding=E.Binding;return true;
end
local function BagClick(Self,Mouse)
    if R.Consumed(Self) then return;end
    if Self.Keyring then
        if CursorHasItem and CursorHasItem() then if PutKeyInKeyRing then PutKeyInKeyRing();end;
        elseif ToggleKeyRing then ToggleKeyRing();end;return;
    end
    if Mouse=="RightButton" or (IsModifiedClick and IsModifiedClick("OPENALLBAGS")) then
        if ToggleAllBags then ToggleAllBags();elseif OpenAllBags then OpenAllBags();end;return;
    end
    if Self.BagID==0 then if not (PutItemInBackpack and PutItemInBackpack()) then ToggleBackpack();end
    else if not (PutItemInBag and PutItemInBag(Self.InventoryID)) then ToggleBag(Self.BagID);end end
end
local function DragBag(Self)
    if InCombatLockdown() then return;end
    local C=N.GetBarConfig("Bags");if C.ButtonsLocked and not (IsModifiedClick and IsModifiedClick("PICKUPACTION")) then return;end
    if IsControlKeyDown and IsControlKeyDown() then
        if Self.InventoryID and PickupBagFromSlot then PickupBagFromSlot(Self.InventoryID);end
    else R.Start(Self);end
end
local function PaintMenus(B,C)
    for i=1,(B.Count or 0) do
        local W=B.Buttons[i];local E=W.Menu;
        local Enabled=not E.Level or UnitLevel("player")>=E.Level;
        if E.Key=="achievements" then Enabled=(not CanShowAchievementUI or CanShowAchievementUI()) and (not HasCompletedAnyAchievement or HasCompletedAnyAchievement());end
        if not InCombatLockdown() then if Enabled then W:Enable();else W:Disable();end end
        W.Icon:SetVertexColor(Enabled and 1 or .4,Enabled and 1 or .4,Enabled and 1 or .4);
        local Panel=_G[E.Panel];W:SetChecked(Panel and Panel:IsShown() and true or false);
        local Pushed=Panel and Panel:IsShown();if E.Key=="pvp" and PVPFrame_IsJustBG and PVPFrame_IsJustBG() then Pushed=false;end
        if E.Key=="menu" then Pushed=Pushed or (InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown()) or (KeyBindingFrame and KeyBindingFrame:IsShown()) or (MacroFrame and MacroFrame:IsShown());end
        W:SetButtonState(Pushed and "PUSHED" or "NORMAL",Pushed and true or false);
        if E.Key=="character" then
            if PortraitDirty and SetPortraitTexture then SetPortraitTexture(W.Icon,"player");end
            if Pushed then W.Icon:SetTexCoord(.2666,.8666,0,.8333);W.Icon:SetAlpha(.5);else W.Icon:SetTexCoord(.2,.8,.0666,.9);W.Icon:SetAlpha(1);end
        elseif E.Key=="pvp" then
            -- The native faction atlas changes UVs with its pressed state.
            local Native=_G.PVPMicroButtonTexture;if Native then W.Icon:SetTexture(Native:GetTexture());W.Icon:SetTexCoord(Native:GetTexCoord());W.Icon:SetAlpha(Native:GetAlpha());end
        elseif E.Key=="menu" and W.Performance then
            Pushed=Pushed and true or false;
            if W.PerformancePushed~=Pushed or W.PerformanceSize~=C.ButtonSize then
                local K=C.ButtonSize/28;W.Performance:SetPoint("TOPLEFT",W,"TOPLEFT",(Pushed and 9 or 10)*K,(Pushed and -18 or -16)*K);
                W.PerformancePushed,W.PerformanceSize=Pushed,C.ButtonSize;
            end
        end
        local Key=C.Keys[W.EntryKey] or GetBindingKey(E.Binding);W.HotKey:SetText(C.Hotkeys and S.KeyLabel(Key) or "");
    end
    PortraitDirty=false;
    UpdateDungeonEye();
end
local function PaintBags(B,C)
    for i=1,(B.Count or 0) do
        local W=B.Buttons[i];local ID=W.BagID;
        if W.Keyring then
            W:SetChecked(false);W:SetButtonState(IsBagOpen and IsBagOpen(KEYRING_CONTAINER or -2) and "PUSHED" or "NORMAL");
        else
            W.Icon:SetTexture(ID==0 and "Interface\\Buttons\\Button-Backpack-Up" or (GetInventoryItemTexture("player",W.InventoryID) or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag"));
            W:SetChecked(IsBagOpen and IsBagOpen(ID) and true or false);
            local Free=0;if GetContainerNumFreeSlots then
                if ID==0 and C.OneBag then for Bag=0,4 do Free=Free+(GetContainerNumFreeSlots(Bag) or 0);end
                else Free=GetContainerNumFreeSlots(ID) or 0;end
            end
            W.CountText:SetText(C.FreeSlots and tostring(Free) or "");
        end
        W.NameText:SetText(C.Names and W.Label or "");local Key=C.Keys[W.EntryKey];W.HotKey:SetText(C.Hotkeys and S.KeyLabel(Key) or "");
    end
end
function O.Refresh()
    local B=S.Bars.Stance;
    if B and B.Active then
        local C=N.GetBarConfig("Stance");
        for i=1,(B.Count or 0) do
            local W=B.Buttons[i];local Texture,Name,Active,Castable=GetShapeshiftFormInfo(W.FormIndex);
            local Available=Name and Name==W.FormName;
            W.Icon:SetTexture(Texture or "Interface\\Icons\\INV_Misc_QuestionMark");W:SetChecked(Available and Active and true or false);
            local V=Available and Castable and 1 or .4;W.Icon:SetVertexColor(V,V,V);
            local Start,Duration,Enable=0,0,0;if Available then Start,Duration,Enable=GetShapeshiftFormCooldown(W.FormIndex);end
            CooldownFrame_SetTimer(W.Cooldown,Start or 0,Duration or 0,Enable or 0);
            local Key=C.Keys[W.EntryKey] or GetBindingKey("SHAPESHIFTBUTTON"..W.FormIndex);W.HotKey:SetText(C.Hotkeys and S.KeyLabel(Key) or "");
        end
    end
    B=S.Bars.Micro;if B and B.Active then PaintMenus(B,N.GetBarConfig("Micro"));end
    B=S.Bars.Bags;if B and B.Active then PaintBags(B,N.GetBarConfig("Bags"));end
end
local function ApplyStance()
    local C=N.GetBarConfig("Stance");if not C.Enabled then S.Stop("Stance");N.Active.Stance=false;return;end
    local B=S.NewBar("Stance");local Count=math.min(10,GetNumShapeshiftForms() or 0);
    local Entries={};for Index=1,Count do local Texture,Name,Active,Castable,ID=GetShapeshiftFormInfo(Index);
        Entries[#Entries+1]={Key="form:"..(type(ID)=="number" and ID>0 and ID or Name or Index),Index=Index};end
    Entries=R.Entries(B,Entries);
    for i,E in ipairs(Entries) do
        local Texture,Name,Active,Castable,ID=GetShapeshiftFormInfo(E.Index);local W=S.NewButton(B,i,true);
        W.FormName=Name;W.FormIndex=E.Index;W.Label=Name;W.EntryKey="stance:"..E.Index;W.Tooltip=Tooltip;R.Bind(W,E.Key);
        W:SetAttribute("type","spell");W:SetAttribute("spell",type(ID)=="number" and ID>0 and ID or Name);
        W.Icon:SetTexture(Texture);W.NameText:SetText(Name or "");S.Style(W,C);
    end
    S.Layout(B,C,Count);N.Active.Stance=true;
    S.SetDriver(B,Count>0 and S.Visibility(C) or "hide");S.ApplyKeys(B,C);
end
local function ApplyMicro()
    local C=N.GetBarConfig("Micro");if not C.Enabled then S.Stop("Micro");N.Active.Micro=false;MenuClock:SetScript("OnUpdate",nil);local B=S.Bars.Micro;if B then for _,W in ipairs(B.Buttons) do if ButtonPulse_StopPulse then ButtonPulse_StopPulse(W);end;W.pulseTimeLeft=0;W.MenuTooltipOpen=nil;end end;return;end
    local B=S.NewBar("Micro");
    local Pulses={};for _,W in ipairs(PULSEBUTTONS or {}) do if W.BFBar==B and W.EntryKey then Pulses[W.EntryKey]={W.pulseTimeLeft,W.pulseRate};end end
    if not B.MenuClockHooked then
        B.MenuClockHooked=true;
        B.Frame:HookScript("OnShow",function() WakeMenuClock();UpdateDungeonEye();end);
        B.Frame:HookScript("OnHide",function() MenuClock:SetScript("OnUpdate",nil);UpdateDungeonEye();end);
    end
    if not B.MenuWidgets then
        B.MenuWidgets={};
        B.Frame:SetAttribute("_onstate-bfdrag","if newstate=='combat' then self:SetAttribute('bf-order-drag',nil);end");
        RegisterStateDriver(B.Frame,"bfdrag","[combat] combat; peace");
        for Index,E in ipairs(Menus) do
            local W=S.NewButton(B,Index,false);B.MenuWidgets[E.Key]=W;
            W.Menu=E;W.MenuIndex=Index;W.EntryKey="menu:"..E.Key;W.Tooltip=Tooltip;
            if MouseMenus[E.Key] then MouseHandlers(W,E,B);
            else W:SetAttribute("type","click");W:SetAttribute("clickbutton",_G[MicroNames[Index]]);end
            R.Bind(W,W.EntryKey);
            W:HookScript("OnLeave",function(Self) Self.MenuTooltipOpen=nil;end);
        end
    end
    local Entries={};for Index,E in ipairs(Menus) do Entries[#Entries+1]={Key="menu:"..E.Key,Index=Index,Menu=E};end
    local Ordered={};
    for i,Entry in ipairs(R.Entries(B,Entries)) do local E=Entry.Menu;
        local W=B.MenuWidgets[E.Key];Ordered[i]=W;
        W.Label=Label(E);W.NameText:SetText(W.Label);W.MicroVisual=true;S.Style(W,C);MenuArtwork(W,C);
    end
    B.Buttons=Ordered;
    S.Layout(B,C,#Menus);N.Active.Micro=true;S.SetDriver(B,S.Visibility(C));S.ApplyKeys(B,C);WakeMenuClock();
    for i=1,B.Count do local W=B.Buttons[i];local Saved=Pulses[W.EntryKey];if Saved and Saved[1]>0 then Pulse(W,Saved[1],Saved[2]);end end
end
local function ApplyBags()
    local C=N.GetBarConfig("Bags");if not C.Enabled then S.Stop("Bags");N.Active.Bags=false;return;end
    local B=S.NewBar("Bags");local Entries={0};if not C.OneBag then for i=1,4 do Entries[#Entries+1]=i;end end;if C.Keyring then Entries[#Entries+1]=-2;end
    local Ordered={};for _,ID in ipairs(Entries) do Ordered[#Ordered+1]={Key="bag:"..ID,ID=ID};end
    for i,E in ipairs(R.Entries(B,Ordered)) do local ID=E.ID;
        local W=S.NewButton(B,i,false);W.BagID=ID;W.Keyring=ID==-2;W.EntryKey="bag:"..ID;
        W.InventoryID=ID>0 and (ContainerIDToInventoryID and ContainerIDToInventoryID(ID) or 19+ID) or nil;
        W.Label=ID==-2 and (KEYRING or "Keyring") or ID==0 and (BACKPACK_TOOLTIP or "Backpack") or "Bag "..ID;
        W.Hint="Left-click opens this bag; right-click or the open-all-bags modifier toggles all bags.";W.Tooltip=Tooltip;
        if not W.CountText then W.CountText=W:CreateFontString(nil,"OVERLAY","NumberFontNormalSmall");W.CountText:SetPoint("BOTTOMRIGHT",W,"BOTTOMRIGHT",-2,2);end
        W.CountText:SetText("");W:SetScript("OnClick",BagClick);W:RegisterForDrag("LeftButton");W:SetScript("OnDragStart",DragBag);R.Bind(W,E.Key,DragBag,function(Self) BagClick(Self,"LeftButton");end);
        if W.Keyring then
            S.Style(W,C);
            W.Icon:Hide();W.Cooldown:Hide();W:SetNormalTexture("Interface\\Buttons\\UI-Button-KeyRing");W:SetPushedTexture("Interface\\Buttons\\UI-Button-KeyRing-Down");W:SetHighlightTexture("Interface\\Buttons\\UI-Button-KeyRing-Highlight");
            W:SetWidth(C.ButtonSize*18/39);W:SetHeight(C.ButtonSize);
            for _,T in ipairs({W:GetNormalTexture(),W:GetPushedTexture(),W:GetHighlightTexture()}) do T:ClearAllPoints();T:SetAllPoints(W);T:SetTexCoord(0,.5625,0,.609375);end
            local Checked=W:GetCheckedTexture();if Checked then Checked:SetAlpha(0);end
        else W.Icon:Show();W:SetNormalTexture("Interface\\Buttons\\UI-Quickslot2");W:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress");W:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD");local Checked=W:GetCheckedTexture();if Checked then Checked:SetAlpha(1);end;S.Style(W,C);end
    end
    S.Layout(B,C,#Entries);N.Active.Bags=true;S.SetDriver(B,S.Visibility(C));S.ApplyKeys(B,C);
end
function O.Apply() ApplyStance();ApplyMicro();ApplyBags();O.Refresh();end
local function Queue()
    local Settings=N.GetSettings().Bars;local Enabled=false;
    for _,Kind in ipairs({"Stance","Micro","Bags"}) do if type(Settings[Kind])=="table" and Settings[Kind].Enabled==true then Enabled=true;break;end end
    if not Enabled then return;end
    if Pending then return;end;Pending=true;Events:SetScript("OnUpdate",function(Self) Self:SetScript("OnUpdate",nil);Pending=false;O.Refresh();end);
end
Events:SetScript("OnEvent",function(Self,Event,Unit)
    if string.sub(Event,1,4)=="LFG_" then UpdateDungeonEye();return;end
    if Event=="UNIT_MODEL_CHANGED" and Unit~="player" then return;end
    if Event=="PLAYER_LEVEL_UP" and tonumber(Unit) and tonumber(Unit)>=(SHOW_TALENT_LEVEL or 10) and not CharacterFrame:IsShown() then
        local B=S.Bars.Micro;if B and B.Active then Pulse(MenuButton(B,3),60,1);end
    end
    if Event=="UNIT_PORTRAIT_UPDATE" then if Unit~="player" then return;end;PortraitDirty=true;end
    if Event=="PLAYER_ENTERING_WORLD" or Event=="UNIT_MODEL_CHANGED" then PortraitDirty=true;end
    if (Event=="UNIT_AURA" or Event=="UNIT_INVENTORY_CHANGED") and Unit~="player" then return;end
    if Event=="UPDATE_SHAPESHIFT_FORMS" and N.GetBarConfig("Stance").Enabled then N.Queue();end;Queue();
end);
for _,Event in ipairs({"UPDATE_SHAPESHIFT_FORMS","UPDATE_SHAPESHIFT_FORM","UPDATE_SHAPESHIFT_USABLE","UPDATE_SHAPESHIFT_COOLDOWN","SPELL_UPDATE_COOLDOWN","SPELL_UPDATE_USABLE","UPDATE_BINDINGS","UNIT_AURA","BAG_UPDATE","BAG_UPDATE_COOLDOWN","UNIT_INVENTORY_CHANGED","PLAYER_LEVEL_UP","PLAYER_ENTERING_WORLD","UNIT_PORTRAIT_UPDATE","UNIT_MODEL_CHANGED","PLAYER_REGEN_ENABLED"}) do Events:RegisterEvent(Event);end
if GetLFGMode then
    for _,Event in ipairs({"LFG_UPDATE","LFG_ROLE_CHECK_UPDATE","LFG_ROLE_CHECK_SHOW","LFG_ROLE_CHECK_HIDE","LFG_PROPOSAL_SHOW","LFG_PROPOSAL_UPDATE","LFG_PROPOSAL_FAILED","LFG_PROPOSAL_SUCCEEDED"}) do
        Events:RegisterEvent(Event);
    end
end
if hooksecurefunc then
    for _,Name in ipairs({"UpdateMicroButtons","ToggleBag","ToggleBackpack","OpenAllBags","CloseAllBags","ToggleKeyRing"}) do if type(_G[Name])=="function" then hooksecurefunc(Name,Queue);end end
end
