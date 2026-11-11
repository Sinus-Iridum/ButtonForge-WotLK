-- Optional layout of original Blizzard widgets. Independent from BF-owned bars.
local Util=BFUtil;local N=Util.BlizzardFrames;local S=Util.SystemBars;
local D={Reasons={}};Util.DefaultBars=D;N.DefaultActive={};
local Prefixes={Main={"ActionButton",12},Bonus={"BonusActionButton",12},BottomLeft={"MultiBarBottomLeftButton",12},BottomRight={"MultiBarBottomRightButton",12},Right={"MultiBarRightButton",12},Left={"MultiBarLeftButton",12},Pet={"PetActionButton",10},Stance={"ShapeshiftButton",10},Vehicle={"VehicleMenuBarActionButton",6},Possess={"PossessButton",2}};
local Origins={Bonus="BonusActionBarFrame",BottomLeft="MultiBarBottomLeft",BottomRight="MultiBarBottomRight",Right="MultiBarRight",Left="MultiBarLeft",Pet="PetActionBarFrame",Stance="ShapeshiftBarFrame",Vehicle="VehicleMenuBarActionButtonFrame",Possess="PossessBarFrame"};
local Progress={XP={"MainMenuExpBar","ExhaustionTick"},Reputation={"ReputationWatchBar"},Seats={"VehicleSeatIndicator"}};
local Sink;
local function HiddenParent()
    if not Sink then Sink=CreateFrame("Frame","ButtonForgeDefaultOriginHider",UIParent,"SecureHandlerStateTemplate");Sink:Hide();RegisterStateDriver(Sink,"visibility","hide");end
    return Sink;
end
local function Points(F)
    local P={};for i=1,F:GetNumPoints() do P[i]={F:GetPoint(i)};end;return P;
end
local function ChildInput(F,List)
    List=List or {};if not F.GetChildren then return List;end
    for _,Child in ipairs({F:GetChildren()}) do List[#List+1]={Frame=Child,Mouse=Child:IsMouseEnabled()};ChildInput(Child,List);end;return List;
end
local function SetInput(F,Style,Through)
    F:EnableMouse(not Through and Style.Mouse and true or false);
    for _,Entry in ipairs(Style.ChildInput or {}) do Entry.Frame:EnableMouse(not Through and Entry.Mouse and true or false);end
end
local function ReleaseHandlers(F,Style)
    for Event,Field in pairs({OnDragStart="Drag",OnReceiveDrag="Receive"}) do
        if F:GetScript(Event)==Style["Applied"..Field] then F:SetScript(Event,Style[Field]);end
    end
    if Style.AddedName then Style.AddedName:Hide();end;F.BFStyleBar=nil;
end
local function Label(F,Kind)
    if Kind=="Micro" then for i,Name in ipairs(N.MicroNames) do if F==_G[Name] then local E=Util.OwnSystemButtons.Menus[i];return E.Global and _G[E.Global] or E.Label;end end
    elseif Kind=="Stance" then local Texture,Name=GetShapeshiftFormInfo(F:GetID());return Name;
    elseif Kind=="Pet" then local Name,Rank,Texture,Token=GetPetActionInfo(F:GetID());return Token and _G[Name] or Name;
    elseif Kind=="Bags" then return F==KeyRingButton and (KEYRING or "Keyring") or F==MainMenuBarBackpackButton and (BACKPACK_TOOLTIP or "Backpack") or "Bag "..(tonumber(F:GetID()) or 0);
    elseif Kind=="VehicleControls" then return F==VehicleMenuBarLeaveButton and "Exit vehicle" or F==VehicleMenuBarPitchUpButton and "Aim up" or "Aim down";end
end
local function RestoreStyle(F,Style)
    if F.BFFacadeGroup then F.BFFacadeGroup:RemoveButton(F);F.BFFacadeGroup=nil;end
    F:SetWidth(Style.Width);F:SetHeight(Style.Height);SetInput(F,Style,false);
    if Style.Icon and Style.Coords then Style.Icon:SetTexCoord(unpack(Style.Coords));end
    if Style.Hotkey then if Style.HotkeyShown then Style.Hotkey:Show();else Style.Hotkey:Hide();end end
    if Style.NameText then if Style.NameShown then Style.NameText:Show();else Style.NameText:Hide();end end
    if Style.AddedName then Style.AddedName:Hide();end
    if Style.Count then if Style.CountShown then Style.Count:Show();else Style.Count:Hide();end end
    if Style.GridOwned then F:SetAttribute("showgrid",math.max(0,(tonumber(F:GetAttribute("showgrid")) or 0)-1));Style.GridOwned=false;end
    if Style.Cooldown then Style.Cooldown:ClearAllPoints();for _,Point in ipairs(Style.CooldownPoints) do Style.Cooldown:SetPoint(unpack(Point));end end
    ReleaseHandlers(F,Style);
    F.BFStyleBar=nil;
end
local function Adopt(F,B,C,ProgressBar)
    local Record=N.Capture(F);Record.Layout=true;Record.Target=B.Frame;
    if ProgressBar and B.Kind=="Seats" and not Record.PositionManagerOwned then
        Record.PositionManagerOwned=true;Record.PositionManagerBefore=F.ignoreFramePositionManager;F.ignoreFramePositionManager=true;
        Record.Restore=function(Frame) Frame.ignoreFramePositionManager=Record.PositionManagerBefore;end;
    end
    if not Record.Style and not ProgressBar then
        local Name=F:GetName() or "";local Icon=_G[Name.."Icon"] or _G[Name.."IconTexture"];
        local Hotkey=_G[Name.."HotKey"];local Text=_G[Name.."Name"];local Cooldown=_G[Name.."Cooldown"];
        Record.Style={Width=F:GetWidth(),Height=F:GetHeight(),Mouse=F:IsMouseEnabled(),Icon=Icon,Coords=Icon and Icon.GetTexCoord and {Icon:GetTexCoord()},
            Hotkey=Hotkey,HotkeyShown=Hotkey and Hotkey:IsShown(),NameText=Text,NameShown=Text and Text:IsShown(),Count=_G[Name.."Count"],CountShown=_G[Name.."Count"] and _G[Name.."Count"]:IsShown(),Cooldown=Cooldown,CooldownPoints=Cooldown and Points(Cooldown),Drag=F:GetScript("OnDragStart"),Receive=F:GetScript("OnReceiveDrag"),ChildInput=ChildInput(F)};
        Record.Restore=function(Frame) RestoreStyle(Frame,Record.Style);end;
        Record.Abandon=function(Frame) ReleaseHandlers(Frame,Record.Style);end;
    end
    if F:GetParent()~=B.Frame then F:SetParent(B.Frame);end;F:SetScale(1);F:SetFrameLevel(B.Frame:GetFrameLevel()+1);
    if not ProgressBar then
        F.BFStyleBar=B;S.Style(F,C);
        local Style=Record.Style;if not C.Zoom and Style.Icon and Style.Coords then Style.Icon:SetTexCoord(unpack(Style.Coords));end
        SetInput(F,Style,C.ClickThrough);
        if not Style.NameText then
            if not F.BFNativeName then F.BFNativeName=F:CreateFontString(nil,"OVERLAY","GameFontHighlightSmallOutline");F.BFNativeName:SetPoint("BOTTOM",F,"BOTTOM",0,1);end
            Style.AddedName=F.BFNativeName;Style.AddedName:SetText(Label(F,B.Kind) or "");S.Fonts(F,C,nil,Style.AddedName);
            if C.Names then Style.AddedName:Show();else Style.AddedName:Hide();end
        end
        if Style.Hotkey then if C.Hotkeys then Style.Hotkey:Show();else Style.Hotkey:Hide();end end
        if Style.NameText then if C.Names then Style.NameText:Show();else Style.NameText:Hide();end end
        if Style.Count and B.Kind=="Bags" then if C.FreeSlots then Style.Count:Show();else Style.Count:Hide();end end
        if B.Kind=="Micro" and Style.Width>0 then F:SetWidth(Style.Width);F:SetHeight(Style.Height);F:SetScale(C.ButtonSize/Style.Width);if Style.AddedName then S.Fonts(F,{ButtonSize=Style.Width},nil,Style.AddedName);end end
        if B.Kind=="Bags" and F==KeyRingButton and Style.Height>0 then F:SetWidth(Style.Width);F:SetHeight(Style.Height);F:SetScale(C.ButtonSize/Style.Height);end
        if N.ActionKinds[B.Kind] then
            if C.Grid and not Style.GridOwned then F:SetAttribute("showgrid",(tonumber(F:GetAttribute("showgrid")) or 0)+1);Style.GridOwned=true;
            elseif not C.Grid and Style.GridOwned then F:SetAttribute("showgrid",math.max(0,(tonumber(F:GetAttribute("showgrid")) or 0)-1));Style.GridOwned=false;end
        end
        if Style.Cooldown then Style.Cooldown:ClearAllPoints();Style.Cooldown:SetAllPoints(F);end
        for _,Pair in ipairs({{"OnDragStart","Drag"},{"OnReceiveDrag","Receive"}}) do
            local Original=Record.Style[Pair[2]];
            if B.Kind=="Bags" and Pair[1]=="OnReceiveDrag" then F:SetScript(Pair[1],Original);Record.Style.AppliedReceive=Original;
            else
            F:SetScript(Pair[1],function(Self,...)
                if InCombatLockdown() then return;end
                local Current=S.Config(B);if Current.ButtonsLocked and not (IsModifiedClick and IsModifiedClick("PICKUPACTION")) then return;end
                if Original then return Original(Self,...);end
            end);
            Record.Style["Applied"..Pair[2]]=F:GetScript(Pair[1]);
            end
        end
        if not F.BFNativeHoverHooked then
            F.BFNativeHoverHooked=true;
            F:HookScript("OnEnter",function(Self) if Self.BFStyleBar then S.Hover(Self.BFStyleBar,true);if not S.Config(Self.BFStyleBar).Tooltips then GameTooltip:Hide();end end end);
            F:HookScript("OnLeave",function(Self) if Self.BFStyleBar then S.Hover(Self.BFStyleBar,false);end end);
        end
    end
end
local function AllButtons(Kind)
    local Result={};local P=Prefixes[Kind];
    if P then
        local Count=P[2];if Kind=="Stance" then Count=math.min(Count,GetNumShapeshiftForms() or 0);end
        for i=1,Count do if _G[P[1]..i] then Result[#Result+1]=_G[P[1]..i];end end
    elseif Kind=="Micro" then for _,Name in ipairs(N.MicroNames) do if _G[Name] then Result[#Result+1]=_G[Name];end end
    elseif Kind=="VehicleControls" then for _,Name in ipairs({"VehicleMenuBarLeaveButton","VehicleMenuBarPitchUpButton","VehicleMenuBarPitchDownButton"}) do if _G[Name] then Result[#Result+1]=_G[Name];end end
    elseif Kind=="Bags" then for _,Name in ipairs({"KeyRingButton","CharacterBag3Slot","CharacterBag2Slot","CharacterBag1Slot","CharacterBag0Slot","MainMenuBarBackpackButton"}) do if _G[Name] then Result[#Result+1]=_G[Name];end end end
    return Result;
end
local function Stop(Kind)
    local B=S.Bars["Default"..Kind];N.DefaultActive[Kind]=false;if not B then return;end
    S.Stop(Kind,true);for _,F in ipairs(B.All or {}) do N.Release(F);end
    if B.Origin then N.Release(B.Origin);end;B.All={};B.Buttons={};
end
function D.Apply()
    for _,Kind in ipairs(N.DefaultKinds) do
        local C=N.GetDefaultConfig(Kind);D.Reasons[Kind]=nil;
        if not C.Enabled then Stop(Kind);
        elseif N.BartenderOwns(Kind) then Stop(Kind);D.Reasons[Kind]="Bartender manages the native "..(N.DefaultLabels[Kind] or Kind)..". Release that module and reload; BF-owned bars are independent.";
        else
            local Buttons=AllButtons(Kind);local Allowed=true;
            for _,F in ipairs(Buttons) do if not N.CanOwn(F) then Allowed=false;break;end end
            if not Allowed then Stop(Kind);D.Reasons[Kind]="Another add-on owns native "..Kind.." widgets.";
            else
                local B=S.NewBar(Kind,true);local Present={};for _,F in ipairs(Buttons) do Present[F]=true;end
                for _,F in ipairs(B.All or {}) do if not Present[F] then N.Release(F);end end
                B.All=Buttons;B.Buttons={};
                for Index,F in ipairs(Buttons) do
                    local Keep=not (N.ActionKinds[Kind] and Index>C.NumButtons) and not (Kind=="Bags" and ((C.OneBag and F~=MainMenuBarBackpackButton and F~=KeyRingButton) or (not C.Keyring and F==KeyRingButton)));
                    if Keep then Adopt(F,B,C,false);B.Buttons[#B.Buttons+1]=F;
                    else local R=N.Capture(F);R.Target=HiddenParent();F:SetParent(R.Target);end
                end
                local Origin=Origins[Kind] and _G[Origins[Kind]];
                if Origin and N.CanOwn(Origin) then local R=N.Capture(Origin);R.Target=HiddenParent();Origin:SetParent(R.Target);B.Origin=Origin;end
                local Height=C.ButtonSize;for _,F in ipairs(B.Buttons) do Height=math.max(Height,F:GetHeight()*F:GetScale());end
                S.Layout(B,C,#B.Buttons,C.ButtonSize,Height);N.DefaultActive[Kind]=true;
                if Kind=="VehicleControls" then
                    if CanExitVehicle and not CanExitVehicle() then VehicleMenuBarLeaveButton:Hide();end
                    if IsVehicleAimAngleAdjustable and not IsVehicleAimAngleAdjustable() then VehicleMenuBarPitchUpButton:Hide();VehicleMenuBarPitchDownButton:Hide();end
                end
                if N.ActionKinds[Kind] and HasAction and ActionButton_CalculateAction then
                    for _,F in ipairs(B.Buttons) do if (tonumber(F:GetAttribute("showgrid")) or 0)==0 and not HasAction(ActionButton_CalculateAction(F,"LeftButton")) then F:Hide();end end
                end
                local Base;
                if Kind=="Bonus" then Base="[bonusbar:1/2/3/4/5] show; hide";
                elseif Kind=="Vehicle" then Base="[vehicleui] show; hide";
                elseif Kind=="VehicleControls" then Base="[@vehicle,exists] show; hide";
                elseif Kind=="Possess" then Base="[bonusbar:5] show; hide";
                elseif Kind=="Pet" then Base="[pet] show; hide";end
                S.SetDriver(B,(N.GetSettings().Hidden[Kind] or #B.Buttons==0) and "hide" or S.Visibility(C,Base));
            end
        end
    end
end
local function LayoutProgress(Kind)
    local B=S.Bars[Kind];if not B or not B.Active then return;end
    local F=B.Buttons[1];if InCombatLockdown() and F.IsProtected and F:IsProtected() then N.Queue();return;end
    F:ClearAllPoints();F:SetPoint("TOPLEFT",B.Frame,"TOPLEFT",4,-4);
end
function D.RefreshProgress()
    if D.Reanchoring then return;end;D.Reanchoring=true;
    for Kind in pairs(Progress) do LayoutProgress(Kind);end
    local B=S.Bars.Seats;if B and B.Active and not InCombatLockdown() then local F=B.Buttons[1];B.Frame:SetWidth(F:GetWidth()+8);B.Frame:SetHeight(F:GetHeight()+8);S.UpdateMover(B);end
    D.Reanchoring=false;
end
function D.ProgressVisibility()
    for Kind in pairs(Progress) do
        local B=S.Bars[Kind];
        if B and B.Active and B.Applied then
            local C=B.Applied;local Hide=N.GetSettings().Hidden[Kind] or C.AlwaysHide or (C.HideCombat and InCombatLockdown()) or (C.HideNoCombat and not InCombatLockdown());
            if SecureCmdOptionParse then Hide=Hide or SecureCmdOptionParse(S.Visibility(C))=="hide";end
            if Hide then B.Frame:Hide();else B.Frame:Show();end
        end
    end
end
function D.ApplyProgress()
    for Kind,Names in pairs(Progress) do
        local C=N.GetBarConfig(Kind);local F=_G[Names[1]];local B=S.Bars[Kind];
        if not C.Enabled or not F or N.BartenderOwns(Kind) then
            N.Active[Kind]=false;if B then S.Stop(Kind);for _,Node in ipairs(B.Buttons) do N.Release(Node);end;B.Buttons={};end
        else
            local Allowed=true;for _,Name in ipairs(Names) do if _G[Name] and not N.CanOwn(_G[Name]) then Allowed=false;end end
            if Allowed then
                B=S.NewBar(Kind);B.Buttons={};for _,Name in ipairs(Names) do local Node=_G[Name];if Node then Adopt(Node,B,C,true);B.Buttons[#B.Buttons+1]=Node;end end
                B.Frame:SetWidth(F:GetWidth()+8);B.Frame:SetHeight(F:GetHeight()+8);B.Frame:SetAlpha(C.Alpha);B.Frame:SetFrameStrata(C.Strata);S.Place(B.Frame,C);
                B.Active=true;B.Applied=C;N.Active[Kind]=true;LayoutProgress(Kind);S.SetDriver(B,N.GetSettings().Hidden[Kind] and "hide" or "show");S.UpdateMover(B);
            else
                N.Active[Kind]=false;if B then S.Stop(Kind);for _,Node in ipairs(B.Buttons) do N.Release(Node);end;B.Buttons={};end
            end
        end
    end
    D.ProgressVisibility();
end
function D.Status()
    local Lines={};for _,Kind in ipairs(N.DefaultKinds) do if D.Reasons[Kind] then Lines[#Lines+1]=D.Reasons[Kind];end end;return table.concat(Lines,"\n");
end
function D.HideMovers() end -- Shared unprotected movers are owned by SystemBars.
function D.UpdateMovers() end
local E=CreateFrame("Frame");
E:SetScript("OnEvent",function(Self,Event,Unit)
    if Event=="UPDATE_SHAPESHIFT_FORMS" or Event=="PLAYER_ENTERING_WORLD" then N.Queue();end
    D.ProgressVisibility();
    if Event=="UPDATE_BINDINGS" or Event=="PET_BAR_UPDATE" or (Event=="BAG_UPDATE" and N.DefaultActive.Bags) then
        Self:SetScript("OnUpdate",function(Frame)
            Frame:SetScript("OnUpdate",nil);
            for _,Kind in ipairs(N.DefaultKinds) do local B=S.Bars["Default"..Kind];if B and B.Active then
                local C=N.GetDefaultConfig(Kind);for _,W in ipairs(B.Buttons) do local R=N.Records[W];local Style=R and R.Style;if Style and Style.Hotkey and not C.Hotkeys then Style.Hotkey:Hide();end end
                if Kind=="Bags" and MainMenuBarBackpackButtonCount then
                    local Count=MainMenuBarBackpackButtonCount;
                    if C.FreeSlots then Count:Show();else Count:Hide();end
                end
            end end
        end);
    end
end);
for _,Event in ipairs({"UPDATE_SHAPESHIFT_FORMS","PLAYER_ENTERING_WORLD","UPDATE_BINDINGS","PET_BAR_UPDATE","BAG_UPDATE","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","UNIT_PET","UNIT_ENTERED_VEHICLE","UNIT_EXITED_VEHICLE"}) do E:RegisterEvent(Event);end
if hooksecurefunc and type(ReputationWatchBar_Update)=="function" then hooksecurefunc("ReputationWatchBar_Update",function() if N.Active.XP or N.Active.Reputation then D.RefreshProgress();N.Notify();end end);end
if hooksecurefunc and type(VehicleSeatIndicator_SetUpVehicle)=="function" then hooksecurefunc("VehicleSeatIndicator_SetUpVehicle",function() if N.Active.Seats then D.RefreshProgress();end end);end
if hooksecurefunc and type(UIParent_ManageFramePositions)=="function" then hooksecurefunc("UIParent_ManageFramePositions",function() if N.Active.Seats then D.RefreshProgress();end end);end
