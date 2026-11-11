-- Independent passenger display. No VehicleSeatIndicator widgets are adopted.
local Util=BFUtil;local N=Util.BlizzardFrames;local S=Util.SystemBars;
local V={Seats={}};Util.VehicleSeats=V;
local Events=CreateFrame("Frame");local Pending=false;
local Atlas="Interface\\Vehicles\\VehicleSeats";
local function InVehicle() return UnitUsingVehicle and UnitUsingVehicle("player");end
local function Seat(ID)
    if not UnitVehicleSeatInfo then return;end
    local Control,Name,Realm,Ejectable,Switchable=UnitVehicleSeatInfo("player",ID);
    return Control,Name,Realm,Ejectable,Switchable;
end
local function CanSwitch(ID)
    local Control,Name,Realm,Ejectable,Switchable=Seat(ID);
    return InVehicle() and Switchable and CanSwitchVehicleSeat and CanSwitchVehicleSeat() and not Name;
end
local function FullName(Name,Realm) return Name and (Realm and Realm~="" and Name.."-"..Realm or Name);end
local function Tooltip(W)
    if not N.GetBarConfig("Passengers").Tooltips then return;end
    local Control,Name,Realm,Ejectable,Switchable=Seat(W.SeatID);
    GameTooltip:SetOwner(W,"ANCHOR_RIGHT");GameTooltip:SetText(FullName(Name,Realm) or "Empty seat "..W.SeatID);
    if Control=="Root" then GameTooltip:AddLine("Driver",1,.82,0);elseif Control=="Child" then GameTooltip:AddLine("Gunner / vehicle controls",1,.82,0);end
    if CanSwitch(W.SeatID) then GameTooltip:AddLine("Left-click to switch to this seat.",.5,1,.5,true);end
    if Name and CanEjectPassengerFromSeat and CanEjectPassengerFromSeat(W.SeatID) then GameTooltip:AddLine("Right-click for passenger options.",.8,.8,.8,true);end
    GameTooltip:Show();
end
local function Menu()
    if V.DropDown then return V.DropDown;end
    local D=CreateFrame("Frame","ButtonForgePassengerDropDown",UIParent,"UIDropDownMenuTemplate");V.DropDown=D;
    UIDropDownMenu_Initialize(D,function()
        local ID=D.SeatID;local Control,Name=Seat(ID);local ExpectedName=D.Occupant;local Epoch=D.Epoch;
        local Info=UIDropDownMenu_CreateInfo();Info.text=EJECT_PASSENGER or "Eject passenger";
        Info.disabled=not (InVehicle() and Name and CanEjectPassengerFromSeat and CanEjectPassengerFromSeat(ID));
        Info.func=function()
            local Control,Occupant=Seat(ID);
            -- Recheck identity and permission at the actual hardware click.
            if InVehicle() and Epoch==V.Epoch and Occupant and Occupant==ExpectedName and CanEjectPassengerFromSeat(ID) then EjectPassengerFromSeat(ID);end
        end;UIDropDownMenu_AddButton(Info);
    end,"MENU");return D;
end
local function Click(W,Mouse)
    if not InVehicle() then return;end
    local Control,Name=Seat(W.SeatID);
    if Mouse=="RightButton" then
        if Name and CanEjectPassengerFromSeat and CanEjectPassengerFromSeat(W.SeatID) then
            local D=Menu();D.SeatID=W.SeatID;D.Occupant=Name;D.Epoch=V.Epoch;ToggleDropDownMenu(1,nil,D,W:GetName(),0,-5);
        end
    elseif CanSwitch(W.SeatID) and UnitSwitchToVehicleSeat then UnitSwitchToVehicleSeat("player",W.SeatID);end
end
local function Button(B,Index)
    if B.Buttons[Index] then return B.Buttons[Index];end
    local W=CreateFrame("Button","ButtonForgePassengerButton"..Index,B.Frame);W.BFBar=B;
    W:RegisterForClicks("LeftButtonUp","RightButtonUp");
    W.BG=W:CreateTexture(nil,"BACKGROUND");W.BG:SetTexture(Atlas);W.BG:SetTexCoord(0,.1953125,0,.78125);W.BG:SetAllPoints(W);
    W.Occupant=W:CreateTexture(nil,"ARTWORK");W.Occupant:SetTexture(Atlas);W.Occupant:SetPoint("CENTER",W,"CENTER",0,0);
    W.Highlight=W:CreateTexture(nil,"HIGHLIGHT");W.Highlight:SetTexture(Atlas);W.Highlight:SetTexCoord(.390625,.4609375,0,.28125);W.Highlight:SetPoint("CENTER",W,"CENTER",0,0);W.Highlight:SetBlendMode("ADD");
    W.Label=W:CreateFontString(nil,"OVERLAY","GameFontNormalSmall");W.Label:SetJustifyH("CENTER");
    W:SetScript("OnClick",Click);
    W:SetScript("OnEnter",function(Self)
        S.Hover(B,true);Tooltip(Self);
        if CanSwitch(Self.SeatID) then local Control=Seat(Self.SeatID);SetCursor(Control=="Root" and "Interface\\CURSOR\\Driver" or Control=="Child" and "Interface\\CURSOR\\Gunner" or "Interface\\CURSOR\\vehichleCursor");end
    end);
    W:SetScript("OnLeave",function() GameTooltip:Hide();SetCursor(nil);S.Hover(B,false);end);
    B.Buttons[Index]=W;return W;
end
local function Data()
    local Entries,Background={},nil;
    if not InVehicle() then return Entries;end
    if V.IndicatorID and V.IndicatorID>0 and GetVehicleUIIndicator and GetVehicleUIIndicatorSeat then
        local OK,Texture,Count=pcall(GetVehicleUIIndicator,V.IndicatorID);
        if OK and type(Count)=="number" then
            Background=Texture;
            for i=1,math.min(8,math.max(0,Count)) do
                local Good,ID,X,Y=pcall(GetVehicleUIIndicatorSeat,V.IndicatorID,i);
                if Good and type(ID)=="number" and ID>0 then Entries[#Entries+1]={ID=ID,X=tonumber(X),Y=tonumber(Y)};end
            end
        end
    end
    -- A reload inside a vehicle need not repeat its skin event. Seat data can
    -- still provide a useful compact list without consulting the original UI.
    if #Entries==0 and UnitVehicleSeatInfo then for ID=1,8 do local Control,Name=Seat(ID);
        if Control then Entries[#Entries+1]={ID=ID};end
    end end
    return Entries,Background;
end
function V.Apply()
    local C=N.GetBarConfig("Passengers");
    if not C.Enabled then S.Stop("Passengers");N.Active.Passengers=false;return;end
    local B=S.NewBar("Passengers");local Entries,Background=Data();V.Seats=Entries;
    local Map=C.SeatLayout=="Map" and Background and #Entries>0;
    for _,E in ipairs(Entries) do if not E.X or not E.Y then Map=false;end end
    if not B.Background then B.Background=B.Frame:CreateTexture(nil,"BACKGROUND");B.Background:SetAllPoints(B.Frame);end
    B.Background:SetTexture(Map and Background or nil);
    local Width,Height=128,128;local Size=C.ButtonSize;
    if not Map then local Columns=math.max(1,math.ceil(#Entries/math.min(C.Rows,math.max(1,#Entries))));Width=Columns*math.max(80,Size+8);Height=math.max(1,math.ceil(#Entries/Columns))*(Size+24+math.max(0,C.Gap));end
    B.Frame:SetWidth(Width);B.Frame:SetHeight(Height);B.Frame:SetAlpha(C.Alpha);B.Frame:SetFrameStrata(C.Strata);S.Place(B.Frame,C);
    for i,E in ipairs(Entries) do
        local W=Button(B,i);W.SeatID=E.ID;W:SetWidth(Size);W:SetHeight(Size);W:EnableMouse(not C.ClickThrough);
        local Control,Name,Realm=Seat(E.ID);local IsPlayer=Name and Name==UnitName("player");
        W.Occupant:SetWidth(Size*10/25);W.Occupant:SetHeight(Size*10/25);
        W.Highlight:SetWidth(Size*10/25);W.Highlight:SetHeight(Size*10/25);W.Highlight:SetAlpha(CanSwitch(E.ID) and .5 or 0);
        W.Occupant:SetTexCoord(.390625,.4609375,IsPlayer and 0 or .3125,IsPlayer and .28125 or .59375);
        if Name then W.Occupant:Show();else W.Occupant:Hide();end
        W:ClearAllPoints();
        if Map then W:SetPoint("CENTER",B.Frame,"TOPLEFT",E.X*128,-E.Y*128);
        else local Cols=math.max(1,math.ceil(#Entries/math.min(C.Rows,math.max(1,#Entries))));local Col=(i-1)%Cols;local Row=math.floor((i-1)/Cols);
            if C.GrowLeft then Col=Cols-1-Col;end;if C.GrowUp then Row=math.ceil(#Entries/Cols)-1-Row;end
            W:SetPoint("TOP",B.Frame,"TOPLEFT",(Col+.5)*math.max(80,Size+8),-Row*(Size+24+math.max(0,C.Gap)));
        end
        W.Label:ClearAllPoints();W.Label:SetPoint("TOP",W,"BOTTOM",0,-2);W.Label:SetWidth(Map and 100 or math.max(78,Size+6));W.Label:SetHeight(18);
        W.Label:SetText(C.Names and (FullName(Name,Realm) or "Seat "..E.ID) or "");W:Show();
    end
    for i=#Entries+1,#B.Buttons do B.Buttons[i]:Hide();end
    B.Count=#Entries;B.Active=true;N.Active.Passengers=true;
    local Visible=#Entries>0 and SecureCmdOptionParse(S.Visibility(C))~="hide";
    S.SetDriver(B,Visible and "show" or "hide");S.UpdateMover(B);
    if C.Fade and Visible then S.Hover(B,false);end
end
local function Queue()
    if not N.GetBarConfig("Passengers").Enabled or Pending then return;end;Pending=true;
    Events:SetScript("OnUpdate",function(Self) Self:SetScript("OnUpdate",nil);Pending=false;V.Apply();end);
end
Events:SetScript("OnEvent",function(Self,Event,...)
    local Unit,Second,Third,Fourth,Fifth,Sixth=...;
    if (Event=="UNIT_FLAGS" or Event=="UNIT_AURA" or Event=="UNIT_PET") and Unit~="player" then return;end
    local VehicleEvent=Event=="UNIT_ENTERED_VEHICLE" or Event=="PLAYER_GAINS_VEHICLE_DATA" or Event=="UNIT_ENTERING_VEHICLE" or Event=="VEHICLE_PASSENGERS_CHANGED" or Event=="UNIT_EXITED_VEHICLE" or Event=="PLAYER_LOSES_VEHICLE_DATA" or Event=="PLAYER_ENTERING_WORLD";
    if not VehicleEvent then
        local B=S.Bars.Passengers;if B and B.Active then
            local C=N.GetBarConfig("Passengers");local Visible=C.Enabled and InVehicle() and (B.Count or 0)>0 and SecureCmdOptionParse(S.Visibility(C))~="hide";
            if B.Frame:IsShown()~=(Visible and true or false) then S.SetDriver(B,Visible and "show" or "hide");end
        end;return;
    end
    if (Event=="UNIT_ENTERED_VEHICLE" or Event=="UNIT_ENTERING_VEHICLE" or Event=="UNIT_EXITED_VEHICLE" or Event=="PLAYER_GAINS_VEHICLE_DATA" or Event=="PLAYER_LOSES_VEHICLE_DATA") and Unit~="player" then return;end
    if Event=="UNIT_ENTERING_VEHICLE" or Event=="UNIT_EXITED_VEHICLE" or Event=="PLAYER_GAINS_VEHICLE_DATA" or Event=="PLAYER_LOSES_VEHICLE_DATA" then V.Epoch=(V.Epoch or 0)+1;end
    if Event=="UNIT_ENTERED_VEHICLE" then V.IndicatorID=tonumber(Sixth);
    elseif Event=="PLAYER_GAINS_VEHICLE_DATA" then V.IndicatorID=tonumber(Second);
    elseif Event=="UNIT_EXITED_VEHICLE" or Event=="PLAYER_LOSES_VEHICLE_DATA" or Event=="PLAYER_ENTERING_WORLD" then V.IndicatorID=nil;end
    Queue();
end);
for _,Event in ipairs({"UNIT_ENTERED_VEHICLE","PLAYER_GAINS_VEHICLE_DATA","UNIT_ENTERING_VEHICLE","VEHICLE_PASSENGERS_CHANGED","UNIT_EXITED_VEHICLE","PLAYER_LOSES_VEHICLE_DATA","PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","UPDATE_SHAPESHIFT_FORM","UNIT_PET","UNIT_AURA","UNIT_FLAGS","UPDATE_BONUS_ACTIONBAR","UPDATE_VEHICLE_ACTIONBAR","PLAYER_TARGET_CHANGED","MODIFIER_STATE_CHANGED"}) do Events:RegisterEvent(Event);end
