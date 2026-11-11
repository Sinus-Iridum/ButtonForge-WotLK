--[[
    ButtonForge Vehicle Gate Diagnostics for WotLK 3.3.5a
    v1.71.036

    Purpose:
    - diagnose whether a future vehicle/control ACTION bar would be allowed to show
    - prove when the gate is OPEN or CLOSED
    - detect obsolete experimental Vehicle / Control bars if they somehow survive

    Safety:
    - read-only
    - no keybind changes
    - no bar creation
    - no bar deletion
    - no secure-frame mutation
    - no Blizzard/Bartender vehicle UI hiding
]]

local VERSION = "1.71.036";
local Util = BFUtil;

local function Print(msg, r, g, b)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("ButtonForge Vehicle Gate: "..tostring(msg), r or 0.7, g or 1, b or 0.2);
    end
end

local function SafeCall(fn, ...)
    if type(fn) ~= "function" then return nil; end
    local ok, a, b, c, d, e = pcall(fn, ...);
    if ok then return a, b, c, d, e; end
    return nil;
end

local function Bool(v)
    if v == true then return true; end
    if v == false or v == nil then return false; end
    if type(v) == "number" then return v ~= 0; end
    if type(v) == "string" then
        local s = string.lower(v);
        return s == "true" or s == "1" or s == "yes";
    end
    return true;
end

local function BoolText(v)
    if v == nil then return "n/a"; end
    return Bool(v) and "true" or "false";
end

local function ShownText(frame)
    if not frame then return "missing"; end
    local shown = nil;
    local visible = nil;
    if frame.IsShown then shown = SafeCall(frame.IsShown, frame); end
    if frame.IsVisible then visible = SafeCall(frame.IsVisible, frame); end
    if Bool(shown) and Bool(visible) then return "shown/visible"; end
    if Bool(shown) then return "shown/not-visible"; end
    if shown == false then return "hidden"; end
    return "unknown";
end

local CONTROL_SPELL_HINTS = {
    { needle = "mind control", label = "Mind Control", class = "spell-control" },
    { needle = "eyes of the beast", label = "Eyes of the Beast", class = "pet-control" },
    { needle = "eye of kilrogg", label = "Eye of Kilrogg", class = "pet-control" },
    { needle = "the eye of acherus", label = "The Eye of Acherus", class = "spell-control" },
    { needle = "control undead", label = "Control Undead", class = "spell-control" },
    { needle = "enslave demon", label = "Enslave Demon", class = "spell-control" },
};

local function MatchControlHint(text, source)
    if not text or text == "" then return nil; end
    local lower = string.lower(tostring(text));
    for i = 1, #CONTROL_SPELL_HINTS do
        local h = CONTROL_SPELL_HINTS[i];
        if string.find(lower, h.needle, 1, true) then
            return {
                label = h.label,
                class = h.class,
                source = source or "unknown",
                raw = text,
            };
        end
    end
    return nil;
end

local function DetectControlHint()
    local cast = SafeCall(UnitCastingInfo, "player");
    local channel = SafeCall(UnitChannelInfo, "player");
    local hint = MatchControlHint(cast, "player cast") or MatchControlHint(channel, "player channel");
    if hint then
        hint.cast = cast;
        hint.channel = channel;
        return hint;
    end

    if UnitAura then
        local i = 1;
        while i <= 40 do
            local name = SafeCall(UnitAura, "player", i);
            if not name then break; end
            hint = MatchControlHint(name, "player aura");
            if hint then
                hint.cast = cast;
                hint.channel = channel;
                return hint;
            end
            i = i + 1;
        end
    end

    return { cast = cast, channel = channel };
end

local function UnitSummary(unit)
    local exists = UnitExists and UnitExists(unit) and true or false;
    local name = exists and UnitName and UnitName(unit) or nil;
    local hp = exists and UnitHealth and UnitHealth(unit) or 0;
    local hpMax = exists and UnitHealthMax and UnitHealthMax(unit) or 0;
    local power = exists and UnitPower and UnitPower(unit) or 0;
    local powerMax = exists and UnitPowerMax and UnitPowerMax(unit) or 0;
    local ptype = nil;
    if exists and UnitPowerType then
        local _, token = UnitPowerType(unit);
        ptype = token;
    end
    return {
        exists = exists,
        name = name or unit,
        hp = hp or 0,
        hpMax = hpMax or 0,
        power = power or 0,
        powerMax = powerMax or 0,
        powerType = ptype or "",
    };
end

local function LooksUsefulUnit(data)
    if not data or not data.exists then return false; end
    if tonumber(data.hpMax or 0) > 1 then return true; end
    if tonumber(data.powerMax or 0) > 0 then return true; end
    return false;
end

local function IsObsoleteVehicleControlBar(bar)
    local save = bar and bar.BarSave or nil;
    if type(save) ~= "table" then return false; end
    local label = save.Label and string.lower(tostring(save.Label)) or "";
    return save.ControlBar == true or label == "vehicle / control";
end

local function BarLabel(bar, idx)
    local save = bar and bar.BarSave or nil;
    local label = save and save.Label;
    if label and tostring(label) ~= "" then return tostring(label); end
    return "bar #"..tostring(idx or "?");
end

local function ScanBars()
    local out = {};
    local count = 0;
    if Util and type(Util.ActiveBars) == "table" then
        for i = 1, #Util.ActiveBars do
            local bar = Util.ActiveBars[i];
            if IsObsoleteVehicleControlBar(bar) then
                count = count + 1;
                local save = bar and bar.BarSave or {};
                out[count] = {
                    index = i,
                    label = BarLabel(bar, i),
                    obsolete = true,
                    controlFrame = ShownText(bar and bar.ControlFrame),
                    buttonFrame = ShownText(bar and bar.ButtonFrame),
                    bonusBar = save.BonusBar and true or false,
                    controlBar = save.ControlBar and true or false,
                    vdriver = save.VDriver,
                };
            end
        end
    end
    return out;
end

local function BuildGate()
    local inCombat = InCombatLockdown and InCombatLockdown() and true or false;
    local inVehicle = SafeCall(UnitInVehicle, "player");
    local hasVehicleUI = SafeCall(UnitHasVehicleUI, "player");
    local canExit = SafeCall(CanExitVehicle);
    local offset = SafeCall(GetBonusBarOffset);
    local player = UnitSummary("player");
    local vehicle = UnitSummary("vehicle");
    local pet = UnitSummary("pet");
    local hint = DetectControlHint();
    local vehicleBarShown = ShownText(_G and _G.VehicleMenuBar);
    local vehicleActionFrameShown = ShownText(_G and _G.VehicleMenuBarActionButtonFrame);
    local bonusFrameShown = ShownText(_G and _G.BonusActionBarFrame);
    local possessFrameShown = ShownText(_G and _G.PossessBarFrame);
    local petFrameShown = ShownText(_G and _G.PetActionBarFrame);

    local reasons = {};
    local warnings = {};
    local gateOpen = false;
    local class = "inactive";

    if Bool(inVehicle) then
        gateOpen = true;
        class = "vehicle";
        table.insert(reasons, "UnitInVehicle(player)=true");
    end
    if Bool(hasVehicleUI) then
        gateOpen = true;
        class = "vehicle";
        table.insert(reasons, "UnitHasVehicleUI(player)=true");
    end
    if Bool(canExit) then
        gateOpen = true;
        if class == "inactive" then class = "vehicle-or-possess"; end
        table.insert(reasons, "CanExitVehicle()=true");
    end
    if LooksUsefulUnit(vehicle) then
        gateOpen = true;
        class = "vehicle";
        table.insert(reasons, "unit vehicle exists with useful HP/power: "..tostring(vehicle.name).." HP="..tostring(vehicle.hp).."/"..tostring(vehicle.hpMax));
    end
    if hint and hint.label then
        gateOpen = true;
        class = hint.class or "control";
        table.insert(reasons, "control hint: "..tostring(hint.label).." via "..tostring(hint.source));
    end
    if not gateOpen and LooksUsefulUnit(pet) and tonumber(offset or 0) == 5 then
        -- This is deliberately a weak fallback: normal pets exist, but pet + bonus offset 5 can be a control-style state on this client.
        gateOpen = true;
        class = "pet-control-fallback";
        table.insert(reasons, "pet fallback exists and GetBonusBarOffset()=5");
    end
    if tonumber(offset or 0) == 5 then
        table.insert(warnings, "GetBonusBarOffset()=5 observed; diagnostic signal only, not enough by itself to open the gate.");
    end

    if #reasons == 0 then
        table.insert(reasons, "no vehicle/control/opening condition detected");
    end

    return {
        open = gateOpen,
        class = class,
        inCombat = inCombat,
        inVehicle = inVehicle,
        hasVehicleUI = hasVehicleUI,
        canExit = canExit,
        offset = offset or 0,
        player = player,
        vehicle = vehicle,
        pet = pet,
        hint = hint,
        reasons = reasons,
        warnings = warnings,
        frames = {
            vehicleBar = vehicleBarShown,
            vehicleAction = vehicleActionFrameShown,
            bonus = bonusFrameShown,
            possess = possessFrameShown,
            pet = petFrameShown,
        },
        bars = ScanBars(),
    };
end

local function UnitLine(label, u)
    return tostring(label)..": exists="..BoolText(u and u.exists).." name="..tostring((u and u.name) or label).." HP="..tostring((u and u.hp) or 0).."/"..tostring((u and u.hpMax) or 0).." Power="..tostring((u and u.power) or 0).."/"..tostring((u and u.powerMax) or 0).." "..tostring((u and u.powerType) or "");
end

function ButtonForge_BuildVehicleGateReport()
    local g = BuildGate();
    local lines = {};
    table.insert(lines, "ButtonForge Vehicle Gate Diagnostic");
    table.insert(lines, "Build: "..VERSION);
    table.insert(lines, "Gate: "..(g.open and "OPEN" or "CLOSED"));
    table.insert(lines, "Class: "..tostring(g.class));
    table.insert(lines, "Combat lockdown: "..BoolText(g.inCombat));
    table.insert(lines, "");
    table.insert(lines, "Core signals");
    table.insert(lines, "UnitInVehicle(player): "..BoolText(g.inVehicle));
    table.insert(lines, "UnitHasVehicleUI(player): "..BoolText(g.hasVehicleUI));
    table.insert(lines, "CanExitVehicle(): "..BoolText(g.canExit));
    table.insert(lines, "GetBonusBarOffset(): "..tostring(g.offset or 0));
    table.insert(lines, "Player cast: "..tostring((g.hint and g.hint.cast) or "none"));
    table.insert(lines, "Player channel: "..tostring((g.hint and g.hint.channel) or "none"));
    if g.hint and g.hint.label then
        table.insert(lines, "Control hint: "..tostring(g.hint.label).." via "..tostring(g.hint.source));
    else
        table.insert(lines, "Control hint: none");
    end
    table.insert(lines, "");
    table.insert(lines, "Gate reasons");
    for i = 1, #g.reasons do table.insert(lines, "- "..tostring(g.reasons[i])); end
    if #g.warnings > 0 then
        table.insert(lines, "");
        table.insert(lines, "Warnings / notes");
        for i = 1, #g.warnings do table.insert(lines, "- "..tostring(g.warnings[i])); end
    end
    table.insert(lines, "");
    table.insert(lines, "Units");
    table.insert(lines, UnitLine("player", g.player));
    table.insert(lines, UnitLine("vehicle", g.vehicle));
    table.insert(lines, UnitLine("pet", g.pet));
    table.insert(lines, "");
    table.insert(lines, "Runtime frames");
    table.insert(lines, "VehicleMenuBar: "..tostring(g.frames.vehicleBar));
    table.insert(lines, "VehicleMenuBarActionButtonFrame: "..tostring(g.frames.vehicleAction));
    table.insert(lines, "BonusActionBarFrame: "..tostring(g.frames.bonus));
    table.insert(lines, "PossessBarFrame: "..tostring(g.frames.possess));
    table.insert(lines, "PetActionBarFrame: "..tostring(g.frames.pet));
    table.insert(lines, "");
    table.insert(lines, "Obsolete experimental Vehicle / Control bars");
    if #g.bars == 0 then
        table.insert(lines, "none found");
    else
        for i = 1, #g.bars do
            local b = g.bars[i];
            local status = (not g.open) and "SHOULD_BE_HIDDEN_WHEN_GATE_CLOSED" or "allowed-only-if-intentionally-reintroduced";
            table.insert(lines, "- "..tostring(b.label).." (#"..tostring(b.index)..")  "..status);
            table.insert(lines, "  controlFrame="..tostring(b.controlFrame).." buttonFrame="..tostring(b.buttonFrame).." BonusBar="..tostring(b.bonusBar).." ControlBar="..tostring(b.controlBar).." VDriver="..tostring(b.vdriver or "n/a"));
        end
    end
    table.insert(lines, "");
    table.insert(lines, "Interpretation");
    if g.open then
        table.insert(lines, "A future Vehicle Bar would be allowed to show in this state. This report still does not create or enable one.");
    else
        table.insert(lines, "A future Vehicle Bar must NOT show in this state. Dummy combat / normal world should remain CLOSED.");
    end
    table.insert(lines, "BonusBarA duplicate keybinds are not treated as corruption here; this diagnostic is only about whether a vehicle/control gate is open.");
    return table.concat(lines, "\n"), g;
end

function ButtonForge_VehicleGateStatus()
    local report, gate = ButtonForge_BuildVehicleGateReport();
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    ButtonForgeGlobalSettings.LastVehicleGateReport = report;
    Print("Gate "..(gate.open and "OPEN" or "CLOSED").."; class="..tostring(gate.class)..". Report saved to ButtonForgeGlobalSettings.LastVehicleGateReport.", gate.open and 0.3 or 0.9, gate.open and 1 or 0.9, gate.open and 0.3 or 0.2);
    for line in string.gmatch(report, "[^\n]+") do
        Print(line, 0.82, 0.82, 0.82);
    end
    return report, gate;
end

-- Slash wrapper.
local oldSlash = ButtonForge_BufoSlashHandler;
ButtonForge_BufoSlashHandler = function(msg, editbox)
    local raw = string.lower((tostring(msg or ""):gsub("^%s+", ""):gsub("%s+$", "")));
    if raw == "vehiclegate" or raw == "-vehiclegate" or raw == "vehiclegatestatus" or raw == "-vehiclegatestatus" or raw == "vpcgate" or raw == "-vpcgate" then
        return ButtonForge_VehicleGateStatus();
    end
    if oldSlash then return oldSlash(msg, editbox); end
end
