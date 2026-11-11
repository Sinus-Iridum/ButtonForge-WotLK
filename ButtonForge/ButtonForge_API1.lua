--[[
    ButtonForge API v1 bridge for the WotLK 0.9.4-based alpha6 build.
    This mirrors the newer public API names while delegating to the stable WotLK code.
]]

ButtonForge_API1 = ButtonForge_API1 or {};
local API = ButtonForge_API1;
local Const = BFConst;
local Util = BFUtil;
local APIMinorVersion = 1;

function API.GetAPIMinorVersion()
    return APIMinorVersion;
end

function API.GetButtonForgeVersion()
    return Const.Version, Const.VersionMinor;
end

function API.GetButtonForgeInitialised()
    return Util.Loaded or false;
end

function API.GetButtonFrameNames()
    local frameNames = {};
    local buttons = Util.ActiveButtons or {};
    for i = 1, #buttons do
        if buttons[i].Widget then
            table.insert(frameNames, buttons[i].Widget:GetName());
        end
    end
    return frameNames;
end

function API.RegisterCallback(callback, arg)
    if Util.RegisterCallback then Util.RegisterCallback(callback, arg); end
end

function API.UnregisterCallback(callback, arg)
    if Util.UnregisterCallback then Util.UnregisterCallback(callback, arg); end
end

function API.GetButtonActionInfo(buttonName)
    if Util.GetButtonActionInfo then return Util.GetButtonActionInfo(buttonName); end
end

function API.GetButtonActionInfo2(buttonName)
    if Util.GetButtonActionInfo2 then return Util.GetButtonActionInfo2(buttonName); end
end
