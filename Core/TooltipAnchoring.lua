local addonName, ET = ...

-- mouse, smart and fixed tooltip anchoring, plus the draggable anchor frame

local TooltipAnchoring = {}
ET.TooltipAnchoring = TooltipAnchoring

-- opens away from the screen edges nearest the cursor
function TooltipAnchoring:SmartAnchor(tooltip, parent)
    local screenWidth = GetScreenWidth() * UIParent:GetEffectiveScale()
    local screenHeight = GetScreenHeight() * UIParent:GetEffectiveScale()
    local cursorX, cursorY = GetCursorPosition()

    local left = cursorX > screenWidth / 2
    local low = cursorY < screenHeight / 2
    local anchor = (low and "ANCHOR_TOP" or "ANCHOR_BOTTOM") .. (left and "LEFT" or "RIGHT")
    tooltip:SetOwner(parent, anchor, left and -10 or 10, low and 10 or -10)
end

local function SavedPosition()
    return EpicTipDB.fixedAnchorPoint or "BOTTOMRIGHT", EpicTipDB.fixedAnchorX or -50, EpicTipDB.fixedAnchorY or 100
end

-- a screen position the user picked with the anchor frame
function TooltipAnchoring:FixedAnchor(tooltip, parent)
    local anchorPoint, x, y = SavedPosition()
    tooltip:SetOwner(parent, "ANCHOR_NONE")
    tooltip:ClearAllPoints()
    tooltip:SetPoint(anchorPoint, UIParent, anchorPoint, x, y)
end

local autoHideTimer

function TooltipAnchoring:CreateAnchorFrame()
    if self.anchorFrame then return self.anchorFrame end

    local frame = CreateFrame("Frame", "EpicTipAnchorFrame", UIParent, "BackdropTemplate")
    frame:SetSize(40, 40)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("DIALOG")

    frame:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    })
    frame:SetBackdropColor(0, 0, 0, 0.8)
    frame:SetBackdropBorderColor(1, 0.82, 0, 1)

    local crosshair = frame:CreateTexture(nil, "ARTWORK")
    crosshair:SetTexture("Interface\\Cursor\\CrossHairs")
    crosshair:SetSize(24, 24)
    crosshair:SetPoint("CENTER")
    crosshair:SetVertexColor(1, 0.82, 0)

    local label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("TOP", frame, "BOTTOM", 0, -4)
    label:SetText("|cFFFFD700EpicTip Anchor|r")

    local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hint:SetPoint("TOP", label, "BOTTOM", 0, -2)
    hint:SetText("|cFF999999Drag to position|r")

    frame:SetScript("OnDragStart", function(f)
        f:StartMoving()
    end)

    frame:SetScript("OnDragStop", function(f)
        f:StopMovingOrSizing()
        self:SaveAnchorPosition(f)
    end)

    -- right click hides it
    frame:SetScript("OnMouseUp", function(f, button)
        if button == "RightButton" then
            f:Hide()
        end
    end)

    -- hides itself after 15 seconds
    frame:SetScript("OnShow", function(f)
        if autoHideTimer then autoHideTimer:Cancel() end
        autoHideTimer = C_Timer.NewTimer(15, function() f:Hide() end)
    end)
    frame:SetScript("OnHide", function()
        if autoHideTimer then autoHideTimer:Cancel() end
        autoHideTimer = nil
    end)

    frame:Hide()
    self.anchorFrame = frame
    return frame
end

-- x and y of each anchor point as fractions of the screen
local ANCHOR_COORDS = {
    TOPLEFT     = { 0, 1 },
    TOP         = { 0.5, 1 },
    TOPRIGHT    = { 1, 1 },
    LEFT        = { 0, 0.5 },
    CENTER      = { 0.5, 0.5 },
    RIGHT       = { 1, 0.5 },
    BOTTOMLEFT  = { 0, 0 },
    BOTTOM      = { 0.5, 0 },
    BOTTOMRIGHT = { 1, 0 },
}

-- saves the frame position relative to whichever screen third it sits in
function TooltipAnchoring:SaveAnchorPosition(frame)
    local screenWidth = GetScreenWidth()
    local screenHeight = GetScreenHeight()

    local centerX, centerY = frame:GetCenter()
    if not centerX or not centerY then return end

    local xZone = centerX < screenWidth / 3 and "LEFT" or centerX > screenWidth * 2 / 3 and "RIGHT" or ""
    local yZone = centerY < screenHeight / 3 and "BOTTOM" or centerY > screenHeight * 2 / 3 and "TOP" or ""

    local anchorPoint
    if yZone == "" and xZone == "" then
        anchorPoint = "CENTER"
    elseif yZone == "" then
        anchorPoint = xZone
    elseif xZone == "" then
        anchorPoint = yZone
    else
        anchorPoint = yZone .. xZone
    end

    local ref = ANCHOR_COORDS[anchorPoint]
    EpicTipDB.fixedAnchorPoint = anchorPoint
    EpicTipDB.fixedAnchorX = math.floor(centerX - ref[1] * screenWidth + 0.5)
    EpicTipDB.fixedAnchorY = math.floor(centerY - ref[2] * screenHeight + 0.5)

    frame:ClearAllPoints()
    frame:SetPoint(anchorPoint, UIParent, anchorPoint, EpicTipDB.fixedAnchorX, EpicTipDB.fixedAnchorY)
end

-- toggles the anchor frame at the saved position
function TooltipAnchoring:ShowAnchorFrame()
    local frame = self:CreateAnchorFrame()
    local anchorPoint, x, y = SavedPosition()
    frame:ClearAllPoints()
    frame:SetPoint(anchorPoint, UIParent, anchorPoint, x, y)

    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
    end
end

function TooltipAnchoring:SetupAnchorHook()
    hooksecurefunc("GameTooltip_SetDefaultAnchor", function(tooltip, parent)
        if not EpicTipDB.enabled then return end
        -- world quest tooltips keep blizzard's placement
        if ET.Tooltip.IsWorldQuestTooltip(tooltip) then return end

        local anchoring = EpicTipDB.anchoring
        if anchoring == "mouse" then
            tooltip:SetOwner(parent, "ANCHOR_CURSOR")
        elseif anchoring == "smart" then
            self:SmartAnchor(tooltip, parent)
        elseif anchoring == "fixed" then
            self:FixedAnchor(tooltip, parent)
        end
    end)
end
