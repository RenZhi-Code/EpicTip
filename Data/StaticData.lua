local addonName, ET = ...

ET.StaticData = ET.StaticData or {}
local StaticData = ET.StaticData

-- percent chance, only for the famous rare drops
local MOUNT_DROP_RATES = {
    ["Invincible"] = 0.01,
    ["Ashes of Al'ar"] = 0.02,
    ["Mimiron's Head"] = 0.01,
    ["Amani Battle Bear"] = 0.005,
}

-- midnight season 1
local MYTHIC_PLUS = {
    dungeonKeys = {
        ["MT"]  = "Magisters' Terrace",
        ["MC"]  = "Maisara Caverns",
        ["NPX"] = "Nexus-Point Xenas",
        ["WS"]  = "Windrunner Spire",
        ["AA"]  = "Algeth'ar Academy",
        ["ST"]  = "Seat of the Triumvirate",
        ["SKY"] = "Skyreach",
        ["PS"]  = "Pit of Saron",
    },

    dungeonMounts = {
        ["Magisters' Terrace"] = "Lucent Hawkstrider",
        ["Windrunner Spire"]   = "Spectral Hawkstrider",
    },

    ratingThresholds = {
        { rating = 1500, color = {0.5, 1,   0.5}, reward = "Title: \"the Umbral\"" },
        { rating = 2000, color = {0,   1,   1  }, reward = "Mount: Calamitous Carrion" },
        { rating = 2500, color = {1,   0.5, 1  }, reward = "Gleaming Sunmote (Mythic tier set visual)" },
        { rating = 3000, color = {1,   0.8, 0  }, reward = "Mount: Convalescent Carrion" },
    },

    titleThresholds = {
        { rating = 1500, title = "the Umbral" },
        { rating = 3000, title = "the Umbral Hero" },
    },

    -- gear stops improving at +10, higher keys only give more crests
    itemLevels = {
        [0]  = { dungeon = 246, vault = 256, dungeonTrack = "Champion 1/6", vaultTrack = "Champion 4/6" },
        [2]  = { dungeon = 250, vault = 259, dungeonTrack = "Champion 2/6", vaultTrack = "Hero 1/6" },
        [3]  = { dungeon = 250, vault = 259, dungeonTrack = "Champion 2/6", vaultTrack = "Hero 1/6" },
        [4]  = { dungeon = 253, vault = 263, dungeonTrack = "Champion 3/6", vaultTrack = "Hero 2/6" },
        [5]  = { dungeon = 256, vault = 263, dungeonTrack = "Champion 4/6", vaultTrack = "Hero 2/6" },
        [6]  = { dungeon = 259, vault = 266, dungeonTrack = "Hero 1/6",     vaultTrack = "Hero 3/6" },
        [7]  = { dungeon = 259, vault = 269, dungeonTrack = "Hero 1/6",     vaultTrack = "Hero 4/6" },
        [8]  = { dungeon = 263, vault = 269, dungeonTrack = "Hero 2/6",     vaultTrack = "Hero 4/6" },
        [9]  = { dungeon = 263, vault = 269, dungeonTrack = "Hero 2/6",     vaultTrack = "Hero 4/6" },
        [10] = { dungeon = 266, vault = 272, dungeonTrack = "Hero 3/6",     vaultTrack = "Myth 1/6" },
    },

    crestDrops = {
        [2]  = { type = "Hero Dawncrest",  count = 10 },
        [3]  = { type = "Hero Dawncrest",  count = 12 },
        [4]  = { type = "Hero Dawncrest",  count = 14 },
        [5]  = { type = "Hero Dawncrest",  count = 16 },
        [6]  = { type = "Hero Dawncrest",  count = 18 },
        [7]  = { type = "Myth Dawncrest",  count = 10 },
        [8]  = { type = "Myth Dawncrest",  count = 12 },
        [9]  = { type = "Myth Dawncrest",  count = 14 },
        [10] = { type = "Myth Dawncrest",  count = 16 },
    },
}

local PVP = {
    brackets = {
        [1] = "2v2",
        [2] = "3v3",
        [4] = "RBG",
    },
    -- same ranks for every bracket
    rankThresholds = {
        { rating = 0,    rank = "Unranked",   color = {0.62, 0.62, 0.62} },
        { rating = 1,    rank = "Combatant",  color = {1,    1,    1   } },
        { rating = 1400, rank = "Challenger", color = {0.12, 0.75, 0   } },
        { rating = 1600, rank = "Rival",      color = {0,    0.44, 0.87} },
        { rating = 1800, rank = "Duelist",    color = {0.64, 0.21, 0.93} },
        { rating = 2100, rank = "Elite",      color = {1,    0.5,  0   } },
        { rating = 2400, rank = "Gladiator",  color = {1,    0.5,  0   } },
    },
}

local BELOW_RATING_COLOR = {0.8, 0.8, 0.8}

function StaticData.GetMythicPlusData()
    return MYTHIC_PLUS
end

function StaticData.GetPvPData()
    return PVP
end

function StaticData.GetPvPRank(rating)
    local result = PVP.rankThresholds[1]
    for _, entry in ipairs(PVP.rankThresholds) do
        if rating >= entry.rating then
            result = entry
        end
    end
    return result.rank, result.color
end

function StaticData.GetNextPvPRank(rating)
    for _, entry in ipairs(PVP.rankThresholds) do
        if rating < entry.rating then
            return entry.rank, entry.color, entry.rating - rating
        end
    end
    return nil, nil, 0
end

function StaticData.GetMythicRatingColor(rating)
    local thresholds = MYTHIC_PLUS.ratingThresholds
    for i = #thresholds, 1, -1 do
        if rating >= thresholds[i].rating then
            return thresholds[i].color
        end
    end
    return BELOW_RATING_COLOR
end

function StaticData.GetMythicTitle(rating)
    local thresholds = MYTHIC_PLUS.titleThresholds
    for i = #thresholds, 1, -1 do
        if rating >= thresholds[i].rating then
            return thresholds[i].title
        end
    end
end

function StaticData.GetMountDropRate(mountName)
    local rate = MOUNT_DROP_RATES[mountName]
    return rate and rate * 100
end

function StaticData.GetKeystoneItemLevel(level, isVault)
    local entry = MYTHIC_PLUS.itemLevels[math.min(level, 10)]
    if entry then
        return isVault and entry.vault or entry.dungeon
    end
end
