-- ButtonForge native-frame visibility for WotLK 3.3.5a.
-- Retain native event handlers, anchors and action/key assignments. Only take
-- ownership of the explicitly selected frames, outside combat, and restore them.
local Util = BFUtil;
local Native = {Ready = false, Pending = false, Records = {}, Active = {}, Skipped = {}};
Util.BlizzardFrames = Native;

Native.MicroNames = {
    "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton", "QuestLogMicroButton",
    "SocialsMicroButton", "PVPMicroButton", "LFDMicroButton", "MainMenuMicroButton", "HelpMicroButton",
};
Native.Groups = {
    {Key = "Main", Label = "Main action bar", Names = {"ActionBarUpButton", "ActionBarDownButton"}, Prefix = "ActionButton", Count = 12,
        Detail = "Hide the default main action buttons and page controls. Native vehicle buttons and possess/leave controls stay available."},
    {Key = "Bonus", Label = "Stance/bonus action buttons", Prefix = "BonusActionButton", Count = 12,
        Detail = "Hide the default bonus buttons, including possession/override slots. This setting is independent of BF bars."},
    {Key = "BottomLeft", Label = "Bottom-left action bar", Names = {"MultiBarBottomLeft"}},
    {Key = "BottomRight", Label = "Bottom-right action bar", Names = {"MultiBarBottomRight"}},
    {Key = "Right", Label = "Right action bar", Names = {"MultiBarRight"}},
    {Key = "Left", Label = "Second right action bar", Names = {"MultiBarLeft"}},
    {Key = "Artwork", Label = "Bottom-bar artwork", Alpha = true, Names = {
        "MainMenuBarTexture0", "MainMenuBarTexture1", "MainMenuBarTexture2", "MainMenuBarTexture3",
        "MainMenuBarLeftEndCap", "MainMenuBarRightEndCap", "BonusActionBarTexture0", "BonusActionBarTexture1"}},
    {Key = "Pet", Label = "Default Pet Bar", Names = {"PetActionBarFrame"},
        Detail = "Hide Blizzard's Pet Bar independently of the BF Pet Bar and ordinary BF pet actions."},
    {Key = "Stance", Label = "Default Stance Bar", Names = {"ShapeshiftBarFrame"},
        Detail = "Hide the original stance/form strip. The independent BF Stance Bar has its own enable and layout controls."},
    {Key = "Micro", Label = "Default Micro Menu", Names = Native.MicroNames,
        Detail = "Hide the original menu buttons. The BF Micro Menu uses separate widgets and remains independently visible."},
    {Key = "Bags", Label = "Bag buttons and keyring", Names = {"MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot", "KeyRingButton"}},
    {Key = "XP", Label = "Experience/max-level bar", Names = {"MainMenuExpBar", "MainMenuBarMaxLevelBar", "ExhaustionTick"}},
    {Key = "Reputation", Label = "Reputation bar", Names = {"ReputationWatchBar"}},
};
Native.Groups[#Native.Groups+1]={Key="Vehicle",Label="Default vehicle action bar",Names={"VehicleMenuBarActionButtonFrame"},Detail="Hide native vehicle actions only when another action bar supplies vehicle controls."};
Native.Groups[#Native.Groups+1]={Key="Possess",Label="Default possess controls",Names={"PossessBarFrame"},Detail="Controls possession/cancel buttons independently."};
Native.Groups[#Native.Groups+1]={Key="VehicleControls",Label="Vehicle exit/pitch controls",Names={"MainMenuBarVehicleLeaveButton","VehicleMenuBarLeaveButton","VehicleMenuBarPitchUpButton","VehicleMenuBarPitchDownButton","VehicleMenuBarPitchSlider"},Detail="Hide native vehicle exit/aim controls independently. Keep equivalent controls available when using this option."};
local VehicleArt={Key="VehicleArtwork",Label="Vehicle-bar artwork",Alpha=true,Names={}};
for Layer,Count in pairs({BACKGROUND=3,BORDER=7,ARTWORK=10,OVERLAY=4}) do for i=1,Count do VehicleArt.Names[#VehicleArt.Names+1]="VehicleMenuBarArtFrame"..Layer..i;end end
Native.Groups[#Native.Groups+1]=VehicleArt;
Native.Groups[#Native.Groups+1]={Key="Seats",Label="Vehicle passenger indicator",Names={"VehicleSeatIndicator"},Detail="The native passenger map, seat tooltips and seat-selection menu. Move it in Native Movers."};
local GroupKeys = {};
for _, Group in ipairs(Native.Groups) do GroupKeys[Group.Key] = true; end
local AllowedParents = {
    UIParent = true, MainMenuBar = true, MainMenuBarArtFrame = true, BonusActionBarFrame = true,
    VehicleMenuBar = true, VehicleMenuBarArtFrame = true, MultiBarBottomLeft = true,
    MultiBarBottomRight = true, MultiBarRight = true, MultiBarLeft = true,
    PetActionBarFrame = true, ShapeshiftBarFrame = true, VehicleMenuBarActionButtonFrame = true, PossessBarFrame = true,
};
local Common = {
    Enabled=false, Locked=true, Scale=1, Alpha=1, Rows=1, Gap=4, X=0, Y=-140,
    Tooltips=true, Hotkeys=true, Names=false, Zoom=false, ClickThrough=false,
    GrowLeft=false, GrowUp=false, Fade=false, FadeAlpha=0, FadeDelay=.4,
    AlwaysHide=false, HideCombat=false, HideNoCombat=false, HidePet=false, HideNoPet=false,
    HideVehicle=false, HideVehicleUI=false, HidePossess=false, HideStances="", CustomVisibility="",
    Strata="MEDIUM", Anchor="CENTER", ButtonSize=32, ButtonsLocked=true, ButtonFacade=false,
};
local BarDefaults = {
    Stance = {X=-220,Y=-140}, Micro = {X=220,Y=-140},
    Pet = {X=0,Y=-90,HideNoPet=true,PetLayout="Hybrid",ShowPassive=false,Range=true,AutoShine=true,PetInfo=true},
    Bags = {X=220,Y=-190,OneBag=false,Keyring=true,FreeSlots=true},
    XP = {X=0,Y=-220,Scale=.6}, Reputation = {X=0,Y=-250,Scale=.6}, Seats={X=350,Y=120,Scale=1}, Passengers={X=350,Y=-10,Scale=1,SeatLayout="Map",Names=true},
};
local Bounds = {Scale={.2,4},Alpha={0,1},Rows={1,128},Gap={-30,64},X={-10000,10000},Y={-10000,10000},
    FadeAlpha={0,1},FadeDelay={0,10},ButtonSize={16,80},NumButtons={1,12}};
Native.ActionKinds={Main=true,Bonus=true,BottomLeft=true,BottomRight=true,Right=true,Left=true};
Native.DefaultKinds = {"Main","Bonus","BottomLeft","BottomRight","Right","Left","Pet","Stance","Micro","Bags","Vehicle","VehicleControls","Possess"};
Native.BarKinds = {"Pet","Stance","Micro","Bags","XP","Reputation","Seats","Passengers"};
local DefaultKinds = {};
for _,Kind in ipairs(Native.DefaultKinds) do DefaultKinds[Kind]=true; end
Native.DefaultLabels = {Main="Main action bar",Bonus="Bonus actions",BottomLeft="Bottom-left",BottomRight="Bottom-right",Right="Right bar",Left="Second right bar",Pet="Pet Bar",Stance="Stance Bar",Micro="Micro Menu",Bags="Bag Bar",Vehicle="Vehicle actions",VehicleControls="Vehicle exit/pitch",Possess="Possess controls"};
local Choices = {SeatLayout={Map=true,List=true},Strata={BACKGROUND=true,LOW=true,MEDIUM=true,HIGH=true,DIALOG=true},
    Anchor={CENTER=true,TOP=true,BOTTOM=true,LEFT=true,RIGHT=true,TOPLEFT=true,TOPRIGHT=true,BOTTOMLEFT=true,BOTTOMRIGHT=true},
    PetLayout={Hybrid=true,Spellbook=true,Native=true}};
local EventFrame = CreateFrame("Frame");

function Native.GetSettings()
    if type(ButtonForgeGlobalSettings) ~= "table" then ButtonForgeGlobalSettings = {}; end
    if type(ButtonForgeGlobalSettings.BlizzardFrames) ~= "table" then ButtonForgeGlobalSettings.BlizzardFrames = {}; end
    local Settings = ButtonForgeGlobalSettings.BlizzardFrames;
    if type(Settings.Hidden) ~= "table" then Settings.Hidden = {}; end
    if type(Settings.Bars) ~= "table" then Settings.Bars = {}; end
    if type(Settings.DefaultBars) ~= "table" then Settings.DefaultBars = {}; end
    return Settings;
end

local function Number(Value, Default, Range)
    Value = tonumber(Value);
    if not Value or Value ~= Value or Value == math.huge or Value == -math.huge then return Default; end
    return math.max(Range[1], math.min(Range[2], Value));
end

local function Defaults(Kind, IsDefault)
    if IsDefault and not DefaultKinds[Kind] then return; end
    if not IsDefault and not BarDefaults[Kind] then return; end
    local D={};for Key,Value in pairs(Common) do D[Key]=Value; end
    if not IsDefault then for Key,Value in pairs(BarDefaults[Kind]) do D[Key]=Value; end end
    if IsDefault and Kind=="Bags" then D.OneBag=false;D.Keyring=true;D.FreeSlots=true;end
    if IsDefault and Native.ActionKinds[Kind] then D.NumButtons=12;D.Grid=false;end
    return D;
end
local function Clean(Key, Value, Default)
    if Bounds[Key] then
        Value=Number(Value,Default,Bounds[Key]);if Key=="Rows" or Key=="NumButtons" then Value=math.floor(Value+.5);end
    elseif Choices[Key] then if not Choices[Key][Value] then Value=Default;end
    elseif type(Default)=="string" then
        if type(Value)~="string" then Value=Default;end
        Value=string.sub(Value,1,1024);
        if Key=="HideStances" and not string.match(Value,"^[%d/, ]*$") then Value="";end
    elseif type(Value)~="boolean" then Value=Default;end
    return Value;
end
local function GetConfig(Kind, IsDefault)
    local D=Defaults(Kind,IsDefault);if not D then return;end
    local Settings=Native.GetSettings();local Saved=(IsDefault and Settings.DefaultBars or Settings.Bars)[Kind];
    if type(Saved)~="table" then Saved={};end
    local C={};for Key,Value in pairs(D) do C[Key]=Clean(Key,Saved[Key],Value);end
    C.Keys=type(Saved.Keys)=="table" and Saved.Keys or {};
    return C;
end
function Native.GetBarConfig(Kind) return GetConfig(Kind,false);end
function Native.GetDefaultConfig(Kind) return GetConfig(Kind,true);end

function Native.Notify()
    if Util.RefreshBlizzardFramesPage then Util.RefreshBlizzardFramesPage(); end
end

function Native.Queue()
    if Native.Applying then return; end
    Native.Pending = true;
    if not Native.Ready or InCombatLockdown() then Native.Notify(); return; end
    EventFrame:SetScript("OnUpdate", function(Self)
        Self:SetScript("OnUpdate", nil);
        Native.Apply();
    end);
end

function Native.SetHidden(Key, Hidden)
    if not GroupKeys[Key] then return false; end
    Native.GetSettings().Hidden[Key] = Hidden and true or false;
    Native.Queue();
    return true;
end

local function SetConfig(Kind,Changes,IsDefault)
    local D=Defaults(Kind,IsDefault);if not D or type(Changes)~="table" then return false;end
    local Settings=Native.GetSettings();local Bars=IsDefault and Settings.DefaultBars or Settings.Bars;
    if type(Bars[Kind])~="table" then Bars[Kind]={};end
    local Changed=false;for Key,Value in pairs(Changes) do if D[Key]~=nil then local Cleaned=Clean(Key,Value,D[Key]);if Bars[Kind][Key]~=Cleaned then Bars[Kind][Key]=Cleaned;Changed=true;end end end
    if Changed then Native.Queue();end;return true;
end
function Native.SetBarConfig(Kind,Changes) return SetConfig(Kind,Changes,false);end
function Native.SetDefaultConfig(Kind,Changes) return SetConfig(Kind,Changes,true);end
function Native.ResetBar(Kind,IsDefault)
    local D=Defaults(Kind,IsDefault);if D then SetConfig(Kind,D,IsDefault);end
end

function Native.HideActionBars()
    local Hidden = Native.GetSettings().Hidden;
    for _, Key in ipairs({"Main", "Bonus", "BottomLeft", "BottomRight", "Right", "Left", "Artwork"}) do Hidden[Key] = true; end
    Native.Queue();
end

function Native.RestoreVisibility()
    local Hidden = Native.GetSettings().Hidden;
    for Key in pairs(GroupKeys) do Hidden[Key] = false; end
    Native.Queue();
end

function Native.BartenderOwns(Kind)
    local BT = _G.Bartender4;
    if type(BT) ~= "table" or type(BT.GetModule) ~= "function" then return false; end
    local Modules = {Stance = "StanceBar", Micro = "MicroMenu", Pet="PetBar", Bags="BagBar", XP = "XPBar", Reputation = "RepBar", Main="ActionBars", Bonus="ActionBars", BottomLeft="ActionBars", BottomRight="ActionBars", Right="ActionBars", Left="ActionBars", Vehicle="ActionBars", VehicleControls="Vehicle", Possess="ActionBars"};
    local Name = Modules[Kind];
    if not Name then return false; end
    local OK, Module = pcall(BT.GetModule, BT, Name, true);
    if not OK or not Module or type(Module.IsEnabled) ~= "function" then return false; end
    local Success, Enabled = pcall(Module.IsEnabled, Module);
    return Success and Enabled and true or false;
end

function Native.CanOwn(Frame)
    local Record = Native.Records[Frame];
    local Parent = Frame:GetParent();
    if Record and Parent == Record.Target then return true; end
    if not Parent then return true; end
    local Name = Parent.GetName and Parent:GetName();
    return AllowedParents[Name] == true;
end

function Native.Capture(Frame)
    local Record = Native.Records[Frame];
    if Record then return Record; end
    Record = {Parent = Frame:GetParent(), Points = {}, Scale = Frame.GetScale and Frame:GetScale() or 1,
        Level = Frame.GetFrameLevel and Frame:GetFrameLevel(), Shown = Frame:IsShown()};
    if Frame.GetNumPoints then
        for i = 1, Frame:GetNumPoints() do Record.Points[i] = {Frame:GetPoint(i)}; end
    end
    Native.Records[Frame] = Record;
    return Record;
end

function Native.Release(Frame)
    local Record = Native.Records[Frame];
    if not Record then return; end
    -- Another add-on or Blizzard can move a native frame while BF is enabled.
    -- Restore our own changes only; never overwrite a newer external owner.
    if Frame:GetParent() == Record.Target then
        if Record.Restore then Record.Restore(Frame);end
        Frame:SetParent(Record.Parent);
        if Record.Layout then
            Frame:ClearAllPoints();
            for _, Point in ipairs(Record.Points) do Frame:SetPoint(unpack(Point)); end
            Frame:SetScale(Record.Scale);
            if Record.Level then Frame:SetFrameLevel(Record.Level); end
            if Record.Shown then Frame:Show(); else Frame:Hide(); end
        end
    elseif Record.Abandon then Record.Abandon(Frame);
    end
    Native.Records[Frame] = nil;
end

local function Sink(Bonus)
    local Key = Bonus and "BonusSink" or "HiddenSink";
    if not Native[Key] then
        local Frame = CreateFrame("Frame", "ButtonForgeBlizzard"..Key, UIParent, "SecureHandlerStateTemplate");
        Frame:SetWidth(1); Frame:SetHeight(1);
        Frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0);
        RegisterStateDriver(Frame, "visibility", "hide");
        Native[Key] = Frame;
    end
    return Native[Key];
end

local AlphaRecords = {};
local MainMouse;
local MainMouseOwned = false;
local function SetHidden(Frame, Wanted, Bonus, Alpha)
    if not Frame then return; end
    if Alpha then
        if Wanted then
            if AlphaRecords[Frame] == nil then AlphaRecords[Frame] = Frame:GetAlpha(); end
            if Frame:GetAlpha() ~= 0 then Frame:SetAlpha(0); end
        elseif AlphaRecords[Frame] ~= nil then
            if Frame:GetAlpha() == 0 then Frame:SetAlpha(AlphaRecords[Frame]); end
            AlphaRecords[Frame] = nil;
        end
    elseif Wanted then
        if not Native.CanOwn(Frame) then Native.Skipped[Frame:GetName() or "frame"] = true; return; end
        local Target = Sink(Bonus);
        local Record = Native.Capture(Frame);
        Record.Target = Target;
        if Frame:GetParent() ~= Target then Frame:SetParent(Target); end
    else
        local Record = Native.Records[Frame];
        if Record and (Record.Target == Native.HiddenSink or Record.Target == Native.BonusSink) then Native.Release(Frame); end
    end
end

local function ApplyFrames()
    Native.Skipped = {};
    local Hidden = Native.GetSettings().Hidden;
    if Util.SystemBars then Util.SystemBars.Apply(); end
    if Util.DefaultBars then Util.DefaultBars.Apply(); end
    for _, Group in ipairs(Native.Groups) do
        local Wanted = Hidden[Group.Key] == true;
        local Managed = (Native.DefaultActive and Native.DefaultActive[Group.Key]) or (Group.Key == "XP" and Native.Active.XP) or (Group.Key == "Reputation" and Native.Active.Reputation) or (Group.Key=="Seats" and Native.Active.Seats);
        for _, Name in ipairs(Group.Names or {}) do
            local Frame=_G[Name];local Record=Frame and Native.Records[Frame];
            if not Managed or not Record or Record.Target==Native.HiddenSink or Record.Target==Native.BonusSink then SetHidden(Frame,Wanted,false,Group.Alpha);end
        end
        if Group.Prefix then
            for i = 1, Group.Count do SetHidden(_G[Group.Prefix..i], Wanted, Group.Key == "Bonus", false); end
        end
    end

    SetHidden(_G.MainMenuBarPageNumber, Hidden.Main == true, false, true);
    -- The empty native strip is mouse-enabled even after its artwork/buttons
    -- disappear. Leave its child controls interactive without an invisible blocker.
    if MainMenuBar then
        if Hidden.Main == true or (Native.DefaultActive and Native.DefaultActive.Main) then
            if not MainMouseOwned then MainMouse = MainMenuBar:IsMouseEnabled(); MainMouseOwned = true; end
            MainMenuBar:EnableMouse(false);
        elseif MainMouseOwned then
            if not MainMenuBar:IsMouseEnabled() then MainMenuBar:EnableMouse(MainMouse ~= nil and MainMouse ~= false and MainMouse ~= 0); end
            MainMouseOwned = false;
        end
    end
end

function Native.Apply()
    if not Native.Ready or InCombatLockdown() then Native.Pending = true; return false; end
    Native.Pending = false; Native.Applying = true;
    local OK, Error = pcall(ApplyFrames);
    Native.Applying = false;
    if not OK then Native.Pending = true; error(Error); end
    Native.Notify();
    return true;
end

function Native.Status()
    local Lines = {};
    if Native.Pending and InCombatLockdown() then Lines[#Lines+1] = "Changes will apply after combat."; end
    if Util.SystemBars then
        for _, Kind in ipairs(Native.BarKinds) do
            if Native.GetBarConfig(Kind).Enabled then Lines[#Lines+1] = Util.SystemBars.Status(Kind); end
        end
    end
    if next(Native.Skipped) then Lines[#Lines+1] = "Some selected frames belong to another add-on. Their current owner was left in control."; end
    if Util.DefaultBars then local Status=Util.DefaultBars.Status();if Status~="" then Lines[#Lines+1]=Status;end end
    if #Lines == 0 then Lines[1] = "Select the default elements to hide, or enable a BF replacement below."; end
    return table.concat(Lines, "\n");
end

EventFrame:SetScript("OnEvent", function(Self, Event, Unit)
    if Event == "PLAYER_REGEN_DISABLED" then
        if Util.SystemBars then Util.SystemBars.HideMovers(); end
        if Util.DefaultBars then Util.DefaultBars.HideMovers(); end
        Self:SetScript("OnUpdate", nil);
        return;
    end
    if Event == "PLAYER_LOGIN" or Event == "PLAYER_ENTERING_WORLD" then Native.Ready = true; end
    if (Event == "UNIT_ENTERED_VEHICLE" or Event == "UNIT_EXITED_VEHICLE") and Unit ~= "player" then return; end
    if Event == "PLAYER_REGEN_ENABLED" and not Native.Pending then
        if Util.SystemBars then Util.SystemBars.UpdateMovers(); end
        if Util.DefaultBars then Util.DefaultBars.UpdateMovers(); end
        return;
    end
    Native.Queue();
end);
for _, Event in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "DISPLAY_SIZE_CHANGED", "UPDATE_MULTI_ACTIONBAR", "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE"}) do EventFrame:RegisterEvent(Event); end
if type(hooksecurefunc) == "function" and type(VehicleMenuBar_MoveMicroButtons) == "function" then
    hooksecurefunc("VehicleMenuBar_MoveMicroButtons", Native.Queue);
end
if Util.RegisterCallback then Util.RegisterCallback(function(_, Event) if Event == "INITIALISED" then Native.Queue(); end end); end
