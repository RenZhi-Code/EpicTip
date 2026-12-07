local addonName, ET = ...

-- buffs, debuffs, afk/dnd status, raid icon and "targeted by" lines on unit tooltips

local UnitAuras = {}
ET.UnitAuras = UnitAuras

local L = ET.L
local IsSecret = ET.IsSecret
local GetAuraDataByIndex = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
local format, concat, wipe = string.format, table.concat, wipe

-- classic era caps debuffs at 16, everything else allows 40
local MAX_AURA_SCAN = WOW_PROJECT_ID == WOW_PROJECT_CLASSIC and 16 or 40
local DEFAULT_MAX_AURAS = 8
local DEFAULT_ICON_SIZE = 20
local MISSING_ICON = 134400 -- question mark

local function GetField(tbl, key)
    return tbl[key]
end

-- aura tables can be secret in instances; any read can come back secret or error
local function Field(tbl, key)
    local ok, val = pcall(GetField, tbl, key)
    if not ok or IsSecret(val) then return nil end
    return val
end

local parts = {}

-- reads one aura and returns its icon plus whether the player (or pet) cast it
local function ReadAura(unit, index, filter)
    if GetAuraDataByIndex then
        local ok, data = pcall(GetAuraDataByIndex, unit, index, filter)
        if not ok or not data then return false end
        local name = Field(data, "name")
        if not name then return true end
        local mine = Field(data, "isFromPlayerOrPlayerPet") or Field(data, "sourceUnit") == "player"
        return true, Field(data, "icon"), mine
    end

    local name, icon, _, _, _, _, source, _, _, _, _, _, castByPlayer = UnitAura(unit, index, filter)
    if not name then return false end
    local mine = source == "player" or source == "pet" or source == "vehicle" or castByPlayer
    return true, icon, mine
end

-- builds one row of aura icons, or nil if there is nothing to show
local function BuildAuraRow(unit, filter, onlyMine, maxAuras, size)
    wipe(parts)
    local count = 0
    for i = 1, MAX_AURA_SCAN do
        local more, icon, mine = ReadAura(unit, i, filter)
        if not more then break end
        if icon and (mine or not onlyMine) then
            count = count + 1
            parts[count] = format("|T%s:%d:%d|t", icon ~= "" and icon or MISSING_ICON, size, size)
            if count >= maxAuras then break end
        end
    end
    if count == 0 then return nil end
    return concat(parts, " ")
end

function UnitAuras.AddAurasToTooltip(tooltip, unit)
    local db = EpicTipDB
    if not db.showAuras then return end
    if ET.TooltipState:Get(tooltip, "aurasAdded") then return end
    ET.TooltipState:Set(tooltip, "aurasAdded", true)

    local onlyMine = db.showOnlyMyAuras
    local maxAuras = db.maxAurasDisplay or DEFAULT_MAX_AURAS
    local size = db.auraIconSize or DEFAULT_ICON_SIZE

    local buffs = db.showBuffs ~= false and BuildAuraRow(unit, "HELPFUL", onlyMine, maxAuras, size)
    local debuffs = db.showDebuffs ~= false and BuildAuraRow(unit, "HARMFUL", onlyMine, maxAuras, size)
    if not buffs and not debuffs then return end

    tooltip:AddLine(" ")
    if buffs then
        tooltip:AddLine("|cFF00FF00" .. L["Buffs:"] .. "|r " .. buffs, 1, 1, 1)
    end
    if debuffs then
        tooltip:AddLine("|cFFFF0000" .. L["Debuffs:"] .. "|r " .. debuffs, 1, 1, 1)
    end
end

local names = {}

function UnitAuras.AddTargetingInfoToTooltip(tooltip, unit)
    if not EpicTipDB.showTargetedBy or not IsInGroup() then return end
    if ET.TooltipState:Get(tooltip, "targetingAdded") then return end
    ET.TooltipState:Set(tooltip, "targetingAdded", true)

    local guid = UnitGUID(unit)
    if not guid or IsSecret(guid) then return end

    wipe(names)
    local raid = IsInRaid()
    local prefix = raid and "raid" or "party"
    for i = 1, raid and 40 or 4 do
        local member = prefix .. i
        if UnitExists(member) and not UnitIsUnit(member, "player") then
            local targetGuid = UnitGUID(member .. "target")
            if targetGuid and not IsSecret(targetGuid) and targetGuid == guid then
                local name = UnitName(member)
                local _, class = UnitClass(member)
                local color = class and RAID_CLASS_COLORS[class]
                if color then
                    name = format("|c%s%s|r", color.colorStr, name)
                end
                names[#names + 1] = name
            end
        end
    end

    if #names > 0 then
        tooltip:AddLine(" ")
        tooltip:AddDoubleLine(L["Targeted By:"], concat(names, ", "), 1, 0.82, 0, 1, 1, 1)
    end
end

-- label, text colour and hex for each status
local STATUS = {
    AFK     = { 1, 0.5, 0, "ff8000" },
    DND     = { 1, 0, 0, "ff0000" },
    Offline = { 0.5, 0.5, 0.5, "808080" },
    Dead    = { 0.5, 0.5, 0.5, "808080" },
    Ghost   = { 0.5, 0.5, 0.5, "808080" },
}

local function GetPlayerStatus(unit)
    if UnitIsAFK(unit) then return "AFK" end
    if UnitIsDND(unit) then return "DND" end
    if not UnitIsConnected(unit) then return "Offline" end
    if UnitIsGhost(unit) then return "Ghost" end
    if UnitIsDead(unit) then return "Dead" end
end

function UnitAuras.AddStatusToTooltip(tooltip, unit)
    if not EpicTipDB.showPlayerStatus then return end
    if ET.TooltipState:Get(tooltip, "statusAdded") then return end
    ET.TooltipState:Set(tooltip, "statusAdded", true)

    local status = GetPlayerStatus(unit)
    if not status then return end
    local c = STATUS[status]
    tooltip:AddDoubleLine(L["Status:"], "|cff" .. c[4] .. "<" .. status .. ">|r", 1, 1, 0, c[1], c[2], c[3])
end

local RAID_TARGET_NAMES = { "Star", "Circle", "Diamond", "Triangle", "Moon", "Square", "Cross", "Skull" }

function UnitAuras.AddRaidIconToTooltip(tooltip, unit)
    if not EpicTipDB.showRaidIcon then return end
    if ET.TooltipState:Get(tooltip, "raidIconAdded") then return end
    ET.TooltipState:Set(tooltip, "raidIconAdded", true)

    local index = GetRaidTargetIndex(unit)
    if not index or IsSecret(index) or index < 1 or index > 8 then return end
    local icon = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_" .. index .. ":0|t"
    tooltip:AddDoubleLine(L["Raid Icon:"], icon .. " " .. RAID_TARGET_NAMES[index], 1, 1, 0, 1, 1, 1)
end

function UnitAuras.ProcessUnitTooltip(tooltip, unit)
    if not unit or not UnitExists(unit) then return end
    UnitAuras.AddRaidIconToTooltip(tooltip, unit)
    if UnitIsPlayer(unit) then
        UnitAuras.AddStatusToTooltip(tooltip, unit)
    end
    UnitAuras.AddTargetingInfoToTooltip(tooltip, unit)
    UnitAuras.AddAurasToTooltip(tooltip, unit)
end
