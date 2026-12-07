local addonName, ET = ...

-- styling frames are kept in our own table, never written onto blizzard's tooltip
ET.TooltipStyling = ET.TooltipStyling or {}
local TooltipStyling = ET.TooltipStyling

local IsSecret = ET.IsSecret

local stylingFrames = {}
local SIDES = { "top", "bottom", "left", "right" }

local function HideNineSlice(tooltip)
    if tooltip.NineSlice then
        pcall(function()
            tooltip.NineSlice:SetAlpha(0)
            tooltip.NineSlice:Hide()
        end)
    end
end

local function CreateStyling(tooltip)
    local styling = {
        bgFrame = CreateFrame("Frame", nil, tooltip, "BackdropTemplate"),
        borderFrame = CreateFrame("Frame", nil, tooltip),
        borders = {},
    }
    styling.bgTexture = styling.bgFrame:CreateTexture(nil, "BACKGROUND", nil, -8)
    styling.bgTexture:SetAllPoints(styling.bgFrame)
    for _, side in ipairs(SIDES) do
        styling.borders[side] = styling.borderFrame:CreateTexture(nil, "OVERLAY")
    end
    stylingFrames[tooltip] = styling

    -- keep the background covering the tooltip, nineslice can come back on resize
    tooltip:HookScript("OnSizeChanged", function(self)
        if not EpicTipDB.enabled then return end
        local s = stylingFrames[self]
        s.bgFrame:SetAllPoints(self)
        s.borderFrame:SetAllPoints(self)
        s.bgFrame:Show()
        s.borderFrame:Show()
        HideNineSlice(self)
    end)
    return styling
end

function TooltipStyling:ApplyModernStyling(tooltip, bgR, bgG, bgB, bgA, brR, brG, brB, brA)
    local styling = stylingFrames[tooltip] or CreateStyling(tooltip)

    styling.bgFrame:SetAllPoints(tooltip)
    styling.borderFrame:SetAllPoints(tooltip)
    styling.bgFrame:SetFrameStrata("TOOLTIP")
    styling.borderFrame:SetFrameStrata("TOOLTIP")

    local ok, level = pcall(tooltip.GetFrameLevel, tooltip)
    level = (ok and type(level) == "number") and level or 0
    styling.bgFrame:SetFrameLevel(level)
    styling.borderFrame:SetFrameLevel(level + 1)

    local alpha = bgA * (EpicTipDB.backgroundOpacity or 0.8)
    if alpha < 0 then alpha = 0 elseif alpha > 1 then alpha = 1 end
    styling.bgTexture:SetColorTexture(bgR, bgG, bgB, alpha)

    local thickness = EpicTipDB.borderWidth or 2
    local borders = styling.borders

    borders.top:SetPoint("TOPLEFT", tooltip, "TOPLEFT", 0, 0)
    borders.top:SetPoint("TOPRIGHT", tooltip, "TOPRIGHT", 0, 0)
    borders.top:SetHeight(thickness)

    borders.bottom:SetPoint("BOTTOMLEFT", tooltip, "BOTTOMLEFT", 0, 0)
    borders.bottom:SetPoint("BOTTOMRIGHT", tooltip, "BOTTOMRIGHT", 0, 0)
    borders.bottom:SetHeight(thickness)

    borders.left:SetPoint("TOPLEFT", tooltip, "TOPLEFT", 0, 0)
    borders.left:SetPoint("BOTTOMLEFT", tooltip, "BOTTOMLEFT", 0, 0)
    borders.left:SetWidth(thickness)

    borders.right:SetPoint("TOPRIGHT", tooltip, "TOPRIGHT", 0, 0)
    borders.right:SetPoint("BOTTOMRIGHT", tooltip, "BOTTOMRIGHT", 0, 0)
    borders.right:SetWidth(thickness)

    for _, side in ipairs(SIDES) do
        borders[side]:SetColorTexture(brR, brG, brB, brA)
        borders[side]:Show()
    end

    styling.bgTexture:Show()
    styling.bgFrame:SetAlpha(1)
    styling.borderFrame:SetAlpha(1)
    styling.bgFrame:Show()
    styling.borderFrame:Show()

    -- hide blizzard's art only once ours is up, so a failure never leaves it blank
    HideNineSlice(tooltip)
    if tooltip.SetBackdrop then
        pcall(tooltip.SetBackdrop, tooltip, nil)
    end
end

local function PlayerClassColor(unit)
    if not UnitIsPlayer(unit) then return end
    local _, classFileName = UnitClass(unit)
    if IsSecret(classFileName) then return end
    return classFileName and RAID_CLASS_COLORS[classFileName]
end

function TooltipStyling:ApplyAdvancedStyling(tooltip, unit)
    if ET.Tooltip.IsWorldQuestTooltip(tooltip) then return end

    local db = EpicTipDB
    local bg, br = db.backgroundColor, db.borderColor
    local bgR, bgG, bgB, bgA = bg.r, bg.g, bg.b, bg.a or 0.8
    local brR, brG, brB, brA = br.r, br.g, br.b, br.a or 1

    if unit and db.reactionColoredBackground and UnitExists(unit) then
        local reaction = UnitReaction(unit, "player")
        local color = reaction and not IsSecret(reaction) and FACTION_BAR_COLORS[reaction]
        if color then
            bgR, bgG, bgB, bgA = color.r * 0.3, color.g * 0.3, color.b * 0.3, 0.8
            brR, brG, brB, brA = color.r, color.g, color.b, 1
        end
    end

    local classColor = unit and (db.classColoredBackground or db.classColoredBorder) and PlayerClassColor(unit)
    if classColor then
        if db.classColoredBackground then
            bgR, bgG, bgB = classColor.r, classColor.g, classColor.b
        end
        if db.classColoredBorder then
            brR, brG, brB, brA = classColor.r, classColor.g, classColor.b, 1
        end
    end

    self:ApplyModernStyling(tooltip, bgR, bgG, bgB, bgA, brR, brG, brB, brA)
end

function TooltipStyling:CleanupTooltipStyling(tooltip)
    local styling = stylingFrames[tooltip]
    if styling then
        styling.bgFrame:Hide()
        styling.borderFrame:Hide()
    end
    -- give blizzard its nineslice back so the next show starts clean
    if tooltip.NineSlice then
        pcall(function()
            tooltip.NineSlice:SetAlpha(1)
            tooltip.NineSlice:Show()
        end)
    end
end
