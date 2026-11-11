-- BF-owned system bars; adoption of native widgets is a separate backend.
local Util=BFUtil;
local N=Util.BlizzardFrames;
local S={Bars={},FadeBars={}};Util.SystemBars=S;
local Fader=CreateFrame("Frame");
local Names={Pet="Pet Bar",Stance="Stance Bar",Micro="Micro Menu",Bags="Bag Bar",XP="XP Bar",Reputation="Reputation Bar",Seats="Vehicle Passengers",Passengers="BF Vehicle Passengers"};
function S.IsMover(Kind) return Kind=="XP" or Kind=="Reputation" or Kind=="Seats";end
function S.Config(B) return B.Default and N.GetDefaultConfig(B.Kind) or N.GetBarConfig(B.Kind);end
function S.Visibility(C,Base)
    if C.AlwaysHide then return "hide";end
    local Custom=C.CustomVisibility or "";local Last=string.match(Custom,"([%a]+)%s*$");
    if Custom~="" and #Custom<=1024 and not string.find(Custom,"[\r\n]") and (Last=="show" or Last=="hide") then return Custom;end
    local V={};local function Add(Flag,Condition) if Flag then V[#V+1]=Condition.." hide";end end
    Add(C.HideCombat,"[combat]");Add(C.HideNoCombat,"[nocombat]");Add(C.HidePet,"[pet]");Add(C.HideNoPet,"[nopet]");
    Add(C.HideVehicle,"[@vehicle,exists]");Add(C.HideVehicleUI,"[vehicleui]");Add(C.HidePossess,"[bonusbar:5]");
    local Stances=string.gsub(C.HideStances or "","[, ]+","/");if Stances~="" then Add(true,"[stance:"..Stances.."]");end
    V[#V+1]=Base or "show";return table.concat(V,"; ");
end
local function FadeTick(Self)
    local Now=GetTime();
    for B,Until in pairs(S.FadeBars) do
        local C=S.Config(B);
        if not C.Fade or not B.Frame:IsVisible() then S.FadeBars[B]=nil;
        elseif Now>=Until then
            B.Frame:SetAlpha(MouseIsOver and MouseIsOver(B.Frame) and not C.ClickThrough and C.Alpha or C.FadeAlpha);S.FadeBars[B]=nil;
        end
    end
    if not next(S.FadeBars) then Self:SetScript("OnUpdate",nil);end
end
function S.Hover(B,Inside)
    local C=S.Config(B);if not C.Fade then return;end
    if Inside then B.Frame:SetAlpha(C.Alpha);S.FadeBars[B]=nil;
    else S.FadeBars[B]=GetTime()+C.FadeDelay;Fader:SetScript("OnUpdate",FadeTick);end
end
local Anchors={CENTER={0,0},TOP={0,1},BOTTOM={0,-1},LEFT={-1,0},RIGHT={1,0},TOPLEFT={-1,1},TOPRIGHT={1,1},BOTTOMLEFT={-1,-1},BOTTOMRIGHT={1,-1}};
local function MoverPosition(B)
    local M=B.Mover;local X,Y=M:GetCenter();local PX,PY=UIParent:GetCenter();local C=S.Config(B);local A=Anchors[C.Anchor];
    if not X or not Y or not PX or not PY then return;end
    return math.floor(X+A[1]*M:GetWidth()/2-PX-A[1]*UIParent:GetWidth()/2+.5),math.floor(Y+A[2]*M:GetHeight()/2-PY-A[2]*UIParent:GetHeight()/2+.5);
end
function S.SaveMover(B)
    if InCombatLockdown() then return;end
    local X,Y=MoverPosition(B);if not X then return;end
    local C=S.Config(B);if X==C.X and Y==C.Y then return;end
    local Data=B.Default and N.GetSettings().DefaultBars or N.GetSettings().Bars;
    if type(Data[B.Kind])~="table" then Data[B.Kind]={};end;Data[B.Kind].X=X;Data[B.Kind].Y=Y;
    C.X=X;C.Y=Y;S.Place(B.Frame,C);
end
function S.Place(Frame,C)
    Frame:SetScale(C.Scale);Frame:ClearAllPoints();Frame:SetPoint(C.Anchor,UIParent,C.Anchor,C.X/C.Scale,C.Y/C.Scale);
end
function S.UpdateMover(B)
    local C=S.Config(B);
    if not B.Active or C.Locked or InCombatLockdown() then B.Mover:Hide();return;end
    if B.Moving then return;end
    local M=B.Mover;M:ClearAllPoints();M:SetPoint(C.Anchor,UIParent,C.Anchor,C.X,C.Y);
    M:SetWidth(B.Frame:GetWidth()*C.Scale);M:SetHeight(B.Frame:GetHeight()*C.Scale);M:Show();
end
function S.HideMovers()
    for _,B in pairs(S.Bars) do if B.Moving then B.Mover:StopMovingOrSizing();B.Moving=false;B.Mover:SetScript("OnUpdate",nil);end;B.Mover:Hide();end
end
function S.UpdateMovers() for _,B in pairs(S.Bars) do S.UpdateMover(B);end end
local BindSnippet=[[
    self:ClearBindings();
    if self:IsShown() or self:GetAttribute("bf-keep-keys") then
        for i=1,(self:GetAttribute("bf-key-count") or 0) do
            local B=self:GetFrameRef("bf-key"..i);local K=self:GetAttribute("bf-key"..i);
            local Command=self:GetAttribute("bf-command"..i);
            if K and Command then self:SetBinding(false,K,Command);
            elseif B and K then self:SetBindingClick(false,K,B:GetName(),"LeftButton");end
        end
    end
]];
function S.NewBar(Kind,Default)
    local Key=Default and "Default"..Kind or Kind;if S.Bars[Key] then return S.Bars[Key];end
    local Progress=S.IsMover(Kind) or Kind=="Passengers";
    local Root=CreateFrame("Frame","ButtonForge"..Key.."Bar",UIParent,not Progress and "SecureHandlerStateTemplate,SecureHandlerShowHideTemplate" or nil);
    local B={Kind=Kind,Key=Key,Default=Default,Frame=Root,Buttons={}};S.Bars[Key]=B;
    Root:EnableMouse(false);Root:SetClampedToScreen(true);Root:SetFrameLevel(10);
    if not Progress then Root:SetAttribute("_onshow",BindSnippet);Root:SetAttribute("_onhide","if not self:GetAttribute('bf-keep-keys') then self:ClearBindings();end");end
    local M=CreateFrame("Frame","ButtonForge"..Key.."Mover",UIParent);B.Mover=M;
    M:SetFrameStrata("FULLSCREEN_DIALOG");M:SetFrameLevel(1000);M:SetMovable(true);M:SetClampedToScreen(true);M:EnableMouse(true);
    M:SetBackdrop({bgFile="Interface\\ChatFrame\\ChatFrameBackground",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12,insets={left=3,right=3,top=3,bottom=3}});
    M:SetBackdropColor(.08,.35,.55,.45);M:SetBackdropBorderColor(.3,.8,1,1);
    local Label=M:CreateFontString(nil,"OVERLAY","GameFontNormalSmall");Label:SetPoint("BOTTOM",M,"TOP",0,3);
    Label:SetText((Default and "Blizzard " or "BF ")..(Names[Kind] or N.DefaultLabels[Kind] or Kind).." - drag; right-click to lock");
    M:RegisterForDrag("LeftButton");
    M:SetScript("OnDragStart",function(Self) if not InCombatLockdown() and not S.Config(B).Locked and B.Active then B.Moving=true;Self:StartMoving();Self:SetScript("OnUpdate",function() if not InCombatLockdown() then S.SaveMover(B);end end);end end);
    M:SetScript("OnDragStop",function(Self)
        Self:StopMovingOrSizing();Self:SetScript("OnUpdate",nil);if not B.Moving then return;end;B.Moving=false;
        if not InCombatLockdown() then S.SaveMover(B);N.Notify();end;S.UpdateMover(B);
    end);
    M:SetScript("OnMouseUp",function(Self,Button)
        if Button~="RightButton" or InCombatLockdown() then return;end
        if B.Moving then Self:StopMovingOrSizing();Self:SetScript("OnUpdate",nil);B.Moving=false;S.SaveMover(B);end
        if B.Default then N.SetDefaultConfig(Kind,{Locked=true});else N.SetBarConfig(Kind,{Locked=true});end;Self:Hide();
    end);M:Hide();return B;
end
function S.KeyLabel(Key)
    if not Key then return "";end
    local Short=string.upper(Key);for From,To in pairs({["CTRL%-"]="C-",["SHIFT%-"]="S-",["ALT%-"]="A-",NUMPAD="N",MOUSEWHEELUP="WU",MOUSEWHEELDOWN="WD",BUTTON="M",SPACE="SP"}) do Short=string.gsub(Short,From,To);end
    return Short~=Key and Short or GetBindingText(Key,"KEY_",1);
end
function S.Fonts(W,C,HotKey,Name)
    local Size=math.max(7,math.min(12,C.ButtonSize*.28));
    local function Apply(F) if not F then return;end
        local Font=F:GetFont();if Font then F:SetFont(Font,Size,"OUTLINE");end
        F:SetWidth(math.max(10,C.ButtonSize-2));F:SetHeight(Size+3);F:SetJustifyH("CENTER");
    end;Apply(HotKey or W.HotKey);Apply(Name or W.NameText);
end
function S.NewButton(B,Index,Secure)
    if B.Buttons[Index] then return B.Buttons[Index];end
    local W=CreateFrame("CheckButton","ButtonForge"..B.Key.."Button"..Index,B.Frame,Secure and "SecureActionButtonTemplate" or B.Kind=="Micro" and "ButtonForgeMicroMotionTemplate" or nil);
    W:SetID(Index);W:RegisterForClicks("LeftButtonUp","RightButtonUp");W.BFBar=B;
    W.Icon=W:CreateTexture(nil,"BACKGROUND");W.Icon:SetAllPoints(W);
    W:SetNormalTexture("Interface\\Buttons\\UI-Quickslot2");W:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress");
    W:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD");W:SetCheckedTexture("Interface\\Buttons\\CheckButtonHilight","ADD");
    W.Cooldown=CreateFrame("Cooldown",W:GetName().."Cooldown",W,"CooldownFrameTemplate");W.Cooldown:SetAllPoints(W.Icon);
    W.HotKey=W:CreateFontString(nil,"OVERLAY","GameFontNormalSmall");W.HotKey:SetPoint("TOPRIGHT",W,"TOPRIGHT",-1,-2);
    W.NameText=W:CreateFontString(nil,"OVERLAY","GameFontNormalSmall");W.NameText:SetPoint("BOTTOM",W,"BOTTOM",0,1);
    W.Auto=W:CreateTexture(nil,"OVERLAY");W.Auto:SetTexture("Interface\\Buttons\\UI-AutoCastableOverlay");W.Auto:SetBlendMode("ADD");W.Auto:Hide();
    W.AutoOn=W:CreateTexture(nil,"OVERLAY");W.AutoOn:SetTexture("Interface\\Buttons\\UI-ActionButton-Border");W.AutoOn:SetBlendMode("ADD");W.AutoOn:SetVertexColor(.2,1,.2,.65);W.AutoOn:Hide();
    W:SetScript("OnEnter",function(Self) S.Hover(B,true);if Self.Tooltip and S.Config(B).Tooltips then Self:Tooltip();end end);
    W:SetScript("OnLeave",function() GameTooltip:Hide();S.Hover(B,false);end);
    B.Buttons[Index]=W;return W;
end
function S.Style(W,C)
    local B=W.BFBar or W.BFStyleBar;
    local NativeArt=W.MicroVisual or W.Keyring or (B and B.Kind=="Micro") or (B and B.Kind=="Bags" and W==_G.KeyRingButton);
    W:SetWidth(C.ButtonSize);W:SetHeight(C.ButtonSize);W:EnableMouse(not C.ClickThrough);
    if W.BFBar then
        local Normal=W:GetNormalTexture();
        if not W.MicroVisual and not W.Keyring then
            Normal:ClearAllPoints();Normal:SetPoint("CENTER",W,"CENTER",0,-C.ButtonSize/36);Normal:SetWidth(C.ButtonSize*66/36);Normal:SetHeight(C.ButtonSize*66/36);
            Normal:SetTexCoord(0,1,0,1);
            for _,T in ipairs({W:GetPushedTexture(),W:GetHighlightTexture(),W:GetCheckedTexture()}) do T:ClearAllPoints();T:SetAllPoints(W);T:SetTexCoord(0,1,0,1);end
            for _,F in ipairs({W.Auto,W.AutoOn}) do F:ClearAllPoints();F:SetPoint("CENTER",W,"CENTER",0,0);F:SetWidth(C.ButtonSize*58/30);F:SetHeight(C.ButtonSize*58/30);end
        end
        local Checked=W:GetCheckedTexture();if Checked then Checked:SetBlendMode("ADD");end
        S.Fonts(W,C);
    end
    local Icon=W.Icon or _G[(W:GetName() or "").."Icon"] or _G[(W:GetName() or "").."IconTexture"];
    if Icon and not NativeArt then Icon:SetTexCoord(C.Zoom and .08 or 0,C.Zoom and .92 or 1,C.Zoom and .08 or 0,C.Zoom and .92 or 1);end
    if W.HotKey then if C.Hotkeys then W.HotKey:Show();else W.HotKey:Hide();end end
    if W.NameText then if C.Names then W.NameText:Show();else W.NameText:Hide();end end
    if C.ButtonFacade and B and not NativeArt and not W.BFFacadeGroup and LibStub then
        local OK,Facade=pcall(function() return LibStub("LibButtonFacade",true);end);
        if OK and Facade and Facade.Group then
            local Group=Facade:Group("ButtonForge",B.Key);
            Group:AddButton(W,{Button=W,Icon=Icon,Cooldown=W.Cooldown,HotKey=W.HotKey,Name=W.NameText});W.BFFacadeGroup=Group;
        end
    elseif (not C.ButtonFacade or NativeArt) and W.BFFacadeGroup then W.BFFacadeGroup:RemoveButton(W);W.BFFacadeGroup=nil;end
end
function S.Layout(B,C,Count,Width,Height)
    Width=Width or C.ButtonSize;if not Height then Height=C.ButtonSize;for i=1,Count do Height=math.max(Height,B.Buttons[i]:GetHeight());end end
    local Rows=math.min(C.Rows,math.max(1,Count));local Cols=math.max(1,math.ceil(Count/Rows));local ActualRows=math.max(1,math.ceil(Count/Cols));
    local DX,DY=math.max(1,Width+C.Gap),math.max(1,Height+C.Gap);
    B.Frame:SetWidth((Cols-1)*DX+Width);B.Frame:SetHeight((ActualRows-1)*DY+Height);
    B.Frame:SetAlpha(C.Alpha);B.Frame:SetFrameStrata(C.Strata);S.Place(B.Frame,C);
    for i=1,Count do
        local Col=(i-1)%Cols;local Row=math.floor((i-1)/Cols);if C.GrowLeft then Col=Cols-1-Col;end;if C.GrowUp then Row=ActualRows-1-Row;end
        local W=B.Buttons[i];local Scale=W:GetScale();W:ClearAllPoints();W:SetPoint("TOPLEFT",B.Frame,"TOPLEFT",Col*DX/Scale,-Row*DY/Scale);W:Show();
    end
    for i=Count+1,#B.Buttons do B.Buttons[i]:Hide();end
    B.Count=Count;B.Active=true;S.UpdateMover(B);if C.Fade then S.Hover(B,false);else S.FadeBars[B]=nil;end
end
function S.SetDriver(B,Driver)
    if S.IsMover(B.Kind) or B.Kind=="Passengers" then if Driver=="hide" then B.Frame:Hide();else B.Frame:Show();end;return;end
    if B.Driver~=Driver then RegisterStateDriver(B.Frame,"visibility",Driver);B.Driver=Driver;end
end
function S.ApplyKeys(B,C)
    if B.Default or S.IsMover(B.Kind) or B.Kind=="Passengers" then return;end
    B.Frame:SetAttribute("bf-keep-keys",C.AlwaysHide and true or false);
    local Count=0;
    for i=1,(B.Count or 0) do
        local W=B.Buttons[i];local Key=W.EntryKey and C.Keys[W.EntryKey];
        if Key and Key~="" then Count=Count+1;B.Frame:SetFrameRef("bf-key"..Count,W);B.Frame:SetAttribute("bf-key"..Count,Key);B.Frame:SetAttribute("bf-command"..Count,W.NativeBinding);end
    end
    B.Frame:SetAttribute("bf-key-count",Count);B.Frame:Execute(BindSnippet);
end
function S.SetKey(Kind,Entry,Key)
    if InCombatLockdown() then return false,"Set keys outside combat.";end
    Key=string.upper(string.gsub(tostring(Key or ""),"%s+",""));if #Key>64 or string.find(Key,"[^%w%p]") then return false,"Invalid key.";end
    if Key~="" then
        for _,B in pairs(Util.ActiveButtons or {}) do if B.ButtonSave and B.ButtonSave.KeyBinding==Key then return false,"That key belongs to an existing BF bar; its binding was preserved.";end end
        for _,Other in ipairs({"Pet","Stance","Micro","Bags"}) do for E,K in pairs(N.GetBarConfig(Other).Keys) do if K==Key and (Other~=Kind or E~=Entry) then return false,"That key belongs to another BF system button.";end end end
    end
    local Bars=N.GetSettings().Bars;if type(Bars[Kind])~="table" then Bars[Kind]={};end;if type(Bars[Kind].Keys)~="table" then Bars[Kind].Keys={};end
    local Value=Key~="" and Key or nil;
    if Bars[Kind].Keys[Entry]~=Value then Bars[Kind].Keys[Entry]=Value;N.Queue();end
    return true;
end
function S.Stop(Kind,Default)
    local B=S.Bars[Default and "Default"..Kind or Kind];if not B then return;end
    if not Default and not S.IsMover(B.Kind) and B.Kind~="Passengers" then
        B.Frame:SetAttribute("bf-keep-keys",false);B.Frame:SetAttribute("bf-key-count",0);B.Frame:Execute("self:ClearBindings();");
    end
    B.Active=false;S.SetDriver(B,"hide");B.Mover:Hide();S.FadeBars[B]=nil;
end
function S.Apply()
    if InCombatLockdown() then N.Queue();return;end
    if Util.OwnSystemButtons then Util.OwnSystemButtons.Apply();end
    if Util.PetBar then Util.PetBar.Apply();end
    if Util.DefaultBars then Util.DefaultBars.ApplyProgress();end
    if Util.VehicleSeats then Util.VehicleSeats.Apply();end
end
function S.Status(Kind)
    local B=S.Bars[Kind];if not B or not B.Active then return "BF "..(Names[Kind] or Kind)..": disabled.";end
    return (Names[Kind] or Kind)..": "..(S.IsMover(Kind) and "native display moved by BF" or "independent BF controls")..".";
end
