local addonName, ET = ...
if not ET.APICompatibility.isForever then return end

local talents = {}
ET.ForeverTalents = talents
local IsSecret = ET.IsSecret
local names = {
    WARRIOR = { "Arms", "Fury", "Protection" },
    PALADIN = { "Holy", "Protection", "Retribution" },
    HUNTER = { "Beast Mastery", "Marksmanship", "Survival" },
    ROGUE = { "Assassination", "Combat", "Subtlety" },
    PRIEST = { "Discipline", "Holy", "Shadow" },
    SHAMAN = { "Elemental", "Enhancement", "Restoration" },
    MAGE = { "Arcane", "Fire", "Frost" },
    WARLOCK = { "Affliction", "Demonology", "Destruction" },
    DRUID = { "Balance", "Feral", "Restoration" },
}
local cache, count = {}, 0
local ownSpec

local function Read(unit, configID)
    if not configID then return end
    local _, class = UnitClass(unit)
    if IsSecret(class) or not class or not names[class] then return end
    local config = C_Traits.GetConfigInfo(configID)
    if not config or not config.treeIDs or #config.treeIDs == 0 then return end
    local a, b, c = 0, 0, 0
    for _, tree in ipairs(config.treeIDs) do
        local nodes = C_Traits.GetTreeNodes(tree)
        if not nodes then return end
        for _, id in ipairs(nodes) do
            local node = C_Traits.GetNodeInfo(configID, id)
            if not node or IsSecret(node.posX) or IsSecret(node.ranksPurchased) then return end
            -- forever lays out the three vanilla tabs side by side
            if node.posX < 4000 then a = a + node.ranksPurchased
            elseif node.posX < 8000 then b = b + node.ranksPurchased
            else c = c + node.ranksPurchased end
        end
    end
    if a + b + c == 0 then return "" end
    local tab = a >= b and a >= c and 1 or b >= c and 2 or 3
    return names[class][tab] .. (" (%d/%d/%d)"):format(a, b, c)
end

function talents.ReadInspect(unit, guid)
    if not C_Traits.HasValidInspectData() then return end
    local actual = UnitGUID(unit)
    if IsSecret(actual) or actual ~= guid then return end
    local spec = Read(unit, Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID)
    if spec == nil then return end
    if count >= 64 then wipe(cache); count = 0 end
    if not cache[guid] then count = count + 1 end
    cache[guid] = { spec = spec, time = GetTime() }
end

function talents.GetSpec(unit)
    if UnitIsUnit(unit, "player") then
        if ownSpec == nil then ownSpec = Read(unit, C_ClassTalents.GetActiveConfigID()) end
        return ownSpec or ""
    end
    if not EpicTipDB or not EpicTipDB.enableInspect then return "" end
    local guid = UnitGUID(unit)
    if IsSecret(guid) or not guid then return "" end
    local entry = cache[guid]
    return entry and GetTime() - entry.time < 60 and entry.spec or ""
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "PLAYER_ENTERING_WORLD" }) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function() ownSpec = nil end)
