local addonName, ET = ...
local GetItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo

local Tooltip = {}
ET.Tooltip = Tooltip
local L = ET.L

local IsSecret = ET.IsSecret
local SafeGetUnit = ET.SafeGetUnit
local TooltipHasSpell = ET.TooltipHasSpell
local GetLines = ET.GetTooltipLines
local isRetail = ET.APICompatibility.isRetail

-- per-tooltip state lives here, never as fields on blizzard's frames (taint)
local tooltipStateData = {}
ET.TooltipState = {}

function ET.TooltipState:Get(tooltip, key)
    local state = tooltipStateData[tooltip]
    return state and state[key]
end

function ET.TooltipState:Set(tooltip, key, value)
    local state = tooltipStateData[tooltip]
    if not state then
        state = {}
        tooltipStateData[tooltip] = state
    end
    state[key] = value
end

function ET.TooltipState:Clear(tooltip)
    tooltipStateData[tooltip] = nil
end

local function SafeGUID(unit)
    local ok, guid = pcall(UnitGUID, unit)
    if ok and guid and not IsSecret(guid) then return guid end
end

-- secret values in instances can make any step error; one failed step must not
-- stop the rest, so errors are caught and the tooltip carries on
local function Run(func, ...)
    pcall(func, ...)
end

local function DeferTooltipWork(tooltip, work)
    C_Timer.After(0, function() Run(work) end)
end

local function IsDescendantOfWorldMap(frame)
    local worldMap = _G.WorldMapFrame
    if not frame or not worldMap then return false end
    local current = frame
    for _ = 1, 10 do
        if current == worldMap then return true end
        local ok, parent = pcall(current.GetParent, current)
        if not ok or not parent then break end
        current = parent
    end
    return false
end

-- world quest tooltips are left to blizzard, their reward layout breaks otherwise
local function IsWorldQuestTooltip(tooltip)
    if not tooltip then return false end

    local okName, tooltipName = pcall(tooltip.GetName, tooltip)
    if okName and tooltipName and not IsSecret(tooltipName) then
        if tooltipName:find("WorldQuest") or tooltipName:find("World_Quest") then
            return true
        end
    end

    if tooltip == _G.WorldQuestTooltip or tooltip == _G.WorldQuestDataProviderTooltip then
        return true
    end

    local owner
    if tooltip.GetOwner then
        local ok, o = pcall(tooltip.GetOwner, tooltip)
        if ok then owner = o end
    end
    if not owner and tooltip.GetOwnerRegion then
        local ok, o = pcall(tooltip.GetOwnerRegion, tooltip)
        if ok then owner = o end
    end
    return owner ~= nil and IsDescendantOfWorldMap(owner)
end

Tooltip.IsWorldQuestTooltip = IsWorldQuestTooltip

local function MapOpen()
    return _G.WorldMapFrame and _G.WorldMapFrame:IsShown()
end

-- in dungeons, raids and scenarios GetUnit inside a TooltipDataProcessor callback
-- taints the chain, so there everything waits a frame and stays cosmetic
local isInRestrictedInstance = false

local instanceTypeLabels = {
    party = "Dungeon",
    raid = "Raid",
    scenario = "Scenario",
}

local function UpdateRestrictedState()
    local inInstance, instanceType = IsInInstance()
    local wasRestricted = isInRestrictedInstance
    isInRestrictedInstance = inInstance and instanceTypeLabels[instanceType] ~= nil or false

    if isInRestrictedInstance and not wasRestricted then
        print("|cff00ccffEpicTip|r |cffaaaaaa-|r Tooltip enhancements paused |cffffffff(" .. instanceTypeLabels[instanceType] .. ")|r |cffaaaaaa- Blizzard Midnight API restrictions|r")
    elseif wasRestricted and not isInRestrictedInstance then
        print("|cff00ccffEpicTip|r |cffaaaaaa-|r Tooltip enhancements |cff00ff00resumed|r")
    end
end

-- best unit token without calling tooltip:GetUnit()
local function GetRestrictedUnitToken()
    if UnitExists("mouseover") then return "mouseover" end
    if UnitExists("target") then return "target" end
    if UnitExists("focus") then return "focus" end
end

-- background always, scale/width/fonts only when the user allows it in instances
local function ApplyRestrictedCosmetics(tooltip)
    if not EpicTipDB.enabled then return end
    Run(ET.TooltipStyling.ApplyAdvancedStyling, ET.TooltipStyling, tooltip, nil)
    if not EpicTipDB.allowRestrictedCosmetics then return end
    Run(function()
        tooltip:SetScale(EpicTipDB.scale or 1.0)
        Tooltip:ApplyMaxWidthAndWrap(tooltip)
        ET.FontManager:ApplyFonts(tooltip)
    end)
end

-- only ever runs from a C_Timer callback, where GetUnit is safe
local function ApplyRestrictedUnitEnhancements(tooltip)
    if not EpicTipDB.enabled then return end
    local unit = SafeGetUnit(tooltip)
    if not unit or not UnitExists(unit) then
        unit = GetRestrictedUnitToken()
    end
    if not unit then return end

    Run(Tooltip.InsertCustomInfo, tooltip, unit)
    Run(ET.TextFiltering.FilterTooltipLines, tooltip)
    Run(ET.TextFiltering.ApplyTooltipColoring, tooltip, unit)
    pcall(tooltip.SetHeight, tooltip, 0)
    pcall(tooltip.Show, tooltip)
end

local function ShouldHideHealthBar(unit)
    if unit then
        if UnitIsPlayer(unit) then return EpicTipDB.hideHealthBar end
        return EpicTipDB.hideNPCHealthBar
    end
    -- unknown unit: only hide when both options are on
    return EpicTipDB.hideHealthBar and EpicTipDB.hideNPCHealthBar
end

local function ApplyRestrictedHealthBar()
    if not EpicTipDB.enabled or not GameTooltipStatusBar then return end
    if not (EpicTipDB.hideHealthBar or EpicTipDB.hideNPCHealthBar) then return end
    if ShouldHideHealthBar(GetRestrictedUnitToken()) then
        pcall(GameTooltipStatusBar.Hide, GameTooltipStatusBar)
    end
end

local function RestrictedPassNextFrame(tooltip)
    C_Timer.After(0, function()
        if not isInRestrictedInstance or not tooltip:IsShown() then return end
        pcall(ApplyRestrictedHealthBar)
        ApplyRestrictedCosmetics(tooltip)
        ApplyRestrictedUnitEnhancements(tooltip)
    end)
end

local function RestrictedCosmeticsNextFrame(tooltip)
    if not EpicTipDB.enabled or not EpicTipDB.allowRestrictedCosmetics then return end
    C_Timer.After(0, function()
        if isInRestrictedInstance and tooltip:IsShown() then
            ApplyRestrictedCosmetics(tooltip)
        end
    end)
end

-- inspect results per GUID, so one player's spec never shows on another's tooltip
local inspectCache = {}
local inspectCacheSize = 0
local MAX_INSPECT_CACHE = 200

local function StoreInspect(guid, spec, role, ilvl)
    if not inspectCache[guid] then
        inspectCacheSize = inspectCacheSize + 1
        if inspectCacheSize > MAX_INSPECT_CACHE then
            wipe(inspectCache)
            inspectCacheSize = 1
        end
    end
    inspectCache[guid] = { spec = spec, role = role, ilvl = ilvl }
end

local function RoundedIlvl(value)
    if type(value) ~= "number" or IsSecret(value) or value <= 0 then return nil end
    return math.floor(value + 0.5)
end

-- role, spec and item level for a player; yourself is read directly
local function GetUnitInfo(unit)
    if UnitIsUnit(unit, "player") then
        local ilvl
        if GetAverageItemLevel then
            local ok, avg = pcall(GetAverageItemLevel)
            ilvl = ok and RoundedIlvl(avg)
        end
        if not ilvl and C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel then
            local ok, val = pcall(C_PaperDollInfo.GetInspectItemLevel, "player")
            ilvl = ok and RoundedIlvl(val)
        end
        return ET.Utils:GetRole(unit), ET.Utils:GetSpec(unit), ilvl
    end
    local info = inspectCache[SafeGUID(unit) or ""]
    if info then return info.role, info.spec, info.ilvl end
    return "", "", nil
end

local function RequestInspect(unit)
    if not ET.Utils:CanInspectThrottled(unit) then return end
    local guid = SafeGUID(unit)
    if not guid then return end

    ET.Utils:TrackInspectRequest(guid)
    Tooltip.inspectedGUID = guid
    NotifyInspect(unit)
    if EpicTipDB.showPvPRating and RequestInspectHonorData then
        pcall(RequestInspectHonorData)
    end
end

local function HasLine(tooltip, label)
    for i = 1, tooltip:NumLines() do
        local left = GetLines(tooltip, i)
        if left then
            local ok, text = pcall(left.GetText, left)
            if ok and text and not IsSecret(text) and text:find(label, 1, true) then
                return true
            end
        end
    end
    return false
end

function Tooltip.InsertCustomInfo(tooltip, unit)
    if not unit or not UnitIsPlayer(unit) or not EpicTipDB.enabled then return end

    -- once per unit; the state is cleared whenever blizzard rebuilds the lines
    local guid = SafeGUID(unit)
    if guid then
        if ET.TooltipState:Get(tooltip, "processedGuid") == guid then return end
        ET.TooltipState:Set(tooltip, "processedGuid", guid)
    end

    local className, classFileName = UnitClass(unit)
    if IsSecret(className) then className = nil end
    if IsSecret(classFileName) then classFileName = nil end

    if EpicTipDB.showGuildRank then
        local guildName, guildRankName = GetGuildInfo(unit)
        if guildName and guildRankName and not IsSecret(guildRankName) and guildName ~= "" and guildRankName ~= "" then
            local label = L["Guild Rank:"]
            if not HasLine(tooltip, label) then
                tooltip:AddDoubleLine(label, guildRankName, 1, 1, 0, 0.8, 0.8, 0.8)
            end
        end
    end

    local r, g, b = 1, 1, 1
    local classColor = classFileName and RAID_CLASS_COLORS[classFileName]
    if classColor then
        r, g, b = classColor:GetRGB()
    end

    local nameLine = GetLines(tooltip, 1)
    if nameLine then
        local ok, nameText = pcall(nameLine.GetText, nameLine)
        if ok and nameText and not IsSecret(nameText) then
            if EpicTipDB.showClassIcon and not nameText:find("ClassIcon_") then
                nameLine:SetText(ET.Utils:GetClassIcon(classFileName) .. " " .. nameText)
            end
            nameLine:SetTextColor(r, g, b)
        end
    end

    for i = 1, tooltip:NumLines() do
        local left = GetLines(tooltip, i)
        local ok, text = false, nil
        if left then
            ok, text = pcall(left.GetText, left)
        end
        if ok and text and not IsSecret(text) then
            if i == 2 and not text:find("Level") and not text:find("Alliance") and not text:find("Horde") and text ~= className then
                -- second line is the guild name
                left:SetText("<" .. text .. ">")
                left:SetTextColor(0.25, 1, 0.25)
            elseif text:find("Level") or text:find("%(Player%)") then
                text = strtrim(text:gsub("%s*%(Player%)", ""))
                text = strtrim(text:gsub("%s*%(Item Level %d+%)", ""))
                text = strtrim(text:gsub("%s*Item Level: %d+", ""))
                left:SetText(text)
            elseif className and (text == className or text:find(className, 1, true)) then
                left:SetTextColor(r, g, b)
            elseif text == "Alliance" then
                left:SetTextColor(0, 0.5, 1)
            elseif text == "Horde" then
                left:SetTextColor(1, 0, 0)
            end
        end
    end

    if EpicTipDB.showTarget then
        local targetName = UnitName(unit .. "target")
        if targetName and not IsSecret(targetName) and targetName ~= "" and targetName ~= UNKNOWN then
            local label = L["Target:"]
            if not HasLine(tooltip, label) then
                tooltip:AddDoubleLine(label, targetName, 1, 1, 0, 1, 0, 0)
            end
        end
    end

    if isRetail then
        Run(ET.MythicPlusInfo.AddToTooltip, tooltip, unit)
        Run(ET.PvPInfo.AddToTooltip, tooltip, unit)
        Run(ET.MountInfo.AddToTooltip, tooltip, unit)
    end
    Run(ET.UnitAuras.ProcessUnitTooltip, tooltip, unit)

    local role, spec, ilvl = GetUnitInfo(unit)
    if EpicTipDB.showRoleIcon and role ~= "" then
        local icon = ET.Utils:GetRoleIcon(role)
        tooltip:AddDoubleLine(L["Role:"], icon ~= "" and (icon .. " " .. role) or role, 1, 1, 0, 1, 1, 1)
    end
    if EpicTipDB.showSpec and spec ~= "" then
        tooltip:AddDoubleLine(L["Specialization:"], spec, 1, 1, 0, 1, 1, 1)
    end
    if EpicTipDB.showIlvl and ilvl then
        tooltip:AddDoubleLine(L["Item Level:"], ilvl, 1, 1, 0, 1, 1, 1)
    end
end

-- only called outside restricted instances
function Tooltip.ProcessHealthBarVisibility(tooltip, unit)
    if not GameTooltipStatusBar or not UnitExists(unit) then return end
    -- when not hiding, blizzard has already shown the bar
    if ShouldHideHealthBar(unit) then
        GameTooltipStatusBar:Hide()
    end
end

function Tooltip:ApplyMaxWidthAndWrap(tooltip)
    -- world quest rewards need their natural width
    if IsWorldQuestTooltip(tooltip) then return end

    local maxW = EpicTipDB.maxTooltipWidth
    if maxW and maxW > 0 then
        local okScale, scale = pcall(tooltip.GetScale, tooltip)
        if okScale and type(scale) == "number" and scale ~= 0 and not IsSecret(scale) then
            local okWidth, width = pcall(tooltip.GetWidth, tooltip)
            if okWidth and type(width) == "number" and not IsSecret(width) and width > maxW / scale then
                pcall(tooltip.SetWidth, tooltip, maxW / scale)
            end
        end
    end

    for i = 1, tooltip:NumLines() do
        local left, right = GetLines(tooltip, i)
        if left then
            left:SetWordWrap(true)
            left:SetNonSpaceWrap(true)
            left:SetJustifyH("LEFT")
        end
        if right then
            right:SetWordWrap(true)
            right:SetNonSpaceWrap(true)
        end
    end
end

-- inline: called inside blizzard's rebuild of a unit we already did, so blizzard
-- shows the tooltip itself and the status bar is left to its OnShow hook
function Tooltip.ProcessUnitTooltip(tooltip, unit, inline)
    if not tooltip or not unit or not UnitExists(unit) then return end
    if not EpicTipDB.enabled or IsWorldQuestTooltip(tooltip) then return end

    local guid = SafeGUID(unit)
    if guid then
        if ET.TooltipState:Get(tooltip, "unitGuid") ~= guid then
            ET.TooltipState:Clear(tooltip)
            ET.TooltipState:Set(tooltip, "unitGuid", guid)
        end
        -- several hooks can land in the same frame, do the work once
        local now = GetTime()
        local last = ET.TooltipState:Get(tooltip, "lastProcessedTime")
        if last and now - last < 0.05 and ET.TooltipState:Get(tooltip, "processedGuid") == guid then
            -- other addons may have added lines since, so still re-fit
            pcall(tooltip.SetHeight, tooltip, 0)
            pcall(tooltip.Show, tooltip)
            return
        end
        ET.TooltipState:Set(tooltip, "lastProcessedTime", now)
    end

    if EpicTipDB.hideInCombat and InCombatLockdown() then return end

    local ok = pcall(function()
        tooltip:SetScale(EpicTipDB.scale or 1.0)
        Tooltip:ApplyMaxWidthAndWrap(tooltip)

        if UnitIsPlayer(unit) then
            if not UnitIsUnit(unit, "player") and not InCombatLockdown() then
                RequestInspect(unit)
            end
            Tooltip.InsertCustomInfo(tooltip, unit)
        end
        if not inline then
            Tooltip.ProcessHealthBarVisibility(tooltip, unit)
        end

        ET.TooltipStyling:ApplyAdvancedStyling(tooltip, unit)
        ET.FontManager:ApplyFonts(tooltip)
        ET.TextFiltering.FilterTooltipLines(tooltip)
        ET.TextFiltering.ApplyTooltipColoring(tooltip, unit)

        -- our work is deferred, so the tooltip was sized before our lines went in
        if not inline then
            pcall(tooltip.SetHeight, tooltip, 0)
            tooltip:Show()
        end
    end)

    if not ok then
        tooltip:SetScale(EpicTipDB.scale or 1.0)
        Tooltip:ApplyMaxWidthAndWrap(tooltip)
    end
end

local function StyleItemTooltip(tooltip)
    tooltip:SetScale(EpicTipDB.scale or 1.0)
    Tooltip:ApplyMaxWidthAndWrap(tooltip)
    ET.TooltipStyling:ApplyAdvancedStyling(tooltip, nil)
    ET.FontManager:ApplyFonts(tooltip)
end

local function EnrichItemTooltip(tooltip)
    if EpicTipDB.showItemInfo then
        ET.ItemInfo:ProcessItemTooltip(tooltip)
    end
    if EpicTipDB.showStatValues then
        local ok, _, link = pcall(tooltip.GetItem, tooltip)
        if ok and link and not IsSecret(link) then
            local itemEquipLoc = select(4, C_Item.GetItemInfoInstant(link))
            if itemEquipLoc and itemEquipLoc ~= "" then
                ET.ItemInfo:ShowUpgradeScore(tooltip, link, itemEquipLoc)
            end
        end
        ET.StatValues:ProcessStatTooltip(tooltip)
    end
end

-- tooltips that shared a frame with a quest post-call; world quest rewards fire
-- both a quest and an item post-call on the same tooltip
local questTooltipUntil = {}

local function IsQuestFlagged(tooltip)
    local expiry = questTooltipUntil[tooltip]
    return expiry and GetTime() < expiry
end

-- tooltip changes inside blizzard's processing taint the status bar's SetWatch,
-- so unit work is deferred a frame; item lines are added at once or they get lost
function Tooltip.SetupUnifiedTooltipProcessor()
    if not TooltipDataProcessor or not TooltipDataProcessor.AddTooltipPostCall or not Enum.TooltipDataType then
        -- older clients are covered by the OnShow and OnTooltipSet* hooks in Initialize
        return
    end

    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip)
        if isInRestrictedInstance or not EpicTipDB.enabled then return end
        if IsWorldQuestTooltip(tooltip) then return end

        -- blizzard just rebuilt the lines, so everything we added is gone
        local wasProcessed = ET.TooltipState:Get(tooltip, "processedGuid")
        ET.TooltipState:Clear(tooltip)

        -- a refresh of the same unit (unit frames rebuild often) is redone now,
        -- so the plain version never reaches the screen
        if wasProcessed then
            local unit = SafeGetUnit(tooltip)
            if unit and SafeGUID(unit) == wasProcessed then
                if pcall(Tooltip.ProcessUnitTooltip, tooltip, unit, true) then return end
            end
        end

        DeferTooltipWork(tooltip, function()
            local unit = SafeGetUnit(tooltip)
            if unit and UnitExists(unit) then
                Tooltip.ProcessUnitTooltip(tooltip, unit)
            end
        end)
    end)

    if Enum.TooltipDataType.Quest then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Quest, function(tooltip)
            questTooltipUntil[tooltip] = GetTime() + 2
            -- OnShow already hid the nineslice before we knew it was a quest
            ET.TooltipStyling:CleanupTooltipStyling(tooltip)
        end)
    end

    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip)
        if not EpicTipDB.enabled then return end
        if IsWorldQuestTooltip(tooltip) or IsQuestFlagged(tooltip) or MapOpen() then return end

        local primary = tooltip == GameTooltip or tooltip == ItemRefTooltip
        if isInRestrictedInstance or not primary then
            -- comparison tooltips need our background too, or the hidden nineslice leaves them clear
            DeferTooltipWork(tooltip, function()
                ET.TooltipStyling:ApplyAdvancedStyling(tooltip, nil)
            end)
            return
        end

        -- straight away, a deferred pass shows one unstyled frame on auction house hovers
        Run(StyleItemTooltip, tooltip)
        Run(EnrichItemTooltip, tooltip)
    end)

    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell, function(tooltip)
        if isInRestrictedInstance or not EpicTipDB.enabled then return end
        if IsWorldQuestTooltip(tooltip) then return end

        DeferTooltipWork(tooltip, function()
            Tooltip:ApplyMaxWidthAndWrap(tooltip)
            if EpicTipDB.showStatValues and tooltip == GameTooltip then
                ET.StatValues:ProcessStatTooltip(tooltip)
            end
        end)
    end)
end

local INSPECT_TOKENS = { "mouseover", "target", "focus" }

local function UnitFromGUID(guid)
    if UnitTokenFromGUID then
        local unit = UnitTokenFromGUID(guid)
        if unit then return unit end
    end
    for _, token in ipairs(INSPECT_TOKENS) do
        if SafeGUID(token) == guid then return token end
    end
end

local function InspectItemLevel(unit)
    if C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel then
        local ok, value = pcall(C_PaperDollInfo.GetInspectItemLevel, unit)
        local ilvl = ok and RoundedIlvl(value)
        if ilvl then return ilvl end
    end
    -- average of the equipped slots, shirt skipped
    local total, count = 0, 0
    for slot = 1, 17 do
        if slot ~= 4 then
            local link = GetInventoryItemLink(unit, slot)
            if link then
                local ok, slotIlvl = pcall(C_Item.GetDetailedItemLevelInfo, link)
                if ok and RoundedIlvl(slotIlvl) then
                    total = total + slotIlvl
                    count = count + 1
                end
            end
        end
    end
    if count > 0 then return math.floor(total / count + 0.5) end
end

function Tooltip.OnInspectReady(guid)
    -- only answer our own requests, not other addons' inspects
    if guid ~= Tooltip.inspectedGUID or not EpicTipDB.enableInspect then return end
    local unit = UnitFromGUID(guid)
    if not unit then return end

    if ET.APICompatibility.isForever then ET.ForeverTalents.ReadInspect(unit, guid) end
    StoreInspect(guid, ET.Utils:GetSpec(unit), ET.Utils:GetRole(unit), InspectItemLevel(unit))

    if GameTooltip:IsShown() and SafeGUID(SafeGetUnit(GameTooltip) or "none") == guid then
        ET.TooltipState:Clear(GameTooltip)
        pcall(GameTooltip.SetUnit, GameTooltip, unit)
    end
end

function Tooltip.OnInspectHonorUpdate()
    if not GameTooltip:IsShown() then return end
    local unit = SafeGetUnit(GameTooltip)
    if unit and UnitExists(unit) then
        ET.TooltipState:Clear(GameTooltip)
        pcall(GameTooltip.SetUnit, GameTooltip, unit)
    end
end

local function SafeHookScript(frame, scriptName, handler)
    if frame.HasScript and not frame:HasScript(scriptName) then return end
    pcall(frame.HookScript, frame, scriptName, handler)
end

function Tooltip.Initialize()
    UpdateRestrictedState()
    local zoneFrame = CreateFrame("Frame")
    zoneFrame:SetScript("OnEvent", UpdateRestrictedState)
    zoneFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    zoneFrame:RegisterEvent("PLAYER_LEAVING_WORLD")
    zoneFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")

    -- old anchorToMouse setting becomes the mouse anchoring mode
    if EpicTipDB.anchorToMouse and EpicTipDB.anchoring == "default" then
        EpicTipDB.anchoring = "mouse"
        EpicTipDB.anchorToMouse = false
    end

    ET.TooltipAnchoring:SetupAnchorHook()

    -- blizzard can show the bar again after our pass, hide it again straight away
    if GameTooltipStatusBar then
        pcall(GameTooltipStatusBar.HookScript, GameTooltipStatusBar, "OnShow", function()
            if not EpicTipDB.enabled then return end
            if isInRestrictedInstance then
                pcall(ApplyRestrictedHealthBar)
                return
            end
            local unit = UnitExists("mouseover") and "mouseover" or (UnitExists("target") and "target" or nil)
            if unit and ShouldHideHealthBar(unit) then
                GameTooltipStatusBar:Hide()
            end
        end)
    end

    GameTooltip:HookScript("OnHide", function(self)
        ET.TooltipState:Clear(self)
        questTooltipUntil[self] = nil
        ET.TooltipStyling:CleanupTooltipStyling(self)
    end)

    GameTooltip:HookScript("OnShow", function(self)
        if not EpicTipDB.enabled then return end
        if EpicTipDB.hideInCombat and InCombatLockdown() then
            self:Hide()
            return
        end
        if IsWorldQuestTooltip(self) then return end

        -- hide blizzard's backdrop now, but only when we're going to draw our own
        local restyle = (not isInRestrictedInstance or EpicTipDB.allowRestrictedCosmetics) and not MapOpen()
        if restyle and self.NineSlice then
            pcall(function()
                self.NineSlice:SetAlpha(0)
                self.NineSlice:Hide()
            end)
        end

        if isInRestrictedInstance then
            RestrictedPassNextFrame(self)
            return
        end
        if MapOpen() then return end

        C_Timer.After(0, function()
            if isInRestrictedInstance or MapOpen() or not self:IsShown() then return end
            Run(function()
                local unit = (not TooltipHasSpell(self)) and SafeGetUnit(self) or nil
                if unit and UnitExists(unit) then
                    Tooltip.ProcessUnitTooltip(self, unit)
                else
                    StyleItemTooltip(self)
                end
            end)
        end)
    end)

    -- clients without TooltipDataProcessor still fire these
    SafeHookScript(GameTooltip, "OnTooltipSetUnit", function(self)
        if not EpicTipDB.enabled or IsWorldQuestTooltip(self) then return end
        if isInRestrictedInstance then
            RestrictedPassNextFrame(self)
            return
        end
        if TooltipHasSpell(self) then return end
        local unit = SafeGetUnit(self)
        if not unit or not UnitExists(unit) then return end

        C_Timer.After(0, function()
            if isInRestrictedInstance or not self:IsShown() or TooltipHasSpell(self) then return end
            if SafeGetUnit(self) == unit and UnitExists(unit) then
                Tooltip.ProcessUnitTooltip(self, unit)
            end
        end)
    end)

    SafeHookScript(GameTooltip, "OnTooltipSetItem", function(self)
        if IsWorldQuestTooltip(self) then return end
        if isInRestrictedInstance then
            RestrictedCosmeticsNextFrame(self)
            return
        end
        if not EpicTipDB.enabled then return end
        Run(StyleItemTooltip, self)
        if self == GameTooltip or self == ItemRefTooltip then
            Run(EnrichItemTooltip, self)
        end
    end)

    SafeHookScript(GameTooltip, "OnTooltipSetSpell", function(self)
        if IsWorldQuestTooltip(self) then return end
        if isInRestrictedInstance then
            RestrictedCosmeticsNextFrame(self)
            return
        end
        if not EpicTipDB.enabled then return end
        C_Timer.After(0, function()
            if not self:IsShown() then return end
            Tooltip:ApplyMaxWidthAndWrap(self)
            if EpicTipDB.showStatValues then
                ET.StatValues:ProcessStatTooltip(self)
            end
        end)
    end)
end
