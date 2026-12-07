local addonName, ET = ...

ET.MythicPlusInfo = ET.MythicPlusInfo or {}
local MythicPlusInfo = ET.MythicPlusInfo
local L = ET.L
local IsSecret = ET.IsSecret

-- mythic+ is retail only
if not ET.APICompatibility.isRetail then return end

local function Summarize(summary)
    if not summary or not summary.currentSeasonScore then return nil end
    local result = {}

    if summary.currentSeasonScore > 0 then
        result.score = summary.currentSeasonScore
        local ok, color = pcall(C_ChallengeMode.GetDungeonScoreRarityColor, result.score)
        if ok and color and color.GetRGB then result.scoreColor = color end
    end

    if summary.runs then
        local highest, total, completed = 0, 0, 0
        for _, run in ipairs(summary.runs) do
            if run.bestRunLevel and run.bestRunLevel > 0 then
                total = total + 1
                if run.finishedSuccess then
                    completed = completed + 1
                    if run.bestRunLevel > highest then highest = run.bestRunLevel end
                end
            end
        end
        if highest > 0 then result.highestKey = highest end
        result.totalRuns = total
        result.completedRuns = completed
    end

    return (result.score or result.highestKey) and result or nil
end

-- yourself is looked up by unit token, everyone else by guid
function MythicPlusInfo.GetMythicPlusRating(unit)
    if not UnitIsPlayer(unit) then return nil end
    local key = "player"
    if not UnitIsUnit(unit, "player") then
        key = UnitGUID(unit)
        if not key or IsSecret(key) then return nil end
    end
    local ok, summary = pcall(C_PlayerInfo.GetPlayerMythicPlusRatingSummary, key)
    return ok and Summarize(summary) or nil
end

function MythicPlusInfo.AddToTooltip(tooltip, unit)
    if not EpicTipDB.showMythicRating then return end
    local data = MythicPlusInfo.GetMythicPlusRating(unit)
    if not data then return end

    local format = EpicTipDB.mythicRatingFormat or "both"
    local text
    if format == "score" then
        text = data.score and tostring(data.score)
    elseif format == "key" then
        text = data.highestKey and ("+" .. data.highestKey)
    else
        local key = data.highestKey and ("|cffffff99(+" .. data.highestKey .. ")|r")
        text = data.score and key and (data.score .. " " .. key) or (data.score and tostring(data.score)) or key
    end
    if not text then return end

    -- blizzard's score colour first, our thresholds otherwise
    local r, g, b = 1, 0.5, 0
    if data.scoreColor then
        local ok, cr, cg, cb = pcall(data.scoreColor.GetRGB, data.scoreColor)
        if ok and cr then r, g, b = cr, cg, cb end
    elseif data.score then
        local color = ET.StaticData.GetMythicRatingColor(data.score)
        if color then r, g, b = color[1], color[2], color[3] end
    end
    tooltip:AddDoubleLine(L["Mythic+ Rating:"], text, 1, 0.5, 0, r, g, b)

    if data.score then
        local title = ET.StaticData.GetMythicTitle(data.score)
        if title then
            tooltip:AddLine("|cFFFFD700" .. title .. "|r", 1, 1, 1)
        end

        local thresholds = ET.StaticData.GetMythicPlusData().ratingThresholds
        for _, threshold in ipairs(thresholds or {}) do
            if data.score < threshold.rating then
                local color = threshold.color
                tooltip:AddDoubleLine(string.format("|cffaaaaaaNext reward (%d pts):|r", threshold.rating - data.score),
                    threshold.reward, 1, 1, 1, color[1], color[2], color[3])
                break
            end
        end
    end

    if EpicTipDB.mythicRatingDetails and data.totalRuns then
        tooltip:AddLine(" ")
        tooltip:AddLine(string.format("%d/%d runs completed", data.completedRuns, data.totalRuns), 0.8, 0.8, 0.8)
        if data.totalRuns > 0 then
            local rate = math.floor(data.completedRuns / data.totalRuns * 100)
            local cr, cg, cb = 0.5, 1, 0.5
            if rate < 50 then
                cr, cg, cb = 1, 0.5, 0.5
            elseif rate < 80 then
                cr, cg, cb = 1, 1, 0.5
            end
            tooltip:AddLine(rate .. "% success rate", cr, cg, cb)
        end
    end
end
