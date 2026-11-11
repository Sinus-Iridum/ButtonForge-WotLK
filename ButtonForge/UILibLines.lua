--[[
    WotLK-compatible alignment guide lines for ButtonForge alpha11.
    Based on newer ButtonForge UILibLines.lua, without BackdropTemplate.
]]

local UILib = BFUILib;
local Const = BFConst;

local function ApplyBackdrop(frame, texture)
    if frame.SetBackdrop then
        frame:SetBackdrop({bgFile = texture, edgeFile = nil, tile = false, tileSize = 1, edgeSize = 1, insets = {left=0, right=0, bottom=0, top=0}});
    end
end

local VertLine = CreateFrame("FRAME", nil, UIParent);
ApplyBackdrop(VertLine, Const.ImagesDir.."VertLine.tga");
VertLine:SetWidth((Const.VLineThickness or 1) / UIParent:GetScale());
VertLine:Hide();

local HorizLine = CreateFrame("FRAME", nil, UIParent);
ApplyBackdrop(HorizLine, Const.ImagesDir.."HorizontalLine.tga");
HorizLine:SetHeight((Const.HLineThickness or 1) / UIParent:GetScale());
HorizLine:Hide();

function UILib.ShowVerticalLine(X, YTop, YBottom)
    if (not X or not YTop or not YBottom) then return; end
    VertLine:Show();
    VertLine:ClearAllPoints();
    VertLine:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", X, YTop);
    VertLine:SetHeight(math.max(1, YTop - YBottom));
end

function UILib.HideVerticalLine()
    VertLine:Hide();
end

function UILib.ShowHorizontalLine(Y, XLeft, XRight)
    if (not Y or not XLeft or not XRight) then return; end
    HorizLine:Show();
    HorizLine:ClearAllPoints();
    HorizLine:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", XLeft, Y);
    HorizLine:SetWidth(math.max(1, XRight - XLeft));
end

function UILib.HideHorizontalLine()
    HorizLine:Hide();
end

function UILib.RescaleLines()
    VertLine:SetWidth((Const.VLineThickness or 1) / UIParent:GetScale());
    HorizLine:SetHeight((Const.HLineThickness or 1) / UIParent:GetScale());
end
