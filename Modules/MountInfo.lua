local addonName, ET = ...

ET.MountInfo = ET.MountInfo or {}
local MountInfo = ET.MountInfo
local L = ET.L
local IsSecret = ET.IsSecret

-- the mount journal is retail only
if not ET.APICompatibility.isRetail then return end

local MOUNT_SOURCES = {
    [1] = "Drop",
    [2] = "Quest",
    [3] = "Vendor",
    [4] = "World Event",
    [5] = "Achievement",
    [6] = "Profession",
    [7] = "Reputation",
    [8] = "Trading Card Game",
    [9] = "Promotion",
    [10] = "Pet Store",
    [11] = "Discovery",
    [12] = "Activity",
}

local MOUNT_TYPES = {
    [230] = "Ground",
    [231] = "Flying",
    [232] = "Aquatic",
    [241] = "Flying",
    [247] = "Flying",
    [248] = "Flying",
    [254] = "Aquatic",
    [269] = "Flying",
    [284] = "Ground",
    [398] = "Flying",
    [407] = "Ground",
    [408] = "Ground",
    [424] = "Flying",
}

local mountCache = {}

local function GetField(tbl, key)
    return tbl[key]
end

-- aura fields can be secret in 12.x
local function SpellIdOf(auraData)
    local ok, spellId = pcall(GetField, auraData, "spellId")
    if ok and spellId and not IsSecret(spellId) then return spellId end
end

local function UnitMountID(unit)
    for i = 1, 40 do
        local ok, auraData = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
        if not ok or not auraData then return nil end
        local spellId = SpellIdOf(auraData)
        local mountID = spellId and C_MountJournal.GetMountFromSpell(spellId)
        if mountID then return mountID end
    end
end

local function SourceText(sourceType, sourceText)
    local source = (sourceText and sourceText ~= "") and sourceText or MOUNT_SOURCES[sourceType] or "Unknown"
    if source:find("Achievement") then
        return source .. " Reward"
    elseif source:find("Vendor") then
        return source .. " Purchase"
    elseif source:find("Drop") then
        return source .. " (Rare)"
    end
    return source
end

local function GetMountInfo(unit)
    if UnitIsUnit(unit, "player") and not IsMounted() then return nil end

    local mountID = UnitMountID(unit)
    if not mountID then return nil end
    if mountCache[mountID] then return mountCache[mountID] end

    local ok, name, spellID, icon, _, _, sourceType, _, isFactionSpecific, faction, _, isCollected =
        pcall(C_MountJournal.GetMountInfoByID, mountID)
    if not ok or not name then return nil end

    local okExtra, _, _, source, _, mountTypeID = pcall(C_MountJournal.GetMountInfoExtraByID, mountID)
    if not okExtra then
        source, mountTypeID = nil, nil
    end

    local info = {
        name = name,
        icon = icon,
        source = SourceText(sourceType, source),
        mountType = mountTypeID and (MOUNT_TYPES[mountTypeID] or string.format("Type %d", mountTypeID)),
        isCollected = isCollected,
        faction = faction,
        isFactionSpecific = isFactionSpecific,
    }
    mountCache[mountID] = info
    return info
end

-- other mount addons already filled the tooltip in, don't add a second copy
local function HasOtherMountInfo(tooltip)
    local prefix = (tooltip:GetName() or "GameTooltip") .. "TextLeft"
    for i = 1, tooltip:NumLines() do
        local line = _G[prefix .. i]
        if line then
            local ok, text = pcall(line.GetText, line)
            if ok and text and not IsSecret(text) then
                if text:find("Vendor:") or text:find("Zone:") or text:find("Cost:") or text:find("Drop:")
                    or (text:find("Mount") and text:find("Type:")) then
                    return true
                end
            end
        end
    end
    return false
end

function MountInfo.AddToTooltip(tooltip, unit)
    if not EpicTipDB.showMountInfo or not UnitIsPlayer(unit) then return end
    if HasOtherMountInfo(tooltip) then return end

    local info = GetMountInfo(unit)
    if not info or info.name == "" then return end

    tooltip:AddLine(" ")
    tooltip:AddLine(string.format("|T%s:16:16|t %s", info.icon or "", info.name), 0.9, 0.8, 1)

    if info.mountType then
        tooltip:AddLine(L["Mount Type:"] .. " " .. info.mountType, 0.8, 0.8, 1)
    end
    if info.source ~= "Unknown" then
        tooltip:AddLine(L["Source:"] .. " " .. info.source, 0.7, 1, 0.7)
    end

    local dropRate = ET.StaticData.GetMountDropRate(info.name)
    if dropRate then
        tooltip:AddDoubleLine(L["Drop Rate:"], string.format("%.2f%%", dropRate), 0.7, 1, 0.7, 1, 0.8, 0.2)
    end

    if info.isCollected ~= nil then
        local collected = info.isCollected and "|cff00ff00Collected|r" or "|cffff6666Not Collected|r"
        tooltip:AddLine(L["Status:"] .. " " .. collected, 0.8, 0.8, 1)
    end

    if info.isFactionSpecific and info.faction then
        tooltip:AddLine(L["Faction:"] .. " " .. (info.faction == 0 and "Horde" or "Alliance"), 0.8, 0.8, 1)
    end
end
