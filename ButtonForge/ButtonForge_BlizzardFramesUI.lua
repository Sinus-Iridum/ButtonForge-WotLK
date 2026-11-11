-- Organized, on-demand native/BF system options. Default visibility is independent.
local Util=BFUtil;local N=Util.BlizzardFrames;local S=Util.SystemBars;
local Labels={Pet="Pet Bar",Stance="Stance Bar",Micro="Micro Menu",Bags="Bag Bar",XP="XP Bar",Reputation="Reputation Bar",Seats="Vehicle Passengers",Passengers="BF Vehicle Passengers"};
function Util.BuildBlizzardFramesPage(Page,H)
    if Page.BFNativeControls then return;end
    local UI={Sub="Visibility",Pages={},Hidden={},Bars={},OwnKind="Pet",DefaultKind="Main"};Page.BFNativeControls=UI;
    local Scroll=Page:GetParent();local Outer=Scroll and Scroll:GetParent();local HeaderParent=Outer or Page;
    local Header=CreateFrame("Frame",nil,HeaderParent);Header:SetPoint("TOPLEFT",HeaderParent,"TOPLEFT",0,0);Header:SetWidth(800);Header:SetHeight(80);
    if Scroll and Outer and Scroll.SetVerticalScroll then
        Scroll:ClearAllPoints();Scroll:SetPoint("TOPLEFT",Outer,"TOPLEFT",0,-84);Scroll:SetPoint("BOTTOMRIGHT",Outer,"BOTTOMRIGHT",-24,0);
    end
    H.Label(Header,"Blizzard & ButtonForge bar systems",0,0,"GameFontNormalLarge");
    H.Label(Header,"Independent default and BF controls. Account-wide settings; XP/reputation retain their native displays.",0,-25,"GameFontDisableSmall",726);
    local Refresh;
    local function Message(Text) UI.Message=Text;if Refresh then Refresh();end end
    local function Set(Kind,Key,Value,Default)
        local Data={};Data[Key]=Value;if Default then N.SetDefaultConfig(Kind,Data);else N.SetBarConfig(Kind,Data);end
    end
    local function Drop(Parent,Name,Width,X,Y,Items,Get,SetValue)
        return H.DropDown(Parent,"ButtonForgeSystems"..Name,Width,X,Y,Items,Get,SetValue);
    end
    local function Status(Parent) local T=H.Label(Parent,"",0,-58,"GameFontHighlightSmall",726);T:SetHeight(46);T:SetJustifyV("TOP");return T;end
    local function PendingText(Text) return N.Pending and InCombatLockdown() and Text.."\nChanges will apply after combat." or Text;end
    local function ImmediateNumber(Edit,Read,Write)
        Edit:SetScript("OnEditFocusGained",function(Self)
            if Self.BFInactive then Self:ClearFocus();return;end
            Self:SetBackdropBorderColor(1,.82,0,1);Self:HighlightText(0,0);Self:SetCursorPosition(0);
        end);
        Edit:SetScript("OnTextChanged",function(Self,UserInput)
            if not UserInput or Self.BFInactive then return;end
            local Value=tonumber(Self:GetText());if Value and Value==Value and Value~=math.huge and Value~=-math.huge then Write(Value);end
        end);
        Edit:HookScript("OnEditFocusLost",function(Self) Self:SetText(tostring(Read() or ""));end);
    end
    local function BuildVisibility(F)
        F.Status=H.Label(F,"Hide choices remain editable even when BF bars are enabled.",0,0,"GameFontHighlightSmall",726);
        H.Button(F,"Hide standard bars",156,0,-34,function() N.HideActionBars();for _,Key in ipairs({"Pet","Stance","Micro","Bags"}) do N.SetHidden(Key,true);end end);
        H.Button(F,"Hide all bar frames",156,164,-34,function() for _,G in ipairs(N.Groups) do if G.Key~="XP" and G.Key~="Reputation" and G.Key~="Seats" then N.SetHidden(G.Key,true);end end end);
        H.Button(F,"Restore visibility",148,328,-34,function() N.RestoreVisibility();end);
        H.Button(F,"Reapply",88,484,-34,function() N.Queue();end);
        H.Label(F,"Hide all includes vehicle/possession controls. Keep another vehicle/control action bar available for those encounters.",0,-70,"GameFontDisableSmall",726);
        for i,G in ipairs(N.Groups) do
            local Key=G.Key;local Col=(i-1)%2;local Row=math.floor((i-1)/2);
            local CB=H.Check(F,"Hide "..G.Label,Col*370,-110-Row*34,function(Self) N.SetHidden(Key,Self:GetChecked());end);
            H.Tooltip(CB,"Blizzard frame visibility",(G.Detail or G.Label).."\nOnly controls Blizzard widgets, not Bartender's separate widgets. Independent of BF bar enable settings.");UI.Hidden[Key]=CB;
        end
        F.Refresh=function() for Key,CB in pairs(UI.Hidden) do CB:SetChecked(N.GetSettings().Hidden[Key]==true);CB:Enable();end end;
        F.Height=470;
    end
    local function BuildEditor(F,Default,Progress)
        local Ctl={Fields={},Checks={},Default=Default};F.Controls=Ctl;
        local function Kind() return Progress and UI.ProgressKind or Default and UI.DefaultKind or UI.OwnKind;end
        local function Config() return Default and N.GetDefaultConfig(Kind()) or N.GetBarConfig(Kind());end
        local function Choices()
            local Result={};for _,K in ipairs(Progress and {"XP","Reputation"} or Default and N.DefaultKinds or {"Pet","Stance","Micro","Bags","Passengers"}) do Result[#Result+1]=(Default and N.DefaultLabels[K] or Labels[K]);end;return Result;
        end
        H.Label(F,Default and "Customize original Blizzard buttons" or "Configure independent ButtonForge widgets",0,0,"GameFontNormalLarge");
        Ctl.Select=Drop(F,Default and "DefaultKind" or Progress and "ProgressKind" or "OwnKind",238,-16,-20,Choices,
            function() return Default and N.DefaultLabels[Kind()] or Labels[Kind()];end,function(Value)
                for _,K in ipairs(Progress and {"XP","Reputation"} or Default and N.DefaultKinds or {"Pet","Stance","Micro","Bags","Passengers"}) do
                    if Value==(Default and N.DefaultLabels[K] or Labels[K]) then if Progress then UI.ProgressKind=K;elseif Default then UI.DefaultKind=K;else UI.OwnKind=K;end;end
                end;for _,Edit in pairs(Ctl.Fields) do Edit:ClearFocus();end;Ctl.KeyEntry=nil;Ctl.KeyLabel=nil;if Ctl.KeyBox then Ctl.KeyBox:SetText("");end;UI.Message=nil;F.Refresh();
            end);
        Ctl.Enabled=H.Check(F,Default and "Customize this default bar" or Progress and "Move this native display" or "Enable this BF bar",320,-18,function(Self) Set(Kind(),"Enabled",Self:GetChecked() and true or false,Default);end);
        Ctl.Status=Status(F);
        local P=H.Panel(F,"Style, layout and movement",0,-110,726,590);
        local Checks={{"Locked","Lock position",12,-28},{"ButtonsLocked","Lock action dragging",372,-28},{"Tooltips","Show tooltips",12,-60},{"Hotkeys","Show key labels",372,-60},
            {"Names","Show button names",12,-92},{"Zoom","Zoom/crop icons",372,-92},{"ClickThrough","Click-through",12,-124},{"Fade","Fade on mouse leave",372,-124},
            {"GrowLeft","Grow horizontally left",12,-460},{"GrowUp","Grow vertically up",372,-460}};
        for _,Def in ipairs(Checks) do
            local Key=Def[1];Ctl.Checks[Key]=H.Check(P,Def[2],Def[3],Def[4],function(Self) Set(Kind(),Key,Self:GetChecked() and true or false,Default);end);
        end
        Ctl.OneBag=H.Check(P,"One bag button",12,-155,function(Self) Set(Kind(),"OneBag",Self:GetChecked() and true or false,Default);end);
        Ctl.Keyring=H.Check(P,"Show keyring",252,-155,function(Self) Set(Kind(),"Keyring",Self:GetChecked() and true or false,Default);end);
        Ctl.FreeSlots=H.Check(P,"Show free slots",492,-155,function(Self) Set(Kind(),"FreeSlots",Self:GetChecked() and true or false,Default);end);
        if not Default then Ctl.SeatLayout=Drop(P,"SeatLayout",210,-4,-150,function() return {"Map","List"};end,function() return Config().SeatLayout;end,function(Value) Set(Kind(),"SeatLayout",Value,false);end);end
        if Default then
            Ctl.CountLabel=H.Label(P,"Buttons (1-12)",12,-150,"GameFontNormalSmall");Ctl.Fields.NumButtons=H.Edit(P,104,150,-150,false);
            ImmediateNumber(Ctl.Fields.NumButtons,function() return Config().NumButtons;end,function(Value) Set(Kind(),"NumButtons",Value,true);end);
            Ctl.Grid=H.Check(P,"Show empty button grid",372,-150,function(Self) Set(Kind(),"Grid",Self:GetChecked() and true or false,true);end);
        end
        local Defs={{"Rows","Rows",12,-196},{"Gap","Spacing (-30 to 64)",372,-196},{"Scale","Scale (0.2-4)",12,-240},{"Alpha","Opacity (0-1)",372,-240},
            {"X","X offset",12,-284},{"Y","Y offset",372,-284},{"FadeAlpha","Faded opacity",12,-328},{"FadeDelay","Fade delay (seconds)",372,-328},{"ButtonSize","Button size",12,-372}};
        for _,Def in ipairs(Defs) do
            local Key=Def[1];H.Label(P,Def[2],Def[3],Def[4],"GameFontNormalSmall");local Edit=H.Edit(P,142,Def[3],Def[4]-18,false);Ctl.Fields[Key]=Edit;
            ImmediateNumber(Edit,function() return Config()[Key];end,function(Value) Set(Kind(),Key,Value,Default);end);
        end
        Ctl.Checks.ButtonFacade=H.Check(P,"ButtonFacade skin (if loaded)",372,-376,function(Self) Set(Kind(),"ButtonFacade",Self:GetChecked() and true or false,Default);end);
        Ctl.Anchor=Drop(P,(Default and "Default" or Progress and "Progress" or "Own").."Anchor",180,-4,-414,
            function() return {"CENTER","TOP","BOTTOM","LEFT","RIGHT","TOPLEFT","TOPRIGHT","BOTTOMLEFT","BOTTOMRIGHT"};end,function() return Config().Anchor;end,function(Value) Set(Kind(),"Anchor",Value,Default);end);
        Ctl.Strata=Drop(P,(Default and "Default" or Progress and "Progress" or "Own").."Strata",180,356,-414,
            function() return {"BACKGROUND","LOW","MEDIUM","HIGH","DIALOG"};end,function() return Config().Strata;end,function(Value) Set(Kind(),"Strata",Value,Default);end);
        H.Button(P,"Center",96,12,-506,function() local V={X=0,Y=0,Anchor="CENTER"};if Default then N.SetDefaultConfig(Kind(),V);else N.SetBarConfig(Kind(),V);end end);
        H.Button(P,"Reset bar",104,118,-506,function() N.ResetBar(Kind(),Default);end);
        H.Label(P,"Numbers apply as you type. Unlocked outlines capture the mouse; right-click an outline to lock it.",12,-540,"GameFontDisableSmall",690);
        H.Label(P,Progress and "Native artwork/width/data stay intact; scale and position move the original display."
            or Default and "Original widgets retain their native actions. Disable customization to restore their original layout."
            or "New BF widgets; native and Bartender bars can remain visible independently.",12,-570,"GameFontDisableSmall",690);
        local V=H.Panel(F,"Visibility conditions",0,-724,726,310);Ctl.Visibility={};
        local Flags={{"AlwaysHide","Always hide"},{"HideCombat","Hide in combat"},{"HideNoCombat","Hide outside combat"},{"HidePet","Hide with pet"},{"HideNoPet","Hide without pet"},{"HideVehicle","Hide in a vehicle"},{"HideVehicleUI","Hide with vehicle UI"},{"HidePossess","Hide while possessing"}};
        for i,Def in ipairs(Flags) do local Key=Def[1];Ctl.Visibility[Key]=H.Check(V,Def[2],12+((i-1)%2)*360,-28-math.floor((i-1)/2)*32,function(Self) Set(Kind(),Key,Self:GetChecked() and true or false,Default);end);end
        H.Label(V,"Hide stance numbers (e.g. 1/3)",12,-170,"GameFontNormalSmall");Ctl.Fields.HideStances=H.Edit(V,300,12,-188,false);
        H.Label(V,"Custom visibility condition (overrides presets; end with show or hide)",12,-228,"GameFontNormalSmall");Ctl.Fields.CustomVisibility=H.Edit(V,680,12,-246,false);
        H.Button(V,"Apply conditions",130,548,-278,function() local T={HideStances=Ctl.Fields.HideStances:GetText(),CustomVisibility=Ctl.Fields.CustomVisibility:GetText()};if Default then N.SetDefaultConfig(Kind(),T);else N.SetBarConfig(Kind(),T);end end);
        if not Default and not Progress then
            Ctl.BindKeys=H.Button(F,"Bind keys",108,578,-20,function()
                local OK,Why=BFKeyBinder.ShowSystemBindingMode();if not OK then Message(Why);end
            end);
            H.Tooltip(Ctl.BindKeys,"Bind BF buttons","Hover a Pet, Stance, Micro Menu or Bag button and press a key. Right-click clears its BF key. Escape finishes.");
            Ctl.KeyHeading=H.Label(F,"Per-button bindings",0,-1064,"GameFontNormalLarge");
            local function Entries()
                local Result={};local B=S.Bars[Kind()];if B then for i=1,(B.Count or 0) do local W=B.Buttons[i];Result[#Result+1]=i..": "..(W.Label or W.FormName or W.EntryKey or "Button");end end;return Result;
            end
            Ctl.KeySlot=Drop(F,"BindingSlot",300,-16,-1088,Entries,function() return Ctl.KeyLabel;end,function(Value)
                Ctl.KeyLabel=Value;local Index=tonumber(string.match(Value,"^(%d+):"));local B=S.Bars[Kind()];Ctl.KeyEntry=B and B.Buttons[Index] and B.Buttons[Index].EntryKey;
                H.SetEdit(Ctl.KeyBox,Ctl.KeyEntry and Config().Keys[Ctl.KeyEntry] or "");
            end);
            Ctl.KeyBox=H.Edit(F,160,340,-1090,false);
            Ctl.SetKey=H.Button(F,"Set key",88,510,-1090,function() if Ctl.KeyEntry then local OK,Why=S.SetKey(Kind(),Ctl.KeyEntry,Ctl.KeyBox:GetText());Message(Why or (OK and "Key saved." or "Key not saved."));end end);
            Ctl.ClearKey=H.Button(F,"Clear",80,606,-1090,function() if Ctl.KeyEntry then local OK,Why=S.SetKey(Kind(),Ctl.KeyEntry,"");Message(Why or (OK and "Key cleared." or "Key not cleared."));if OK then H.SetEdit(Ctl.KeyBox,"");end end end);
            Ctl.KeyHint=H.Label(F,"Use names such as CTRL-G or F5. Existing ordinary BF bindings are preserved. Native stance/pet bindings still work.",0,-1132,"GameFontDisableSmall",726);
            Ctl.Arrange=H.Button(F,"Arrange buttons",144,0,-1180,function()
                if InCombatLockdown() then Message("Arrange buttons outside combat.");return;end
                N.SetBarConfig(Kind(),{Locked=true,ButtonsLocked=false,ClickThrough=false});Message("Drag a button to the green insertion line. Escape cancels. Lock action dragging when finished.");
            end);
            Ctl.ResetOrder=H.Button(F,"Reset button order",148,154,-1180,function() Util.SystemOrder.Reset(Kind());end);
            Ctl.ArrangeHint=H.Label(F,"Arrange locks the position and unlocks button order. Dragging inserts instead of swapping. Pet Alt-drag exports native actions; bag Ctrl-drag picks up an equipped bag. Stance orders are saved per class; pet orders per layout mode.",0,-1220,"GameFontDisableSmall",726);
            Ctl.PassengerHint=H.Label(F,"Map uses the vehicle's seat coordinates. List uses rows and growth direction. Seat positions retain their vehicle meaning. Left-click an available empty seat to switch; right-click a passenger for permitted options. The original passenger mover remains in Native Movers.",0,-1064,"GameFontDisableSmall",726);
        end
        F.Refresh=function()
            local C=Config();Ctl.Enabled:SetChecked(C.Enabled);
            local Blocked=Default and (N.BartenderOwns(Kind()) or Util.DefaultBars.Reasons[Kind()]~=nil);
            Ctl.Status:SetText(PendingText(UI.Message or (Default and (Util.DefaultBars.Reasons[Kind()] or (Blocked and "Bartender owns these native widgets; release its matching module to customize them. BF Bars are separate." or not C.Enabled and "Enable 'Customize this default bar' to apply these settings." or "Default visibility is independent. Customization uses the original Blizzard buttons.")) or S.Status(Kind()))));
            for Key,CB in pairs(Ctl.Checks) do CB:SetChecked(C[Key]);end;for Key,CB in pairs(Ctl.Visibility) do CB:SetChecked(C[Key]);end
            for _,Group in ipairs({Ctl.Checks,Ctl.Visibility}) do for _,CB in pairs(Group) do if Blocked then CB:Disable();else CB:Enable();end end end
            for _,Key in ipairs({"OneBag","Keyring","FreeSlots","Grid"}) do local CB=Ctl[Key];if CB then if Blocked then CB:Disable();else CB:Enable();end end end
            for _,Drop in ipairs({Ctl.Anchor,Ctl.Strata}) do local Button=_G[Drop:GetName().."Button"];Drop:SetAlpha(Blocked and .45 or 1);if Button then if Blocked then Button:Disable();else Button:Enable();end end end
            for _,Edit in pairs(Ctl.Fields) do Edit.BFInactive=Blocked;Edit:EnableMouse(not Blocked);Edit:SetAlpha(Blocked and .45 or 1);end
            for Key,Edit in pairs(Ctl.Fields) do H.SetEdit(Edit,tostring(C[Key] or ""));end
            local Bags=Kind()=="Bags";for _,Key in ipairs({"OneBag","Keyring","FreeSlots"}) do local CB=Ctl[Key];if Bags then CB:Show();CB:SetChecked(C[Key]);else CB:Hide();end end
            if Default then for _,W in ipairs({Ctl.CountLabel,Ctl.Fields.NumButtons,Ctl.Grid}) do if N.ActionKinds[Kind()] then W:Show();else W:Hide();end end;Ctl.Grid:SetChecked(C.Grid);end
            for _,Key in ipairs({"Zoom","ButtonFacade"}) do if Kind()=="Micro" then Ctl.Checks[Key]:Hide();else Ctl.Checks[Key]:Show();end end
            if UIDropDownMenu_SetText then UIDropDownMenu_SetText(Ctl.Select,Default and N.DefaultLabels[Kind()] or Labels[Kind()]);UIDropDownMenu_SetText(Ctl.Anchor,C.Anchor);UIDropDownMenu_SetText(Ctl.Strata,C.Strata);end
            if Ctl.KeySlot then UIDropDownMenu_SetText(Ctl.KeySlot,Ctl.KeyLabel or "Choose a button");end
            if Ctl.SeatLayout then if Kind()=="Passengers" then Ctl.SeatLayout:Show();UIDropDownMenu_SetText(Ctl.SeatLayout,C.SeatLayout);else Ctl.SeatLayout:Hide();end end
            if Ctl.Arrange then
                local Passengers=Kind()=="Passengers";
                for _,W in ipairs({Ctl.BindKeys,Ctl.Arrange,Ctl.ResetOrder,Ctl.KeySlot,Ctl.KeyBox,Ctl.KeyHeading,Ctl.KeyHint,Ctl.SetKey,Ctl.ClearKey,Ctl.ArrangeHint,Ctl.Checks.ButtonsLocked,Ctl.Checks.Hotkeys}) do if Passengers then W:Hide();else W:Show();end end
                if Passengers then Ctl.PassengerHint:Show();Ctl.Checks.Zoom:Hide();Ctl.Checks.ButtonFacade:Hide();else Ctl.PassengerHint:Hide();end
            end
        end;F.Height=(Default or Progress) and 1050 or 1310;
    end
    local function BuildProgress(F)
        UI.ProgressKind=UI.ProgressKind or "XP";local Ctl={Fields={}};F.Controls=Ctl;
        local function Config() return N.GetBarConfig(UI.ProgressKind);end
        H.Label(F,"Move native XP, reputation and vehicle passenger displays",0,0,"GameFontNormalLarge");
        Ctl.Select=Drop(F,"ProgressKind",238,-16,-28,function() return {Labels.XP,Labels.Reputation,Labels.Seats};end,function() return Labels[UI.ProgressKind];end,
            function(Value) UI.ProgressKind=Value==Labels.XP and "XP" or Value==Labels.Seats and "Seats" or "Reputation";for _,Edit in pairs(Ctl.Fields) do Edit:ClearFocus();end;F.Refresh();end);
        Ctl.Enabled=H.Check(F,"Move this native display",320,-26,function(Self) Set(UI.ProgressKind,"Enabled",Self:GetChecked() and true or false,false);end);
        Ctl.Status=Status(F);
        local Panel=H.Panel(F,"Position and appearance",0,-120,726,310);
        Ctl.Locked=H.Check(Panel,"Lock position",12,-26,function(Self) Set(UI.ProgressKind,"Locked",Self:GetChecked() and true or false,false);end);
        for i,Def in ipairs({{"Scale","Scale (0.2-4)"},{"Alpha","Opacity (0-1)"},{"X","X offset"},{"Y","Y offset"}}) do
            local X=12+((i-1)%2)*360;local Y=-70-math.floor((i-1)/2)*50;
            local Key=Def[1];H.Label(Panel,Def[2],X,Y,"GameFontNormalSmall");local Edit=H.Edit(Panel,160,X,Y-18,false);Ctl.Fields[Key]=Edit;
            ImmediateNumber(Edit,function() return Config()[Key];end,function(Value) Set(UI.ProgressKind,Key,Value,false);end);
        end
        Ctl.Anchor=Drop(Panel,"ProgressAnchor",180,-4,-178,function() return {"CENTER","TOP","BOTTOM","LEFT","RIGHT","TOPLEFT","TOPRIGHT","BOTTOMLEFT","BOTTOMRIGHT"};end,
            function() return Config().Anchor;end,function(Value) Set(UI.ProgressKind,"Anchor",Value,false);end);
        Ctl.Strata=Drop(Panel,"ProgressStrata",180,356,-178,function() return {"BACKGROUND","LOW","MEDIUM","HIGH","DIALOG"};end,
            function() return Config().Strata;end,function(Value) Set(UI.ProgressKind,"Strata",Value,false);end);
        H.Button(Panel,"Center",96,12,-230,function() N.SetBarConfig(UI.ProgressKind,{X=0,Y=0,Anchor="CENTER"});end);
        H.Button(Panel,"Reset display",112,118,-230,function() N.ResetBar(UI.ProgressKind);end);
        H.Label(Panel,"Numbers apply as you type. Right-click an unlocked outline to lock it.",12,-274,"GameFontDisableSmall",690);
        H.Label(F,"The native displays keep their data and interactions: rested XP, watched reputation, and vehicle occupants, seat tooltips and seat-selection menus. Passenger content appears only when the vehicle supplies it; unlock to place its outline beforehand.",0,-464,"GameFontHighlightSmall",726);
        H.Label(F,"Use Visibility to hide a display independently. Bartender's matching XP/Rep module must release those original frames before BF can move them.",0,-532,"GameFontDisableSmall",726);
        F.Refresh=function()
            local C=Config();Ctl.Enabled:SetChecked(C.Enabled);Ctl.Locked:SetChecked(C.Locked);Ctl.Status:SetText(PendingText(N.BartenderOwns(UI.ProgressKind) and "Bartender manages this native display. Release its matching module and reload." or S.Status(UI.ProgressKind)));
            for K,E in pairs(Ctl.Fields) do H.SetEdit(E,tostring(C[K]));end
            UIDropDownMenu_SetText(Ctl.Select,Labels[UI.ProgressKind]);UIDropDownMenu_SetText(Ctl.Anchor,C.Anchor);UIDropDownMenu_SetText(Ctl.Strata,C.Strata);
        end;F.Height=590;
    end
    local function BuildPet(F)
        local P=Util.PetBar;
        H.Label(F,"Pet workshop",0,0,"GameFontNormalLarge");F.Status=H.Label(F,"",0,-28,"GameFontHighlightSmall",726);F.Status:SetHeight(58);
        F.Mode=Drop(F,"PetMode",240,-16,-94,function() return {"Hybrid","Spellbook","Native"};end,function() return N.GetBarConfig("Pet").PetLayout;end,function(Value) N.SetBarConfig("Pet",{PetLayout=Value});end);
        H.Label(F,"Hybrid = ten native-compatible slots plus extra learned spells. Spellbook = commands and the whole learned book. Native = ten slots.",0,-136,"GameFontDisableSmall",726);
        F.Checks={};for i,Def in ipairs({{"Range","API-reported range coloring"},{"AutoShine","Animate autocast indicator"},{"PetInfo","Pet name/health/power/happiness"},{"ShowPassive","Display passive spells (read-only)"}}) do
            local Key=Def[1];F.Checks[Key]=H.Check(F,Def[2],((i-1)%2)*370,-184-math.floor((i-1)/2)*34,function(Self) Set("Pet",Key,Self:GetChecked() and true or false,false);end);
        end
        local BookMap,PinMap={},{};
        F.Book=Drop(F,"PetBook",430,-16,-286,function()
            P.Scan();BookMap={};local R={};for _,E in ipairs(P.Book) do local L=E.NameRank..(E.Passive and " [passive]" or "");BookMap[L]=E.Key;R[#R+1]=L;end;return R;
        end,function() return UI.BookLabel;end,function(Value) UI.BookLabel=Value;UI.BookKey=BookMap[Value];end);
        H.Button(F,"Pin ability",114,454,-288,function() if UI.BookKey then if P.Pin(UI.BookKey) then Message("Ability pinned; it will remain identifiable when unavailable.");else Message("Only learned active abilities can be pinned.");end end end);
        F.Pin=Drop(F,"PetPins",430,-16,-344,function()
            PinMap={};local R={};for _,E in ipairs(N.GetSettings().PetPinned or {}) do if type(E)=="table" then local L=E.NameRank or E.Name or E.Key;PinMap[L]=E.Key;R[#R+1]=L;end end;return R;
        end,function() return UI.PinLabel;end,function(Value) UI.PinLabel=Value;UI.PinKey=PinMap[Value];end);
        H.Button(F,"Remove pin",114,454,-346,function() if UI.PinKey then P.Unpin(UI.PinKey);UI.PinLabel=nil;end end);
        H.Button(F,"Pin up",98,0,-400,function() if UI.PinKey then P.MovePin(UI.PinKey,-1);end end);
        H.Button(F,"Pin down",98,106,-400,function() if UI.PinKey then P.MovePin(UI.PinKey,1);end end);
        H.Button(F,"Refresh book",110,212,-400,function() P.Scan();F.Refresh();end);
        H.Button(F,"Pet spellbook key",152,330,-400,function()
            local Key=GetBindingKey("TOGGLEPETBOOK");
            Message(Key and ("Open the pet spellbook with "..GetBindingText(Key,"KEY_",1)..". This uses Blizzard's native keybinding.")
                or "Open Spellbook through the Micro Menu or its normal key, then select Pet. You can also assign Toggle Pet Spellbook in Key Bindings.");
        end);
        F.Arrange=H.Button(F,"Arrange pet buttons",158,0,-448,function()
            if InCombatLockdown() then Message("Arrange buttons outside combat.");return;end
            N.SetBarConfig("Pet",{Locked=true,ButtonsLocked=false,ClickThrough=false});Message("Drag Huddle after the last button; the green line shows where it will go. No pins are created.");
        end);
        F.ClearPins=H.Button(F,"Clear all pins",118,168,-448,function() if P.ClearPins() then UI.PinKey=nil;UI.PinLabel=nil;Message("Pins cleared. Undo clear pins restores them.");end end);
        F.UndoPins=H.Button(F,"Undo clear pins",130,296,-448,function() if P.UndoClearPins() then Message("Previous pins restored.");end end);
        H.Button(F,"Reset pet order",130,436,-448,function() Util.SystemOrder.Reset("Pet");end);
        H.Label(F,"Drag owned buttons to the green insertion line to reorder. Spellbook, Hybrid and Native keep separate orders. Pin ability is explicit: dragging never adds pins. Alt-drag exports a native pet action or ability to other bars.",0,-500,"GameFontHighlightSmall",726);
        H.Label(F,"The server still controls learned abilities, targets, cooldowns, resources and pet ownership. During combat, the compatibility slots stay live; additions/reconfiguration wait until combat ends.",0,-570,"GameFontDisableSmall",726);
        F.Refresh=function()
            if P.Dirty then P.Scan();end;local Active=0;for _,E in ipairs(P.Book) do if not E.Passive then Active=Active+1;end end
            F.Status:SetText((UnitName("pet") or "No pet")..": "..#P.Book.." spellbook entries, "..Active.." active abilities. Native action slots: "..(NUM_PET_ACTION_SLOTS or 10)..".\n"..(UI.Message or "Pins preserve ability identity across pet changes; unavailable pins show saved information."));
            local C=N.GetBarConfig("Pet");for Key,CB in pairs(F.Checks) do CB:SetChecked(C[Key]);end
            UIDropDownMenu_SetText(F.Mode,C.PetLayout);UIDropDownMenu_SetText(F.Book,UI.BookLabel or "Choose a learned ability");UIDropDownMenu_SetText(F.Pin,UI.PinLabel or "Choose a pinned ability");
        end;F.Height=660;
    end
    local Builders={Visibility=BuildVisibility,Blizzard=function(F) BuildEditor(F,true,false);end,ButtonForge=function(F) BuildEditor(F,false,false);end,Pet=BuildPet,Progress=BuildProgress};
    local Tabs={{"Visibility","Visibility",96},{"Blizzard","Blizzard Bars",112},{"ButtonForge","BF Bars",92},{"Pet","Pet Workshop",116},{"Progress","Native Movers",132}};
    local X=0;
    local function Show(Name)
        UI.Sub=Name;UI.Message=nil;
        if not UI.Pages[Name] then local F=CreateFrame("Frame",nil,Page);F:SetPoint("TOPLEFT",Page,"TOPLEFT",0,0);F:SetWidth(760);F:SetHeight(1200);UI.Pages[Name]=F;Builders[Name](F);end
        for Key,F in pairs(UI.Pages) do if Key==Name then F:Show();else F:Hide();end end
        local F=UI.Pages[Name];Page:SetHeight((tonumber(F.Height) or 1170)+24);if Scroll and Scroll.SetVerticalScroll then Scroll:SetVerticalScroll(0);end
        for _,T in ipairs(Tabs) do if T[1]==Name then T.Button:Disable();else T.Button:Enable();end end
        if F.Refresh then F.Refresh();end
    end
    for _,T in ipairs(Tabs) do local Name=T[1];T.Button=H.Button(Header,T[2],T[3],X,-48,function() Show(Name);end);X=X+T[3]+6;end
    Refresh=function() local F=UI.Pages[UI.Sub];if F and F.Refresh then F.Refresh();end end
    UI.Show=Show;UI.Refresh=Refresh;Page.BFNativeRefresh=Refresh;
    Util.RefreshBlizzardFramesPage=function() if Page:IsVisible() then Refresh();end end;
    if Outer then Outer:HookScript("OnShow",Refresh);end;Show("Visibility");
end
