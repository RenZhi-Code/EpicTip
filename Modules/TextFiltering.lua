local addonName, ET = ...

-- hides unwanted unit tooltip lines and applies class/reaction colouring

local TextFiltering = {}
ET.TextFiltering = TextFiltering

local IsSecret = ET.IsSecret

local PVP_TEXT = PVP_ENABLED
local RIGHT_CLICK_TEXT = UNIT_POPUP_RIGHT_CLICK

local REACTION_COLORS = {
    { 0.8, 0.1, 0.1 },
    { 0.8, 0.4, 0.1 },
    { 0.8, 0.8, 0.1 },
    { 0.1, 0.8, 0.1 },
    { 0.1, 0.8, 0.1 },
    { 0.1, 0.8, 0.1 },
    { 0.0, 0.6, 0.9 },
    { 0.0, 0.4, 1.0 },
    { 0.6, 0.2, 1.0 },
}

local CUSTOM_CLASS_COLORS = {
    WARRIOR     = "ffc79c6e",
    PALADIN     = "fff58cba",
    HUNTER      = "ffabd473",
    ROGUE       = "fffff569",
    PRIEST      = "ffffffff",
    DEATHKNIGHT = "ffc41f3b",
    SHAMAN      = "ff0070de",
    MAGE        = "ff40c7eb",
    WARLOCK     = "ff8787ed",
    MONK        = "ff00ff96",
    DRUID       = "ffff7d0a",
    DEMONHUNTER = "ffa330c9",
    EVOKER      = "ff33937f",
}

-- localized class names, male and female, built on first use
local classNames

local function BuildClassNames()
    classNames = {}
    for _, list in ipairs({ LOCALIZED_CLASS_NAMES_MALE, LOCALIZED_CLASS_NAMES_FEMALE }) do
        if list then
            for _, name in pairs(list) do
                classNames[#classNames + 1] = " " .. name
            end
        end
    end
end

-- the "Fury Warrior" style line: no digits and ends with a class name
local function IsSpecClassLine(text)
    if text:find("%d") then return false end
    if not classNames then BuildClassNames() end
    local len = #text
    for i = 1, #classNames do
        local suffix = classNames[i]
        if len > #suffix and text:sub(-#suffix) == suffix then
            return true
        end
    end
    return false
end

local function ShouldHideText(db, text)
    if not text or IsSecret(text) or text == "" then return false end
    if db.hidePvpText and text == PVP_TEXT then return true end
    if db.hideRightClickText and text:find(RIGHT_CLICK_TEXT, 1, true) then return true end
    if db.hideSpecializationAndClassText and IsSpecClassLine(text) then return true end
    return false
end

local GetLines = ET.GetTooltipLines

local function ReadText(line)
    if not line then return nil end
    local ok, text = pcall(line.GetText, line)
    if ok and text and not IsSecret(text) then return text end
end

local function Blank(line)
    if line then
        line:SetText("")
        line:Hide()
    end
end

function TextFiltering.FilterTooltipLines(tooltip)
    local db = EpicTipDB
    if not db.hidePvpText and not db.hideRightClickText and not db.hideSpecializationAndClassText then return end
    if ET.Tooltip.IsWorldQuestTooltip(tooltip) then return end

    local changed = false
    for i = 1, tooltip:NumLines() do
        local left, right = GetLines(tooltip, i)
        local leftText, rightText = ReadText(left), ReadText(right)
        local hideLeft = ShouldHideText(db, leftText)
        local hideRight = ShouldHideText(db, rightText)

        if hideLeft then
            if not hideRight and rightText and rightText ~= "" then
                left:SetText(rightText)
                left:Show()
            else
                Blank(left)
            end
            Blank(right)
            changed = true
        elseif hideRight then
            Blank(right)
            changed = true
        end
    end

    if changed then
        tooltip:Show()
    end
end

local function ReactionRGB(unit)
    local reaction = UnitReaction("player", unit)
    if not reaction or IsSecret(reaction) then return nil end
    local c = REACTION_COLORS[reaction]
    if c then return c[1], c[2], c[3] end
end

function TextFiltering.ApplyTooltipColoring(tooltip, unit)
    if not unit then return end
    local db = EpicTipDB
    local useReaction = db.useReactionColoring
    if not useReaction and not db.enableCustomClassColors then return end

    if UnitIsPlayer(unit) then
        local _, class = UnitClass(unit)
        if not class then return end
        local hex = db.enableCustomClassColors and CUSTOM_CLASS_COLORS[class]
        if not hex then
            local color = RAID_CLASS_COLORS[class]
            hex = color and color.colorStr
        end
        local left = hex and GetLines(tooltip, 1)
        local text = ReadText(left)
        if text and text ~= "" and not text:find("|c", 1, true) then
            left:SetText("|c" .. hex .. text .. "|r")
        end
        return
    end

    if not useReaction then return end
    local r, g, b = ReactionRGB(unit)
    if not r then return end
    for i = 1, tooltip:NumLines() do
        local left, right = GetLines(tooltip, i)
        if left and left:IsShown() then left:SetTextColor(r, g, b) end
        if right and right:IsShown() then right:SetTextColor(r, g, b) end
    end
end
