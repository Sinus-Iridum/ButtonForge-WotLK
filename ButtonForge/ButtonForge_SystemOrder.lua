-- Visual order belongs to BF, never to Blizzard's action or spellbook slots.
local Util=BFUtil;local N=Util.BlizzardFrames;local S=Util.SystemBars;
local R={};Util.SystemOrder=R;
local Watch=CreateFrame("Frame");local Cancel=CreateFrame("Frame","ButtonForgeSystemOrderCancel",UIParent);Cancel:Hide();
local MenuGuard=CreateFrame("Frame");
local function GuardMenus(Active)
    local B=S.Bars.Micro;if not B then return;end
    if Active and not InCombatLockdown() then MenuGuard:SetScript("OnUpdate",nil);B.Frame:SetAttribute("bf-order-drag",true);
    else MenuGuard:SetScript("OnUpdate",function(Self)
        Self:SetScript("OnUpdate",nil);if not R.Active and not InCombatLockdown() then B.Frame:SetAttribute("bf-order-drag",nil);end
    end);end
end
local Cleanup=CreateFrame("Frame");local Consumed={};
local function Consume(W)
    W.OrderConsumed=true;Consumed[W]=true;
    Cleanup:SetScript("OnUpdate",function(Self) Self:SetScript("OnUpdate",nil);for Button in pairs(Consumed) do Button.OrderConsumed=nil;Consumed[Button]=nil;end end);
end
UISpecialFrames=UISpecialFrames or {};table.insert(UISpecialFrames,"ButtonForgeSystemOrderCancel");
local Cue=CreateFrame("Frame",nil,UIParent);Cue:SetFrameStrata("TOOLTIP");Cue:SetFrameLevel(4970);Cue:EnableMouse(false);
local Line=Cue:CreateTexture(nil,"OVERLAY");Line:SetAllPoints(Cue);Line:SetTexture(.2,1,.6,.95);Cue:Hide();
local function Store()
    local T=N.GetSettings();if type(T.SystemOrders)~="table" then T.SystemOrders={};end;return T.SystemOrders;
end
function R.Scope(Kind)
    if Kind=="Pet" then return N.GetBarConfig("Pet").PetLayout;
    elseif Kind=="Stance" then local Name,Class=UnitClass("player");return Class or Name or "UNKNOWN";end
    return "Account";
end
function R.Entries(B,Entries)
    B.OrderScope=R.Scope(B.Kind);local All=Store();local Saved=type(All[B.Kind])=="table" and All[B.Kind][B.OrderScope];
    local Map,Result,Seen={},{},{};for _,E in ipairs(Entries) do Map[E.Key]=E;end
    if type(Saved)=="table" then for _,Key in ipairs(Saved) do if Map[Key] and not Seen[Key] then Result[#Result+1]=Map[Key];Seen[Key]=true;end end end
    for _,E in ipairs(Entries) do if not Seen[E.Key] then Result[#Result+1]=E;Seen[E.Key]=true;end end
    B.OrderEntries=Result;return Result;
end
function R.Move(B,Key,Target,After)
    if InCombatLockdown() or not B.Active or B.OrderScope~=R.Scope(B.Kind) then return false;end
    local List,Found,Destination={};for _,E in ipairs(B.OrderEntries or {}) do
        if E.Key==Key then Found=true;else List[#List+1]=E.Key;end
    end
    if not Found or Key==Target then return false;end
    for i,K in ipairs(List) do if K==Target then Destination=i+(After and 1 or 0);break;end end
    if not Destination then return false;end;table.insert(List,Destination,Key);
    local All=Store();if type(All[B.Kind])~="table" then All[B.Kind]={};end
    -- Keep absent forms/pets in their saved slots rather than forgetting them
    -- whenever a different pet, spec or form list happens to be active.
    local Old=All[B.Kind][B.OrderScope];local Present={};for _,K in ipairs(List) do Present[K]=true;end
    local Saved,Index,Seen={},1,{};
    if type(Old)=="table" then for _,K in ipairs(Old) do
        if type(K)=="string" and not Seen[K] then
            Seen[K]=true;if not Present[K] then Saved[#Saved+1]=K;else Saved[#Saved+1]=List[Index];Index=Index+1;end
        end
    end end
    while Index<=#List do Saved[#Saved+1]=List[Index];Index=Index+1;end
    All[B.Kind][B.OrderScope]=Saved;N.Queue();return true;
end
function R.Reset(Kind)
    if InCombatLockdown() then return false;end
    R.Cancel();local All=Store();if type(All[Kind])=="table" then All[Kind][R.Scope(Kind)]=nil;end;N.Queue();return true;
end
function R.Cancel()
    local A=R.Active;R.Active=nil;Watch:SetScript("OnUpdate",nil);Cue:Hide();
    if A and A.Bar.DropZone then A.Bar.DropZone:Hide();end
    Cancel:Hide();
    if BFUILib and BFUILib.IsSystemDrag and BFUILib.IsSystemDrag() then BFUILib.StopDraggingIcon();end
    GuardMenus(false);
end
Cancel:SetScript("OnHide",function() if R.Active then R.Cancel();end end);
local function AfterButton(W)
    local X=GetCursorPosition();local Center=W:GetCenter();if not Center then return true;end
    local After=X/W:GetEffectiveScale()>=Center;return S.Config(W.BFBar).GrowLeft and not After or not S.Config(W.BFBar).GrowLeft and After;
end
R.AfterButton=AfterButton;
local function Nearest(B)
    local X,Y=GetCursorPosition();local Scale=B.Frame:GetEffectiveScale();X,Y=X/Scale,Y/Scale;
    local L,T=B.Frame:GetLeft(),B.Frame:GetTop();if not L or not T or X<L-8 or X>L+B.Frame:GetWidth()+8 or Y>T+8 or Y<T-B.Frame:GetHeight()-8 then return;end
    local Best,Distance;
    for i=1,B.Count do local W=B.Buttons[i];local CX,CY=W:GetCenter();if CX and CY then
        local D=(X-CX)^2+(Y-CY)^2;if not Distance or D<Distance then Best,Distance=W,D;end
    end end
    return Best;
end
function R.Drop(W,After)
    local A=R.Active;if not A then return false;end
    if W and W.BFBar==A.Bar and not InCombatLockdown() then
        local Changed=R.Move(A.Bar,A.Key,W.OrderKey,After==nil and AfterButton(W) or After);R.Cancel();return Changed;
    end
    R.Cancel();return false;
end
function R.Finish(Source,Mouse)
    local A=R.Active;if not A then return;end
    local Target=Nearest(A.Bar);if Source then Consume(Source);end;if Target then Consume(Target);end
    if Mouse=="LeftButton" then R.Drop(Target);else R.Cancel();end
end
function R.Start(W,Command,Data,Book,Texture)
    if InCombatLockdown() or not W.OrderKey then return false;end
    local B=W.BFBar;local C=S.Config(B);
    if C.ButtonsLocked and not (IsModifiedClick and IsModifiedClick("PICKUPACTION")) then return false;end
    R.Cancel();if Util.RestorePetActionSource then Util.RestorePetActionSource();end
    if Util.ClearPetSpellDrag then Util.ClearPetSpellDrag();end;ClearCursor();BFUILib.StopDraggingIcon();
    local Art,Coords=Texture or W.Icon:GetTexture(),nil;
    if W.MicroVisual or W.Keyring then local T=W:GetNormalTexture();Art=T:GetTexture();Coords={T:GetTexCoord()};end
    BFUILib.StartDraggingIcon(Art or "Interface\\Icons\\INV_Misc_QuestionMark",W:GetWidth(),W:GetHeight(),Command or "bfsystemorder",Data or W.OrderKey,Book,Coords);
    BFUILib.SetSystemDrag(true);R.Active={Bar=B,Key=W.OrderKey,Scope=B.OrderScope};GuardMenus(true);GameTooltip:Hide();Cancel:Show();
    if not B.DropZone then
        B.DropZone=CreateFrame("Frame",nil,UIParent);local Z=B.DropZone;Z:EnableMouse(true);
        Z:SetScript("OnMouseUp",function(Self,Mouse) if Mouse=="LeftButton" then R.Drop(Nearest(B));else R.Cancel();end end);
    end
    B.DropZone:SetFrameStrata(C.Strata);B.DropZone:SetFrameLevel(math.max(0,B.Frame:GetFrameLevel()-1));B.DropZone:ClearAllPoints();B.DropZone:SetAllPoints(B.Frame);B.DropZone:Show();
    Watch:SetScript("OnUpdate",function()
        local A=R.Active;if not A then return;end
        local Foreign=GetCursorInfo();
        if InCombatLockdown() or not A.Bar.Active or not A.Bar.Frame:IsVisible() or A.Scope~=R.Scope(A.Bar.Kind) or not BFUILib.IsSystemDrag() or Foreign then R.Cancel();return;end
        local Target=Nearest(A.Bar);if not Target then Cue:Hide();return;end
        local After=AfterButton(Target);local Left=(After and S.Config(A.Bar).GrowLeft) or (not After and not S.Config(A.Bar).GrowLeft);
        Cue:ClearAllPoints();Cue:SetPoint("CENTER",Target,Left and "LEFT" or "RIGHT",0,0);Cue:SetWidth(3);Cue:SetHeight(Target:GetHeight()*Target:GetEffectiveScale()/UIParent:GetEffectiveScale());Cue:Show();
    end);return true;
end
function R.Bind(W,Key,Payload,ExternalReceive)
    W.OrderKey=Key;W.OrderPayload=Payload;W.ExternalReceive=ExternalReceive;
    if W.OrderBound then return;end;W.OrderBound=true;W:RegisterForDrag("LeftButton");
    W:SetScript("OnDragStart",function(Self)
        if Self.OrderPayload then Self.OrderPayload(Self);else R.Start(Self);end
    end);
    W:SetScript("OnReceiveDrag",function(Self)
        if R.Active then R.Drop(Self);elseif Self.ExternalReceive then Self.ExternalReceive(Self);end
    end);
    -- A drag release can be delivered to the source that captured the press.
    -- Resolve the destination under the cursor, not the callback owner.
    W:HookScript("OnMouseUp",function(Self,Mouse) R.Finish(Self,Mouse);end);
    W:HookScript("OnDragStop",function(Self) R.Finish(Self,"LeftButton");end);
    W:HookScript("PreClick",function(Self)
        if R.Active and R.Active.Bar==Self.BFBar then Consume(Self);R.Finish(Self,"LeftButton");end
        if Self.OrderConsumed and not InCombatLockdown() then
            Self.OrderTypes={};for _,K in ipairs({"type","type1","type2"}) do Self.OrderTypes[K]=Self:GetAttribute(K);Self:SetAttribute(K,nil);end
        end
    end);
    W:HookScript("PostClick",function(Self)
        if Self.OrderTypes and not InCombatLockdown() then for _,K in ipairs({"type","type1","type2"}) do Self:SetAttribute(K,Self.OrderTypes[K]);end end
        Self.OrderTypes=nil;Self.OrderConsumed=nil;
    end);
end
function R.Consumed(W) return W.OrderConsumed and true or false;end
Watch:SetScript("OnEvent",function(Self,Event,Unit)
    if Event=="PLAYER_REGEN_DISABLED" or Event=="PLAYER_ENTERING_WORLD" or (Event=="UNIT_PET" and Unit=="player") or Event=="UPDATE_SHAPESHIFT_FORMS" then R.Cancel();end
end);
for _,E in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_ENTERING_WORLD","UNIT_PET","UPDATE_SHAPESHIFT_FORMS"}) do Watch:RegisterEvent(E);end
if WorldFrame then
    WorldFrame:HookScript("OnMouseDown",function() R.Cancel();end);
    WorldFrame:HookScript("OnMouseUp",function() R.Cancel();end);
end
