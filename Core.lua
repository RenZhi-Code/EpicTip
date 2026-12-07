local addonName, ET = ...

ET = LibStub("AceAddon-3.0"):NewAddon(ET, "EpicTip", "AceConsole-3.0", "AceEvent-3.0")

ET.L = ET.L or {}
ET.VERSION = "08.12.26"
ET.COLORED_TITLE = "|cFFFF0000Epic|r|cFF33CCFFTip|r"
ET.CHAT_PREFIX = "|cFFFF0000Epic|r|cFF33CCFFTip|r:"

local defaults = {
    profile = {
        enabled = true,
        showIlvl = true,
        showTarget = true,
        showSpec = true,
        showClassIcon = true,
        showRoleIcon = true,
        showMythicRating = true,
        showPvPRating = true,
        showItemInfo = true,
        showStatValues = true,
        showMountInfo = true,
        hideHealthBar = false,
        hideNPCHealthBar = false,
        hideInCombat = false,
        enableInspect = true,
        showGuildRank = true,
        scale = 1.0,
        anchoring = "default",
        -- old setting, Tooltip.Initialize turns it into anchoring = "mouse" once
        anchorToMouse = true,
        fixedAnchorPoint = "BOTTOMRIGHT",
        fixedAnchorX = -50,
        fixedAnchorY = 100,
        allowRestrictedCosmetics = false,

        fontFamily = "Fonts\\FRIZQT__.TTF",
        titleFontSize = 14,
        infoFontSize = 12,
        headerFontSize = 13,
        descriptionFontSize = 11,

        backgroundColor = { r = 0, g = 0, b = 0, a = 0.8 },
        borderColor = { r = 0.3, g = 0.3, b = 0.4, a = 1.0 },
        backgroundOpacity = 0.8,
        borderWidth = 2,
        maxTooltipWidth = 550,
        reactionColoredBackground = false,
        classColoredBackground = false,
        classColoredBorder = false,
        backgroundFade = false,

        ring = {
            enabled         = false,
            ringRadius      = 28,
            textureKey      = "Default",
            inCombatAlpha   = 0.70,
            outCombatAlpha  = 0.30,
            useClassColor   = true,
            useHighVis      = false,
            customColor     = { r = 1, g = 1, b = 1 },
            visible         = true
        },

        cursorGlow = {
            enabled = false,
            texture = "Star1",
            color = { r = 1, g = 1, b = 1 },
            useClassColor = true,
            size = 32,
            opacity = 0.8,

            enableTail = false,
            tailLength = 20,
            tailEffect = "classic", -- classic, sparkle, wobble, rainbow
            tailFadeSpeed = 0.5,

            enablePulse = false,
            pulseMinSize = 32,
            pulseMaxSize = 64,
            pulseSpeed = 1.0,

            enableClickGlow = false,
            clickGlowSize = 100,
            clickGlowDuration = 1.0,

            combatOnly = false,
            hideInCombat = false
        }
    }
}

function ET:RefreshConfig()
    EpicTipDB = self.db.profile
    ET.ConfigManager.ClearCache()
    ET.FontManager.fontsInitialized = false
    ET.CursorGlow.Refresh()
    ET.Ring.Refresh()
    self:RefreshRuntime()
end

local runtimeEvents = { "INSPECT_READY", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT" }
if ET.APICompatibility.isRetail and RequestInspectHonorData then
    runtimeEvents[#runtimeEvents + 1] = "INSPECT_HONOR_UPDATE"
end

-- addon off means no tooltip events at all
function ET:RefreshRuntime()
    for _, event in ipairs(runtimeEvents) do
        if EpicTipDB.enabled then
            self:RegisterEvent(event)
        else
            self:UnregisterEvent(event)
        end
    end
end

function ET:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New("EpicTipSettings", defaults, true)
    EpicTipDB = self.db.profile

    self.db.RegisterCallback(self, "OnProfileChanged", "RefreshConfig")
    self.db.RegisterCallback(self, "OnProfileCopied", "RefreshConfig")
    self.db.RegisterCallback(self, "OnProfileReset", "RefreshConfig")

    SLASH_EPICTIP1 = "/et"
    SLASH_EPICTIP2 = "/epictip"
    SlashCmdList["EPICTIP"] = function(input)
        self:SlashCommand(input)
    end
end

function ET:OnEnable()
    ET.ConfigManager.Initialize()
    ET.Tooltip.Initialize()

    ET.CursorGlow.Refresh()
    if EpicTipDB.ring.enabled then
        ET.Ring.SetEnabled(true)
    end

    ET.Tooltip.SetupUnifiedTooltipProcessor()
    self:RefreshRuntime()
end

function ET:SlashCommand(input)
    local cmd, arg = strsplit(" ", strtrim(input or ""):lower(), 2)

    if ET.Ring.HandleSlashCommand(cmd, arg) or ET.CursorGlow.HandleSlashCommand(cmd, arg) then
        return
    end

    if cmd == "" or cmd == "config" or cmd == "options" then
        if not ET.ConfigManager.OpenConfigDialog() then
            print(ET.CHAT_PREFIX .. " Could not open options. Try /reload")
        end

    elseif cmd == "enable" or cmd == "disable" then
        EpicTipDB.enabled = cmd == "enable"
        self:RefreshRuntime()
        print(ET.CHAT_PREFIX .. (EpicTipDB.enabled and " Enabled" or " Disabled"))

    else
        print(ET.CHAT_PREFIX .. " Commands:")
        print("  /et - Open settings")
        print("  /et enable/disable - Turn the addon on or off")
        print("  /et ring show/hide/toggle - Cursor ring")
        print("  /et glow enable/disable/toggle - Cursor glow")
    end
end

print(string.format("%s v%s loaded. Type /et for commands.", ET.COLORED_TITLE, ET.VERSION))
