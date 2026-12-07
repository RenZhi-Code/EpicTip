local addonName, ET = ...

local IsSecret = ET.IsSecret
local SafeGetUnit = ET.SafeGetUnit

function ET:INSPECT_READY(event, guid)
    if not guid or IsSecret(guid) then return end
    ET.Tooltip.OnInspectReady(guid)
end

function ET:INSPECT_HONOR_UPDATE()
    ET.PvPInfo.OnInspectHonorUpdate()
    ET.Tooltip.OnInspectHonorUpdate()
end

function ET:PLAYER_TARGET_CHANGED()
    ET.Utils:ClearPendingInspects()
end

local function ProcessMouseover(unit)
    if not EpicTipDB.enabled or not GameTooltip:IsShown() then return end
    if SafeGetUnit(GameTooltip) == unit and UnitIsPlayer(unit) then
        ET.Tooltip.ProcessUnitTooltip(GameTooltip, unit)
    end
end

function ET:UPDATE_MOUSEOVER_UNIT()
    if not EpicTipDB.enabled or not GameTooltip:IsShown() then return end

    local unit = SafeGetUnit(GameTooltip)
    if not unit or not UnitExists(unit) or not UnitIsPlayer(unit) then return end

    -- the unit hooks may already have done this one
    local guid = UnitGUID(unit)
    if not IsSecret(guid) and ET.TooltipState:Get(GameTooltip, "processedGuid") ~= guid then
        C_Timer.After(0.1, function() ProcessMouseover(unit) end)
    end
end
