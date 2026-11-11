--[[
    ButtonForge WotLK slash command registrar.
    Alpha7: registers /bufo, /buttonforge, and /bf using a unique SlashCmdList key. Alpha13 fallback knows basic gap/info commands.
    This file is intentionally small and independent so slash commands still exist
    even if the optional user-functions bridge fails to initialize.
]]

local function BFSlash_Print(msg, r, g, b)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("ButtonForge: "..tostring(msg), r or 0.5, g or 1, b or 0, 1);
    end
end

local function BFSlash_Tokenize(msg)
    local tokens = {};
    msg = msg or "";
    for token in string.gmatch(msg, "%S+") do table.insert(tokens, token); end
    return tokens;
end

local function BFSlash_FindBar(name)
    local Util = BFUtil;
    if not Util or not Util.ActiveBars then return nil; end
    if not name or name == "" then return nil; end
    local idx = tonumber(name);
    if idx and Util.ActiveBars[idx] then return Util.ActiveBars[idx]; end
    local needle = string.upper(tostring(name));
    for i = 1, #(Util.ActiveBars) do
        local bar = Util.ActiveBars[i];
        local label = bar and bar.BarSave and bar.BarSave["Label"];
        if label and string.upper(tostring(label)) == needle then return bar; end
    end
    return nil;
end


local function BFSlash_BarGap(bar)
    return (bar and bar.BarSave and tonumber(bar.BarSave["ButtonGap"])) or (BFConst and BFConst.BG) or 0;
end

local function BFSlash_Info(bar)
    if not bar then return; end
    local save = bar.BarSave or {};
    BFSlash_Print("Bar info: "..tostring(save["Label"] or ""));
    BFSlash_Print("rows="..tostring(save["Rows"] or bar.Rows).." cols="..tostring(save["Cols"] or bar.Cols).." scale="..tostring(save["Scale"] or 1).." gap="..tostring(BFSlash_BarGap(bar)));
    BFSlash_Print("macro text="..tostring(save["MacroTextOn"] ~= false).." keybind text="..tostring(save["KeyBindTextOn"] ~= false));
end

local function BFSlash_Help()
    BFSlash_Print("/bufo, /buttonforge, or /bf");
    BFSlash_Print("-help | -list | -createbar <name> | -destroybar <name> | -vehiclewidget show|hide|status|scale|opacity");
    BFSlash_Print("-vehiclegate = read-only vehicle/control gate diagnostic");
    BFSlash_Print("-keydown on/off = ButtonForge-only cast on key press down");
    BFSlash_Print("-lockeddragedit on/off = allow CTRL+SHIFT editing on locked buttons");
    BFSlash_Print("-bar <name/#> -rows <n> -cols <n> -scale <n> -rename <name>");
    BFSlash_Print("-bar <name/#> -gap <0-64> -info; full text toggles load from UserFunctions.");
    BFSlash_Print("Full profile/API commands load from ButtonForge_UserFunctions.lua when available.");
end

local function BFSlash_Fallback(msg)
    local Util = BFUtil;
    if not Util then BFSlash_Print("Core BFUtil is not loaded.", 1, 0.2, 0.2); return; end
    if InCombatLockdown and InCombatLockdown() then
        BFSlash_Print("Cannot change ButtonForge bars during combat.", 1, 0.2, 0.2);
        return;
    end

    local t = BFSlash_Tokenize(msg);
    if #t == 0 or t[1] == "-help" or t[1] == "-?" then BFSlash_Help(); return; end

    if (t[1] == "-keydown" or t[1] == "-castonkeydown") and t[2] then
        local val = string.lower(tostring(t[2]));
        local enabled = (val == "on" or val == "true" or val == "1" or val == "yes" or val == "enable" or val == "enabled");
        local disabled = (val == "off" or val == "false" or val == "0" or val == "no" or val == "disable" or val == "disabled");
        if enabled or disabled then
            if Util.SetCastOnKeyDown then Util.SetCastOnKeyDown(enabled); else BFSlash_Print("Key-down toggle is unavailable.", 1, 0.2, 0.2); end
        else
            BFSlash_Print("Usage: /bufo -keydown on|off", 1, 0.5, 0.2);
        end
        return;
    end

    if (t[1] == "-lockeddragedit" or t[1] == "-ctrlshiftdrag" or t[1] == "-ctrlshiftlockeddrag") and t[2] then
        local val = string.lower(tostring(t[2]));
        local enabled = (val == "on" or val == "true" or val == "1" or val == "yes" or val == "enable" or val == "enabled");
        local disabled = (val == "off" or val == "false" or val == "0" or val == "no" or val == "disable" or val == "disabled");
        if enabled or disabled then
            if Util.SetCtrlShiftLockedDragEdit then Util.SetCtrlShiftLockedDragEdit(enabled); else BFSlash_Print("Locked drag edit toggle is unavailable.", 1, 0.2, 0.2); end
        else
            BFSlash_Print("Usage: /bufo -lockeddragedit on|off", 1, 0.5, 0.2);
        end
        return;
    end

    if t[1] == "-list" then
        if not Util.ActiveBars or #(Util.ActiveBars) == 0 then BFSlash_Print("No bars exist yet."); return; end
        for i = 1, #(Util.ActiveBars) do
            local bar = Util.ActiveBars[i];
            local label = bar and bar.BarSave and bar.BarSave["Label"] or "";
            BFSlash_Print(tostring(i)..": "..tostring(label ~= "" and label or ("#"..i)));
        end
        return;
    end

    if t[1] == "-createbar" then
        if not Util.NewBar then BFSlash_Print("Util.NewBar is unavailable.", 1, 0.2, 0.2); return; end
        local w = UIParent and UIParent:GetWidth() or 1024;
        local h = UIParent and UIParent:GetHeight() or 768;
        local bar = Util.NewBar(w * 0.45, h * 0.55);
        if bar and t[2] and bar.SetLabel then bar:SetLabel(t[2]); end
        BFSlash_Print("Created bar"..(t[2] and (" "..t[2]) or "")..".");
        return;
    end

    if t[1] == "-createcontrolbar" or t[1] == "-createvehiclecontrolbar" or t[1] == "-createvpcbar" then
        if ButtonForge_CreateVehicleControlBar then
            ButtonForge_CreateVehicleControlBar(t[2] or "Vehicle / Control");
        else
            BFSlash_Print("Vehicle / Control bar helper is not loaded.", 1, 0.2, 0.2);
        end
        return;
    end
    if t[1] == "-repaircontrolbar" or t[1] == "-repaircontrolbars" or t[1] == "-repairvpcbar" or t[1] == "-repairvpcbars" then
        if ButtonForge_RepairVehicleControlBars then ButtonForge_RepairVehicleControlBars(); else BFSlash_Print("Vehicle / Control bar helper is not loaded.", 1, 0.2, 0.2); end
        return;
    end

    if t[1] == "-controlbarstatus" or t[1] == "-vpcstatus" or t[1] == "-vehiclecontrolstatus" then
        if ButtonForge_VehicleControlBarStatus then ButtonForge_VehicleControlBarStatus(); else BFSlash_Print("Vehicle / Control bar helper is not loaded.", 1, 0.2, 0.2); end
        return;
    end

    if t[1] == "-destroybar" and t[2] then
        local bar = BFSlash_FindBar(t[2]);
        if bar and Util.DeallocateBar then Util.DeallocateBar(bar); BFSlash_Print("Destroyed bar."); else BFSlash_Print("Bar not found.", 1, 0.2, 0.2); end
        return;
    end

    if t[1] == "-bar" and t[2] then
        local bar = BFSlash_FindBar(t[2]);
        if not bar then BFSlash_Print("Bar not found.", 1, 0.2, 0.2); return; end
        local i = 3;
        while i <= #t do
            local key, val = t[i], t[i+1];
            if key == "-rows" or key == "-cols" then
                local rows = tonumber((key == "-rows" and val) or (bar.BarSave and bar.BarSave["Rows"]) or bar.Rows or 1);
                local cols = tonumber((key == "-cols" and val) or (bar.BarSave and bar.BarSave["Cols"]) or bar.Cols or 1);
                if rows and cols and bar.SetNumButtons then bar:SetNumButtons(cols, rows); end
                i = i + 2;
            elseif key == "-scale" and val then
                local scale = tonumber(val); if scale and bar.SetScale then bar:SetScale(scale); end
                i = i + 2;
            elseif key == "-rename" and val then
                if bar.SetLabel then bar:SetLabel(val); end
                i = i + 2;
            elseif key == "-gap" and val then
                if ButtonForge_BufoSlashHandler then
                    ButtonForge_BufoSlashHandler("-bar "..tostring(t[2]).." -gap "..tostring(val));
                else
                    BFSlash_Print("Full gap handler is not loaded.", 1, 0.2, 0.2);
                end
                i = i + 2;
            elseif key == "-info" then
                BFSlash_Info(bar);
                i = i + 1;
            else
                i = i + 1;
            end
        end
        BFSlash_Print("Updated bar.");
        return;
    end

    BFSlash_Help();
end

local function BFSlash_Dispatch(msg, editbox)
    if type(ButtonForge_BufoSlashHandler) == "function" then
        local ok, err = pcall(ButtonForge_BufoSlashHandler, msg, editbox);
        if ok then return; end
        BFSlash_Print("Full slash handler failed; using fallback. Error: "..tostring(err), 1, 0.3, 0.3);
    end
    BFSlash_Fallback(msg);
end

SLASH_BUFO_WOTLK1 = "/bufo";
SLASH_BUFO_WOTLK2 = "/buttonforge";
SLASH_BUFO_WOTLK3 = "/bf";
SlashCmdList["BUFO_WOTLK"] = BFSlash_Dispatch;
