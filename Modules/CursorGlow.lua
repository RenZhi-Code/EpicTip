local addonName, ET = ...

ET.CursorGlow = ET.CursorGlow or {}
local CursorGlow = ET.CursorGlow

CursorGlow.textures = {
    Star1 = "Interface\\Cooldown\\star4",
    Star2 = "Interface\\Cooldown\\starburst",
    Ring = "Interface\\TargetingFrame\\UI-StatusBar",
    Solid = "Interface\\Buttons\\WHITE8X8",
    Spark = "Interface\\CastingBar\\UI-CastingBar-Spark",
    Glow = "Interface\\SpellActivationOverlay\\IconAlert",
    Burst = "Interface\\GLUES\\MODELS\\UI_Draenei\\GenericGlow64"
}

local TICK = 0.016
local MAX_TAIL = 30

local sin, pi, min, max, random = math.sin, math.pi, math.min, math.max, math.random

local glowFrame, mainTexture, ticker, burstFrame
local tailTextures = {}
-- tail points live in reused arrays so the per-frame update never allocates
local tailX, tailY, tailTime = {}, {}, {}
local tailCount = 0
local lastX, lastY = 0, 0
local stationaryTime, animationTime = 0, 0

local function GetColor(db)
    if db.useClassColor then
        local _, classFile = UnitClass("player")
        if classFile then
            return ET.ColorUtils:GetClassColor(classFile)
        end
    end
    if db.color then
        return db.color.r, db.color.g, db.color.b
    end
    return 1, 1, 1
end

local function HideTail()
    for _, tex in ipairs(tailTextures) do
        tex:Hide()
    end
    tailCount = 0
end

local function PushTail(x, y, now, length)
    if tailCount > length then tailCount = length end
    if tailCount < length then tailCount = tailCount + 1 end
    for i = tailCount, 2, -1 do
        tailX[i], tailY[i], tailTime[i] = tailX[i - 1], tailY[i - 1], tailTime[i - 1]
    end
    tailX[1], tailY[1], tailTime[1] = x, y, now
end

local function HSVtoRGB(h, s, v)
    local i = math.floor(h * 6)
    local f = h * 6 - i
    local p = v * (1 - s)
    local q = v * (1 - f * s)
    local t = v * (1 - (1 - f) * s)
    i = i % 6
    if i == 0 then return v, t, p
    elseif i == 1 then return q, v, p
    elseif i == 2 then return p, v, t
    elseif i == 3 then return p, q, v
    elseif i == 4 then return t, p, v
    end
    return v, p, q
end

local function DrawTail(db, now)
    local effect = db.tailEffect or "classic"
    local fadeSpeed = (db.tailFadeSpeed or 0.5) * 2
    local opacity = db.opacity or 0.8

    for i, tex in ipairs(tailTextures) do
        local alpha
        if i <= tailCount then
            local x, y = tailX[i], tailY[i]
            if effect == "sparkle" then
                local fade = max(1 - (now - tailTime[i]) / fadeSpeed, 0)
                if fade > 0.1 then
                    x, y = x + random(-8, 8), y + random(-8, 8)
                    alpha = fade * opacity
                end
            elseif effect == "wobble" then
                local fade = max(1 - (now - tailTime[i]) / fadeSpeed, 0)
                if fade > 0 then
                    local wobble = sin(now * 8 + i) * 10 * fade
                    x, y = x + wobble, y + wobble
                    alpha = fade * opacity
                end
            elseif effect == "rainbow" then
                alpha = (tailCount - i + 1) / tailCount * opacity
                local r, g, b = HSVtoRGB(((i / tailCount) + now * 0.5) % 1, 1, 1)
                tex:SetVertexColor(r, g, b, alpha)
            else
                alpha = ((tailCount - i + 1) / tailCount) ^ 1.5 * opacity
            end
            if alpha then
                tex:ClearAllPoints()
                tex:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
            end
        end
        if alpha then
            tex:SetAlpha(alpha)
            tex:Show()
        else
            tex:Hide()
        end
    end
end

local function Update()
    local db = EpicTipDB.cursorGlow
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    local now = GetTime()

    glowFrame:ClearAllPoints()
    glowFrame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
    animationTime = animationTime + TICK

    local dx, dy = x - lastX, y - lastY
    if dx * dx + dy * dy > 1 then
        stationaryTime = 0
        if db.enableTail then
            PushTail(x / scale, y / scale, now, min(db.tailLength or 20, MAX_TAIL))
            DrawTail(db, now)
        end
    else
        stationaryTime = stationaryTime + TICK
        if db.enableTail and stationaryTime > 0.1 and tailCount > 0 then
            HideTail()
        end
    end

    if db.enablePulse then
        local low, high = db.pulseMinSize or 32, db.pulseMaxSize or 64
        local progress = (sin(animationTime * (db.pulseSpeed or 1) * pi * 2) + 1) / 2
        local size = low + (high - low) * progress
        glowFrame:SetSize(size, size)
    end

    lastX, lastY = x, y
end

local function StartTracking()
    if ticker then return end
    animationTime = 0
    ticker = C_Timer.NewTicker(TICK, Update)
end

local function StopTracking()
    if ticker then
        ticker:Cancel()
        ticker = nil
    end
    HideTail()
end

-- one reused frame for the click burst, OnUpdate only runs while it's shown
local function Burst()
    local db = EpicTipDB.cursorGlow
    if not burstFrame then
        burstFrame = CreateFrame("Frame", nil, UIParent)
        burstFrame:SetFrameStrata("TOOLTIP")
        burstFrame.tex = burstFrame:CreateTexture(nil, "OVERLAY")
        burstFrame.tex:SetAllPoints()
        burstFrame.tex:SetBlendMode("ADD")
        burstFrame.tex:SetTexture(CursorGlow.textures.Burst)
        burstFrame:SetScript("OnUpdate", function(self)
            local progress = (GetTime() - self.start) / self.duration
            if progress >= 1 then
                self:Hide()
                return
            end
            local size = self.size * (1 + progress * 2)
            self:SetSize(size, size)
            self.tex:SetAlpha(1 - progress)
        end)
    end

    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    burstFrame.start = GetTime()
    burstFrame.size = db.clickGlowSize or 100
    burstFrame.duration = db.clickGlowDuration or 1.0
    burstFrame:SetSize(burstFrame.size, burstFrame.size)
    burstFrame:ClearAllPoints()
    burstFrame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
    local r, g, b = GetColor(db)
    burstFrame.tex:SetVertexColor(r, g, b, 1)
    burstFrame:Show()
end

function CursorGlow.Initialize()
    if glowFrame then return end

    glowFrame = CreateFrame("Frame", nil, UIParent)
    glowFrame:SetFrameStrata("TOOLTIP")
    glowFrame:SetFrameLevel(1000)
    glowFrame:SetSize(64, 64)
    glowFrame:EnableMouse(false)
    glowFrame:Hide()

    mainTexture = glowFrame:CreateTexture(nil, "OVERLAY")
    mainTexture:SetAllPoints(glowFrame)
    mainTexture:SetBlendMode("ADD")

    glowFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
    glowFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    glowFrame:SetScript("OnEvent", function(self, event)
        if event == "GLOBAL_MOUSE_DOWN" then
            Burst()
        else
            CursorGlow.UpdateVisibility()
        end
    end)
end

local function BuildTail(db)
    local count = db.enableTail and min(db.tailLength or 20, MAX_TAIL) or 0
    for i = #tailTextures + 1, count do
        local tex = glowFrame:CreateTexture(nil, "BACKGROUND")
        tex:SetBlendMode("ADD")
        tex:SetSize(32, 32)
        tex:Hide()
        tailTextures[i] = tex
    end
    for i = #tailTextures, count + 1, -1 do
        tailTextures[i]:Hide()
        tailTextures[i] = nil
    end
end

function CursorGlow.UpdateAppearance()
    if not glowFrame then return end
    local db = EpicTipDB.cursorGlow
    local r, g, b = GetColor(db)
    local texture = CursorGlow.textures[db.texture] or CursorGlow.textures.Star1
    local opacity = db.opacity or 0.8
    local size = db.size or 32

    mainTexture:SetTexture(texture)
    mainTexture:SetVertexColor(r, g, b, opacity)
    mainTexture:SetAlpha(opacity)
    glowFrame:SetSize(size, size)

    BuildTail(db)
    for _, tex in ipairs(tailTextures) do
        tex:SetTexture(texture)
        tex:SetVertexColor(r, g, b, opacity)
    end
end

function CursorGlow.UpdateVisibility()
    if not glowFrame then return end
    local db = EpicTipDB.cursorGlow
    local inCombat = InCombatLockdown()
    local show = db.enabled
        and not (db.combatOnly and not inCombat)
        and not (db.hideInCombat and inCombat)

    if show and db.enableClickGlow then
        pcall(glowFrame.RegisterEvent, glowFrame, "GLOBAL_MOUSE_DOWN")
    else
        glowFrame:UnregisterEvent("GLOBAL_MOUSE_DOWN")
    end

    if show then
        CursorGlow.UpdateAppearance()
        glowFrame:Show()
        StartTracking()
    else
        StopTracking()
        glowFrame:Hide()
    end
end

-- apply settings; nothing is created until the glow is first turned on
function CursorGlow.Refresh()
    if not glowFrame and not EpicTipDB.cursorGlow.enabled then return end
    CursorGlow.Initialize()
    CursorGlow.UpdateVisibility()
end

function CursorGlow.SetEnabled(enabled)
    EpicTipDB.cursorGlow.enabled = enabled
    CursorGlow.Refresh()
end

function CursorGlow.HandleSlashCommand(cmd, arg)
    if cmd ~= "glow" and cmd ~= "cursorglow" then return false end
    if arg == "enable" then
        CursorGlow.SetEnabled(true)
    elseif arg == "disable" then
        CursorGlow.SetEnabled(false)
    elseif arg == "toggle" then
        CursorGlow.SetEnabled(not EpicTipDB.cursorGlow.enabled)
    else
        return false
    end
    return true
end
