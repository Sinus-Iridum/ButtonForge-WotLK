-- ButtonForge WotLK dropdown layering: one bounded pass when a BF menu opens.
-- TOOLTIP strata already sits above the FULLSCREEN_DIALOG options window.
-- Large frame levels, Raise() on every row, and repeated OnUpdate passes cause
-- unnecessary work in the client. Rows can share one level above the backdrop.
local function BFDP_SetLayer(frame, level)
    if not frame then return; end
    if frame:GetFrameStrata() ~= "TOOLTIP" then frame:SetFrameStrata("TOOLTIP"); end
    if frame:GetFrameLevel() ~= level then frame:SetFrameLevel(level); end
    if frame:GetAlpha() ~= 1 then frame:SetAlpha(1); end
end

function ButtonForge_PolishDropDownLists(baseLevel, owner)
    -- Retain the old first argument for compatibility, but never use the old
    -- 12000-level values. Only touch the currently open ButtonForge menu.
    owner = owner or UIDROPDOWNMENU_OPEN_MENU;
    if not owner or not owner.ButtonForgeDropDown or UIDROPDOWNMENU_OPEN_MENU ~= owner then return; end
    for i = 1, (UIDROPDOWNMENU_MAXLEVELS or 2) do
        local listName = "DropDownList"..tostring(i);
        local list = _G[listName];
        if list and list:IsShown() then
            local level = 8 + i * 4;
            BFDP_SetLayer(list, level);
            BFDP_SetLayer(_G[listName.."Backdrop"], level + 1);
            BFDP_SetLayer(_G[listName.."MenuBackdrop"], level + 1);
            for j = 1, (list.numButtons or 0) do
                BFDP_SetLayer(_G[listName.."Button"..tostring(j)], level + 2);
            end
        end
    end
end

function ButtonForge_PolishDropDownListsBriefly(seconds, baseLevel, owner)
    -- Older callers still get the layer fix, without a new frame or a timer.
    ButtonForge_PolishDropDownLists(baseLevel, owner);
end
