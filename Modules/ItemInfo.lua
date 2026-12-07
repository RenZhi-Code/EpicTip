local addonName, ET = ...
local GetItemInfo = C_Item.GetItemInfo
local GetDetailedItemLevelInfo = C_Item.GetDetailedItemLevelInfo
-- C_Item.GetItemStats is retail and forever only; the classic clients have the global
local GetItemStats = C_Item.GetItemStats or GetItemStats

ET.ItemInfo = ET.ItemInfo or {}
local ItemInfo = ET.ItemInfo
local L = ET.L
local IsSecret = ET.IsSecret

local SLOTS = {
    INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3,
    INVTYPE_BODY = 4, INVTYPE_CHEST = 5, INVTYPE_ROBE = 5,
    INVTYPE_WAIST = 6, INVTYPE_LEGS = 7, INVTYPE_FEET = 8,
    INVTYPE_WRIST = 9, INVTYPE_HAND = 10, INVTYPE_FINGER = { 11, 12 },
    INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = 15,
    INVTYPE_WEAPON = 16, INVTYPE_2HWEAPON = 16, INVTYPE_WEAPONMAINHAND = 16,
    INVTYPE_WEAPONOFFHAND = 17, INVTYPE_SHIELD = 17, INVTYPE_HOLDABLE = 17,
    INVTYPE_RANGED = 18, INVTYPE_THROWN = 18, INVTYPE_RANGEDRIGHT = 18, INVTYPE_RELIC = 18
}

-- equipped link and item level per equip location, rebuilt only after gear changes
local equipped = {}
local equippedDirty = true
local equipFrame

local function SlotEntry(slot)
    local link = GetInventoryItemLink("player", slot)
    if link then
        return { link = link, level = GetDetailedItemLevelInfo(link) or 0 }
    end
end

local function UpdateEquipped()
    if not equipFrame then
        equipFrame = CreateFrame("Frame")
        equipFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        equipFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
        equipFrame:SetScript("OnEvent", function() equippedDirty = true end)
    end
    if not equippedDirty then return end
    equippedDirty = false

    wipe(equipped)
    for equipLoc, slot in pairs(SLOTS) do
        if type(slot) == "table" then
            local items = {}
            for _, s in ipairs(slot) do
                items[#items + 1] = SlotEntry(s)
            end
            equipped[equipLoc] = items
        else
            equipped[equipLoc] = SlotEntry(slot)
        end
    end
end

-- first equipped item for the location; rings and trinkets use the first slot
local function EquippedLink(equipLoc)
    UpdateEquipped()
    local entry = equipped[equipLoc]
    if not entry then return nil end
    if entry.link then return entry.link end
    return entry[1] and entry[1].link
end

-- lowest equipped level, so rings and trinkets compare conservatively
local function EquippedLevel(equipLoc)
    UpdateEquipped()
    local entry = equipped[equipLoc]
    if not entry then return nil end
    if entry.level then return entry.level end
    local lowest
    for _, item in ipairs(entry) do
        if not lowest or item.level < lowest then lowest = item.level end
    end
    return lowest
end

local allStats = {}

function ItemInfo:ShowDetailedComparison(tooltip, itemLink, itemEquipLoc)
    local itemStats = GetItemStats(itemLink)
    if not itemStats then return end

    tooltip:AddLine(" ", 1, 1, 1)

    local equippedLink = EquippedLink(itemEquipLoc)
    if not equippedLink then
        tooltip:AddLine("|cFFFFD700Comparison:|r", 1, 1, 1)
        tooltip:AddLine("|cff999999No equipped item in this slot|r", 0.6, 0.6, 0.6)
        return
    end

    local equippedStats = GetItemStats(equippedLink)
    if not equippedStats then
        tooltip:AddLine("|cFFFFD700Comparison:|r", 1, 1, 1)
        tooltip:AddLine("|cff999999Unable to get equipped item stats|r", 0.6, 0.6, 0.6)
        return
    end

    tooltip:AddLine("|cFFFFD700Comparison with equipped item:|r", 1, 1, 1)

    wipe(allStats)
    for stat in pairs(itemStats) do allStats[stat] = true end
    for stat in pairs(equippedStats) do allStats[stat] = true end

    local hasDifferences = false
    for statName in pairs(allStats) do
        local difference = (itemStats[statName] or 0) - (equippedStats[statName] or 0)
        if difference ~= 0 then
            hasDifferences = true
            local label = statName:gsub("ITEM_MOD_", ""):gsub("_SHORT", ""):gsub("_", " "):gsub("^%l", string.upper)
            local color = difference < 0 and "|cffff0000" or "|cff00ff00"
            local sign = difference < 0 and "" or "+"
            tooltip:AddDoubleLine(label .. ":", string.format("%s%s%d|r", color, sign, difference), 1, 1, 1, 1, 1, 1)
        end
    end

    if not hasDifferences then
        tooltip:AddLine("|cff999999No stat differences|r", 0.6, 0.6, 0.6)
    end
end

function ItemInfo:GetItemSource(itemID)
    local ok, invType = pcall(C_Item.GetItemInventoryTypeByID, itemID)
    if ok and invType then
        return "Equipment"
    end
    local classID = select(12, GetItemInfo(itemID))
    if classID == Enum.ItemClass.Questitem then return "Quest" end
    if classID == Enum.ItemClass.Consumable then return "Consumable" end
    return "Unknown"
end

local function DungeonFromKeystone(mpData, keystoneName)
    if not mpData.dungeonKeys or not keystoneName then return nil end
    for _, dungeon in pairs(mpData.dungeonKeys) do
        if keystoneName:find(dungeon, 1, true) then return dungeon end
    end
end

-- keystone level is the item level in the link
local function AddKeystoneRewards(tooltip, keyLevel, keystoneName)
    local StaticData = ET.StaticData
    local mpData = StaticData.GetMythicPlusData()
    local bracket = math.min(keyLevel, 10)
    local gearIlvl = StaticData.GetKeystoneItemLevel(keyLevel, false)
    local vaultIlvl = StaticData.GetKeystoneItemLevel(keyLevel, true)
    local ilvlData = mpData.itemLevels and mpData.itemLevels[bracket]
    local crestData = mpData.crestDrops and mpData.crestDrops[bracket]

    tooltip:AddLine(" ", 1, 1, 1)
    tooltip:AddLine("|cFFFFD700Mythic+ Rewards (Season 1)|r", 1, 1, 1)

    if gearIlvl then
        local track = ilvlData and ilvlData.dungeonTrack and (" |cffaaaaaa(" .. ilvlData.dungeonTrack .. ")|r") or ""
        tooltip:AddDoubleLine("End of Dungeon:", gearIlvl .. " ilvl" .. track, 0.8, 0.8, 1, 1, 1, 1)
    end
    if vaultIlvl then
        local track = ilvlData and ilvlData.vaultTrack and (" |cffaaaaaa(" .. ilvlData.vaultTrack .. ")|r") or ""
        tooltip:AddDoubleLine("Great Vault:", vaultIlvl .. " ilvl" .. track, 0.8, 0.8, 1, 1, 1, 1)
    end
    if crestData then
        tooltip:AddDoubleLine("Crests:", crestData.count .. "x " .. crestData.type, 0.8, 0.8, 1, 1, 0.8, 0)
    end

    local dungeon = DungeonFromKeystone(mpData, keystoneName)
    local mount = dungeon and mpData.dungeonMounts and mpData.dungeonMounts[dungeon]
    if mount then
        tooltip:AddDoubleLine("Mount Drop:", mount, 0.5, 1, 0.5, 1, 1, 1)
    end
end

local function ItemLevelOf(link)
    local ok, level = pcall(C_Item.GetDetailedItemLevelInfo, link)
    if ok and level and level > 0 then return level end
    local okStats, stats = pcall(GetItemStats, link)
    if okStats and stats and stats.ITEM_MOD_ITEM_LEVEL then return stats.ITEM_MOD_ITEM_LEVEL end
end

function ItemInfo:ProcessItemTooltip(tooltip)
    if ET.Tooltip.IsWorldQuestTooltip(tooltip) then return end

    local ok, name, link = pcall(tooltip.GetItem, tooltip)
    if not ok or not link or IsSecret(link) then return end

    local itemID = C_Item.GetItemInfoInstant(link)
    if not itemID then return end

    local itemName, _, _, itemLevel, _, itemType, itemSubType, itemStackCount, itemEquipLoc = GetItemInfo(itemID)
    if not itemName then return end
    itemLevel = ItemLevelOf(link) or itemLevel

    if ET.APICompatibility.isRetail and itemSubType and itemSubType:find("Keystone") and itemLevel and itemLevel > 0 then
        AddKeystoneRewards(tooltip, itemLevel, name)
    end

    if itemType then
        local typeText = itemType
        if itemSubType and itemSubType ~= itemType then
            typeText = itemType .. " - " .. itemSubType
        end
        tooltip:AddDoubleLine(L["Type:"], typeText, 0.8, 0.8, 1, 1, 1, 1)
    end

    local isGear = itemEquipLoc and itemEquipLoc ~= ""
    if isGear then
        tooltip:AddDoubleLine(L["Slot:"], _G[itemEquipLoc] or itemEquipLoc, 0.8, 0.8, 1, 1, 1, 1)
    end

    if isGear and itemLevel and itemLevel > 0 then
        local equippedLevel = EquippedLevel(itemEquipLoc)
        if equippedLevel then
            local diff = itemLevel - equippedLevel
            local text, r, g, b
            if diff > 0 then
                text, r, g, b = string.format("(+%d)", diff), 0, 1, 0
            elseif diff < 0 then
                text, r, g, b = string.format("(%d)", diff), 1, 0, 0
            else
                text, r, g, b = "(=)", 1, 1, 0
            end
            tooltip:AddDoubleLine(L["Item Level:"], string.format("%d %s", itemLevel, text), 0.8, 0.8, 1, r, g, b)
        else
            tooltip:AddDoubleLine(L["Item Level:"], tostring(itemLevel), 0.8, 0.8, 1, 1, 1, 1)
        end
    end

    if itemStackCount and itemStackCount > 1 then
        tooltip:AddDoubleLine(L["Stack:"], tostring(itemStackCount), 0.8, 0.8, 1, 1, 1, 1)
    end

    tooltip:AddDoubleLine(L["Source:"], self:GetItemSource(itemID), 0.5, 1, 0.5, 1, 1, 1)

    if isGear then
        if IsShiftKeyDown() then
            self:ShowDetailedComparison(tooltip, link, itemEquipLoc)
        else
            tooltip:AddLine(" ", 1, 1, 1)
            tooltip:AddLine("|cff999999Press Shift to compare|r", 0.6, 0.6, 0.6)
        end
    end
end

-- weighted upgrade % against the equipped item, for the current spec
function ItemInfo:ShowUpgradeScore(tooltip, itemLink, itemEquipLoc)
    if not ET.APICompatibility.isRetail then return end
    local equippedLink = EquippedLink(itemEquipLoc)
    if not equippedLink then return end

    local newScore = ET.StatValues:CalculateItemValue(itemLink)
    local equippedScore = ET.StatValues:CalculateItemValue(equippedLink)
    if equippedScore <= 0 then return end

    local pct = (newScore - equippedScore) / equippedScore * 100
    if math.abs(pct) < 0.1 then return end

    local specLabel = ""
    local specIndex = GetSpecialization()
    if specIndex then
        local _, specName = GetSpecializationInfo(specIndex)
        if specName then specLabel = " for " .. specName end
    end

    tooltip:AddLine(" ", 1, 1, 1)
    if pct > 0 then
        tooltip:AddLine(string.format("|cff00ff00Upgrade: +%.1f%%%s|r", pct, specLabel), 0, 1, 0)
    else
        tooltip:AddLine(string.format("|cffff4444Downgrade: %.1f%%%s|r", pct, specLabel), 1, 0.27, 0.27)
    end
end
