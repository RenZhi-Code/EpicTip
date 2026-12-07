local addonName, ET = ...

local GetInspectSpecialization = C_SpecializationInfo and C_SpecializationInfo.GetInspectSpecialization or GetInspectSpecialization
local GetSpecialization = C_SpecializationInfo and C_SpecializationInfo.GetSpecialization or GetSpecialization
local GetSpecializationInfo = C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo or GetSpecializationInfo
local GetSpecializationInfoByID = GetSpecializationInfoByID
local GetTime = GetTime
local UnitGUID = UnitGUID
local UnitIsPlayer = UnitIsPlayer
local CanInspect = CanInspect
local InCombatLockdown = InCombatLockdown
local IsSecret = ET.IsSecret

local INSPECT_THROTTLE = 1.0
local MAX_PENDING_INSPECTS = 50

-- the unit token a tooltip is showing, or nil
function ET.SafeGetUnit(tooltip)
    if not tooltip or not tooltip.GetUnit then return nil end
    local ok, _, unit = pcall(tooltip.GetUnit, tooltip)
    if not ok or not unit or IsSecret(unit) then return nil end
    return unit
end

-- true if the tooltip shows a spell; GetSpell returns name, rank, id
function ET.TooltipHasSpell(tooltip)
    if not tooltip or not tooltip.GetSpell then return false end
    local ok, spellName, _, spellId = pcall(tooltip.GetSpell, tooltip)
    if not ok then return false end
    if spellId and not IsSecret(spellId) then return true end
    if spellName and not IsSecret(spellName) then return true end
    return false
end

-- left and right font strings for a tooltip line; found ones are cached, missing
-- ones are looked up again because blizzard creates lines as they are needed
local lineCache = setmetatable({}, { __mode = "k" })

function ET.GetTooltipLines(tooltip, i)
    local cache = lineCache[tooltip]
    if not cache then
        cache = { left = {}, right = {} }
        lineCache[tooltip] = cache
    end
    local left, right = cache.left[i], cache.right[i]
    if not left or not right then
        local name = tooltip:GetName()
        if not name then return nil, nil end
        left = left or _G[name .. "TextLeft" .. i]
        right = right or _G[name .. "TextRight" .. i]
        cache.left[i], cache.right[i] = left, right
    end
    return left, right
end

local Utils = {
    pendingInspects = {},
    inspectCount = 0,
}
ET.Utils = Utils

-- own spec when inspect data isn't there yet
local function GetSpecID(unit)
    local specID = GetInspectSpecialization and GetInspectSpecialization(unit)
    if IsSecret(specID) then return nil end
    if (not specID or specID == 0) and UnitIsUnit(unit, "player") then
        local idx = GetSpecialization and GetSpecialization()
        if idx then
            specID = GetSpecializationInfo and GetSpecializationInfo(idx)
        end
    end
    if specID and specID ~= 0 then return specID end
end

function Utils:GetSpec(unit)
    if not unit then return "" end
    if ET.APICompatibility.isForever then return ET.ForeverTalents.GetSpec(unit) end

    local specID = GetSpecID(unit)
    if specID and GetSpecializationInfoByID then
        local _, name = GetSpecializationInfoByID(specID)
        return name or ""
    end
    return ""
end

local ROLE_NAMES = { TANK = "Tank", HEALER = "Healer", DAMAGER = "DPS" }

function Utils:GetRole(unit)
    if not unit then return "" end
    if ET.APICompatibility.isForever then
        local role = UnitGroupRolesAssigned(unit)
        if IsSecret(role) then return "" end
        return ROLE_NAMES[role] or ""
    end

    local specID = GetSpecID(unit)
    if specID and GetSpecializationInfoByID then
        local _, _, _, _, role = GetSpecializationInfoByID(specID)
        return ROLE_NAMES[role] or ""
    end
    return ""
end

function Utils:CanInspectThrottled(unit)
    if not EpicTipDB or not EpicTipDB.enableInspect then return false end
    if InCombatLockdown() then return false end
    if not UnitIsPlayer(unit) then return false end
    -- range check first, classic prints "too far away" otherwise
    if not CheckInteractDistance(unit, 1) then return false end
    if not CanInspect(unit) then return false end

    local guid = UnitGUID(unit)
    if not guid or IsSecret(guid) then return false end

    if self.inspectCount >= MAX_PENDING_INSPECTS then
        self:CleanupInspectCache()
        if self.inspectCount >= MAX_PENDING_INSPECTS then return false end
    end

    local last = self.pendingInspects[guid]
    if last and GetTime() - last < INSPECT_THROTTLE then return false end
    return true
end

function Utils:CleanupInspectCache()
    local cutoff = GetTime() - INSPECT_THROTTLE * 2
    for guid, timestamp in pairs(self.pendingInspects) do
        if timestamp < cutoff then
            self.pendingInspects[guid] = nil
            self.inspectCount = self.inspectCount - 1
        end
    end
end

function Utils:TrackInspectRequest(guid)
    if not guid or IsSecret(guid) then return end
    if not self.pendingInspects[guid] then
        self.inspectCount = self.inspectCount + 1
    end
    self.pendingInspects[guid] = GetTime()
end

function Utils:ClearPendingInspects()
    wipe(self.pendingInspects)
    self.inspectCount = 0
end

local CLASS_ICON = "|T%s:16:16:0:0:64:64:4:60:4:60|t"
local CLASS_ICON_PATH = "|TInterface\\Icons\\ClassIcon_%s:16:16:0:0:64:64:4:60:4:60|t"

function Utils:GetClassIcon(classFileName)
    if not classFileName or classFileName == "" then
        return "|TInterface\\Icons\\INV_Misc_QuestionMark:16:16:0:0:64:64:4:60:4:60|t"
    end
    if classFileName == "DEATHKNIGHT" then
        return CLASS_ICON_PATH:format("DeathKnight")
    elseif classFileName == "DEMONHUNTER" then
        return CLASS_ICON_PATH:format("DemonHunter")
    end
    if GetClassIcon then
        local icon = GetClassIcon(classFileName)
        if icon then return CLASS_ICON:format(icon) end
    end
    return CLASS_ICON_PATH:format(classFileName:sub(1, 1):upper() .. classFileName:sub(2):lower())
end

local ROLE_ICONS = {
    Tank = "|TInterface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES:16:16:0:0:64:64:0:19:22:41|t",
    Healer = "|TInterface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES:16:16:0:0:64:64:20:39:1:20|t",
    DPS = "|TInterface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES:16:16:0:0:64:64:20:39:22:41|t",
}

function Utils:GetRoleIcon(role)
    return ROLE_ICONS[role] or ""
end
