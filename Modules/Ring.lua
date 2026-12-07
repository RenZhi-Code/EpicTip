local addonName, ET = ...

ET.Ring = ET.Ring or {}
local Ring = ET.Ring

Ring.textures = {
    Thin    = "Interface\\AddOns\\EpicTip\\Media\\Ring_10px.tga",
    Solid   = "Interface\\AddOns\\EpicTip\\Media\\Ring_20px.tga",
    Default = "Interface\\AddOns\\EpicTip\\Media\\Ring_30px.tga",
    Thick   = "Interface\\AddOns\\EpicTip\\Media\\Ring_40px.tga"
}

local UPDATE_INTERVAL = 0.05

local ring, tex, ticker

local function GetColor(db)
    if db.useHighVis then
        return 0, 1, 0
    end
    if db.useClassColor then
        local _, classFile = UnitClass("player")
        if classFile then
            return ET.ColorUtils:GetClassColor(classFile)
        end
    end
    return db.customColor.r, db.customColor.g, db.customColor.b
end

function Ring.UpdateAppearance()
    if not ring then return end
    local db = EpicTipDB.ring
    local alpha = InCombatLockdown() and db.inCombatAlpha or db.outCombatAlpha
    tex:SetTexture(Ring.textures[db.textureKey] or Ring.textures.Default)
    tex:SetVertexColor(GetColor(db))
    tex:SetAlpha(type(alpha) == "number" and alpha or 1)
    ring:SetSize(db.ringRadius * 2, db.ringRadius * 2)
end

local function FollowCursor()
    local x, y = GetCursorPosition()
    local scale = ring:GetEffectiveScale()
    ring:ClearAllPoints()
    ring:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
end

function Ring.Initialize()
    if ring then return end

    ring = CreateFrame("Frame", nil, UIParent)
    ring:SetFrameStrata("TOOLTIP")
    ring:SetSize(64, 64)
    ring:SetPoint("CENTER", 0, 0)
    ring:Hide()

    tex = ring:CreateTexture(nil, "OVERLAY")
    tex:SetAllPoints()
    tex:SetTexture(Ring.textures.Default)

    -- combat changes the alpha
    ring:RegisterEvent("PLAYER_REGEN_ENABLED")
    ring:RegisterEvent("PLAYER_REGEN_DISABLED")
    ring:SetScript("OnEvent", Ring.UpdateAppearance)
end

function Ring.StopTracking()
    if ticker then
        ticker:Cancel()
        ticker = nil
    end
end

-- shows and tracks the ring when it's on, stops all work when it's off
function Ring.Refresh()
    local db = EpicTipDB.ring
    if not ring and not (db.enabled and db.visible) then return end
    Ring.Initialize()
    if db.enabled and db.visible then
        Ring.UpdateAppearance()
        FollowCursor()
        ring:Show()
        if not ticker then
            ticker = C_Timer.NewTicker(UPDATE_INTERVAL, FollowCursor)
        end
    else
        Ring.StopTracking()
        ring:Hide()
    end
end

function Ring.SetEnabled(enabled)
    EpicTipDB.ring.enabled = enabled
    EpicTipDB.ring.visible = enabled
    Ring.Refresh()
end

function Ring.SetVisible(visible)
    local db = EpicTipDB.ring
    db.visible = db.enabled and visible
    Ring.Refresh()
end

function Ring.HandleSlashCommand(cmd, arg)
    if cmd ~= "ring" then return false end
    local db = EpicTipDB.ring

    if arg == "show" then
        db.enabled = true
        db.visible = true
    elseif arg == "hide" then
        db.visible = false
    elseif arg == "toggle" then
        db.visible = not db.visible
        if db.visible then db.enabled = true end
    elseif arg == "enable" or arg == "disable" then
        db.enabled = arg == "enable"
        db.visible = db.enabled
    else
        return false
    end
    Ring.Refresh()
    return true
end
