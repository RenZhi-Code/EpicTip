local addonName, ET = ...

ET.PvPInfo = ET.PvPInfo or {}
local PvPInfo = ET.PvPInfo
local L = ET.L
local IsSecret = ET.IsSecret

-- rated pvp is retail only
if not ET.APICompatibility.isRetail then return end

local BRACKETS = { 1, 2, 4 }

-- reads one bracket as rating, played, won for each bracket
local function CollectRatings(read)
    local ratings, highest = {}, 0
    for _, bracket in ipairs(BRACKETS) do
        local rating, played, won = read(bracket)
        if rating and not IsSecret(rating) and rating > 0 then
            ratings[bracket] = { rating = rating, seasonPlayed = played or 0, seasonWon = won or 0 }
            if rating > highest then highest = rating end
        end
    end
    if highest > 0 then return { ratings = ratings, highest = highest } end
end

local function ReadSelf(bracket)
    local rating, _, _, played, won = GetPersonalRatedInfo(bracket)
    return rating, played, won
end

local function ReadInspect(bracket)
    return GetInspectArenaData(bracket)
end

-- inspect results per guid, filled when INSPECT_HONOR_UPDATE answers our request
local inspectCache = {}
local inspectCacheSize = 0

function PvPInfo.OnInspectHonorUpdate()
    local guid = ET.Tooltip.inspectedGUID
    if not guid or not HasInspectHonorData() then return end
    local ok, data = pcall(CollectRatings, ReadInspect)
    if not ok or not data then return end
    if not inspectCache[guid] then
        inspectCacheSize = inspectCacheSize + 1
        if inspectCacheSize > 200 then
            wipe(inspectCache)
            inspectCacheSize = 1
        end
    end
    inspectCache[guid] = data
end

function PvPInfo.GetPvPRating(unit)
    if UnitIsUnit(unit, "player") then
        local ok, data = pcall(CollectRatings, ReadSelf)
        return ok and data or nil
    end
    local guid = UnitGUID(unit)
    if guid and not IsSecret(guid) then return inspectCache[guid] end
end

function PvPInfo.AddToTooltip(tooltip, unit)
    if not EpicTipDB.showPvPRating then return end
    local data = PvPInfo.GetPvPRating(unit)
    if not data then return end
    local StaticData = ET.StaticData

    tooltip:AddLine(L["PvP Rating:"], 0.5, 1, 0.5)

    local nextRank, nextColor, needed
    for _, bracket in ipairs(BRACKETS) do
        local entry = data.ratings[bracket]
        if entry then
            local name = StaticData.GetPvPData().brackets[bracket]
            local rank, color = StaticData.GetPvPRank(entry.rating)
            rank, color = rank or name, color or { 1, 1, 1 }
            local ratingText = string.format("%d |cff%02x%02x%02x(%s)|r",
                entry.rating, color[1] * 255, color[2] * 255, color[3] * 255, rank)

            local winText = ""
            if entry.seasonPlayed > 0 then
                winText = string.format(" |cffaaaaaa%dW/%dL (%d%%)|r", entry.seasonWon,
                    entry.seasonPlayed - entry.seasonWon,
                    math.floor(entry.seasonWon / entry.seasonPlayed * 100 + 0.5))
            end

            tooltip:AddDoubleLine("  " .. name .. ":", ratingText .. winText, 0.8, 0.8, 0.8, 1, 1, 1)

            if entry.rating == data.highest then
                nextRank, nextColor, needed = StaticData.GetNextPvPRank(entry.rating)
            end
        end
    end

    -- next rank for the best bracket
    if nextRank and needed and needed > 0 then
        local c = nextColor or { 1, 1, 1 }
        tooltip:AddDoubleLine(string.format("|cffaaaaaaNext rank (%d pts):|r", needed), nextRank, 1, 1, 1, c[1], c[2], c[3])
    end
end
