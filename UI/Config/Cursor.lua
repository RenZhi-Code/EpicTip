local addonName, ET = ...

-- cursor glow and ring settings

local Config = ET.UI.Config

local function Glow() return EpicTipDB.cursorGlow end
local function Ring() return EpicTipDB.ring end

local function GlowOff() return not Glow().enabled end
local function TailOff() return not (Glow().enabled and Glow().enableTail) end
local function PulseOff() return not (Glow().enabled and Glow().enablePulse) end
local function ClickOff() return not (Glow().enabled and Glow().enableClickGlow) end
local function RingOff() return not Ring().enabled end

local function Description(text)
    return { name = "|cFFFFD700» " .. text .. "|r", type = "description", order = 1, fontSize = "medium" }
end

local function Section(name, order, args)
    return { name = name, type = "group", inline = true, order = order, args = args }
end

-- options that write a cursorGlow field and refresh the glow
local function GlowToggle(name, desc, order, key, disabled)
    return {
        name = name, desc = desc, type = "toggle", order = order, disabled = disabled,
        get = function() return Glow()[key] end,
        set = function(_, val)
            Glow()[key] = val
            ET.CursorGlow.Refresh()
        end,
    }
end

local function GlowRange(name, desc, order, key, min, max, step, default, disabled)
    return {
        name = name, desc = desc, type = "range", order = order,
        min = min, max = max, step = step, disabled = disabled,
        get = function() return Glow()[key] or default end,
        set = function(_, val)
            Glow()[key] = val
            ET.CursorGlow.Refresh()
        end,
    }
end

-- options that write a ring field and update its look
local function RingToggle(name, desc, order, key)
    return {
        name = name, desc = desc, type = "toggle", order = order, disabled = RingOff,
        get = function() return Ring()[key] end,
        set = function(_, val)
            Ring()[key] = val
            ET.Ring.UpdateAppearance()
        end,
    }
end

local function RingRange(name, desc, order, key, min, max, step, default)
    return {
        name = name, desc = desc, type = "range", order = order,
        min = min, max = max, step = step, disabled = RingOff,
        get = function() return Ring()[key] or default end,
        set = function(_, val)
            Ring()[key] = val
            ET.Ring.UpdateAppearance()
        end,
    }
end

-- ring thickness slider values and the texture each one uses
local THICKNESS_TEXTURE = { [10] = "Thin", [20] = "Solid", [30] = "Default", [40] = "Thick" }
local TEXTURE_THICKNESS = { Thin = 10, Solid = 20, Default = 30, Thick = 40 }

function Config.GetCursorConfig()
    return {
        name = "|cFFFFD700Cursor|r",
        type = "group",
        order = 5,
        childGroups = "tab",
        args = {
            glow = {
                name = "|cFFFFD700Glow|r",
                type = "group",
                order = 1,
                args = {
                    general = Section("General", 1, {
                        desc = Description("Enable/disable cursor glow effects."),
                        cursorGlowEnabled = {
                            name = "Cursor Glow",
                            desc = "Show glowing effects that follow your cursor",
                            type = "toggle",
                            order = 10,
                            get = function() return Glow().enabled end,
                            set = function(_, val) ET.CursorGlow.SetEnabled(val) end,
                        },
                    }),

                    glowSettings = Section("Glow", 2, {
                        desc = Description("Configure detailed cursor glow settings."),
                        cursorGlowTexture = {
                            name = "Glow Texture",
                            desc = "Choose the texture for the cursor glow effect",
                            type = "select",
                            order = 10,
                            disabled = GlowOff,
                            values = {
                                Star1 = "Star (Blizzard)",
                                Star2 = "Starburst (Blizzard)",
                                Ring = "Ring",
                                Solid = "Solid Glow",
                                Spark = "Spark",
                                Glow = "Spell Glow",
                                Burst = "Burst Effect",
                            },
                            get = function() return Glow().texture or "Star1" end,
                            set = function(_, val)
                                Glow().texture = val
                                ET.CursorGlow.Refresh()
                            end,
                        },
                        cursorGlowSize = GlowRange("Glow Size", "Size of the cursor glow effect", 20, "size", 16, 128, 4, 32, GlowOff),
                        cursorGlowOpacity = GlowRange("Glow Opacity", "Transparency of the glow effect", 30, "opacity", 0.1, 1.0, 0.1, 0.8, GlowOff),
                        cursorGlowUseClassColor = GlowToggle("Use Class Colour", "Use your character's class colour for the glow", 40, "useClassColor", GlowOff),
                        cursorGlowCustomColor = {
                            name = "Custom Glow Colour",
                            desc = "Choose a custom colour for the glow effect",
                            type = "color",
                            order = 50,
                            disabled = function() return GlowOff() or Glow().useClassColor end,
                            get = function()
                                local c = Glow().color
                                return c.r, c.g, c.b
                            end,
                            set = function(_, r, g, b)
                                local c = Glow().color
                                c.r, c.g, c.b = r, g, b
                                ET.CursorGlow.Refresh()
                            end,
                        },
                        cursorGlowEnableTail = GlowToggle("Enable Tail Effects", "Add trailing effects behind the cursor glow", 60, "enableTail", GlowOff),
                        cursorGlowEnablePulse = GlowToggle("Enable Pulse Effect", "Make the glow pulsate in size", 70, "enablePulse", GlowOff),
                        cursorGlowEnableClick = GlowToggle("Click Glow", "Flash a glow where you click", 80, "enableClickGlow", GlowOff),
                    }),

                    advanced = Section("Advanced", 3, {
                        desc = Description("Configure advanced cursor glow settings."),
                        tailLength = GlowRange("Tail Length", "Length of the trail effect (if enabled)", 10, "tailLength", 5, 50, 5, 20, TailOff),
                        tailEffect = {
                            name = "Tail Effect",
                            desc = "Choose the style of the tail effect",
                            type = "select",
                            order = 20,
                            disabled = TailOff,
                            values = {
                                classic = "Classic",
                                sparkle = "Sparkle",
                                wobble = "Wobble",
                                rainbow = "Rainbow",
                            },
                            get = function() return Glow().tailEffect or "classic" end,
                            set = function(_, val)
                                Glow().tailEffect = val
                                ET.CursorGlow.Refresh()
                            end,
                        },
                        tailFadeSpeed = GlowRange("Tail Fade Speed", "How quickly the tail fades out (higher = faster)", 30, "tailFadeSpeed", 0.1, 2.0, 0.1, 0.5, TailOff),
                        pulseMinSize = GlowRange("Pulse Minimum Size", "Smallest size during pulse animation", 40, "pulseMinSize", 16, 64, 4, 32, PulseOff),
                        pulseMaxSize = GlowRange("Pulse Maximum Size", "Largest size during pulse animation", 50, "pulseMaxSize", 32, 128, 4, 64, PulseOff),
                        pulseSpeed = GlowRange("Pulse Speed", "Speed of the pulse animation", 60, "pulseSpeed", 0.5, 2.0, 0.1, 1.0, PulseOff),
                        clickGlowSize = GlowRange("Click Glow Size", "Size of the glow when you click", 62, "clickGlowSize", 32, 200, 4, 100, ClickOff),
                        clickGlowDuration = GlowRange("Click Glow Duration", "How long the click glow lasts in seconds", 64, "clickGlowDuration", 0.2, 3.0, 0.1, 1.0, ClickOff),
                        combatOnly = GlowToggle("Combat Only", "Only show the cursor glow during combat", 70, "combatOnly", GlowOff),
                        hideInCombat = GlowToggle("Hide In Combat", "Hide the cursor glow during combat", 80, "hideInCombat",
                            function() return GlowOff() or Glow().combatOnly end),
                    }),
                },
            },

            ring = {
                name = "|cFFFFD700Ring|r",
                type = "group",
                order = 2,
                args = {
                    general = Section("General", 1, {
                        desc = Description("Enable/disable ring effects."),
                        ringEnabled = {
                            name = "Ring",
                            desc = "Show ring effect that follows your cursor",
                            type = "toggle",
                            order = 10,
                            get = function() return Ring().enabled end,
                            set = function(_, val) ET.Ring.SetEnabled(val) end,
                        },
                    }),

                    appearance = Section("Appearance", 2, {
                        desc = Description("Configure ring appearance settings."),
                        ringThickness = {
                            name = "Ring Thickness",
                            desc = "Thickness of the ring effect",
                            type = "range",
                            order = 10,
                            min = 10,
                            max = 40,
                            step = 10,
                            disabled = RingOff,
                            get = function() return TEXTURE_THICKNESS[Ring().textureKey] or 30 end,
                            set = function(_, val)
                                Ring().textureKey = THICKNESS_TEXTURE[val] or "Default"
                                ET.Ring.UpdateAppearance()
                            end,
                        },
                        ringRadius = RingRange("Ring Radius", "Size of the ring effect", 20, "ringRadius", 10, 100, 1, 28),
                        inCombatAlpha = RingRange("In Combat Alpha", "Transparency of the ring during combat", 30, "inCombatAlpha", 0, 1, 0.05, 0.7),
                        outCombatAlpha = RingRange("Out of Combat Alpha", "Transparency of the ring when not in combat", 40, "outCombatAlpha", 0, 1, 0.05, 0.3),
                    }),

                    color = Section("Colour", 3, {
                        desc = Description("Configure ring colour settings."),
                        useClassColor = RingToggle("Use Class Colour", "Use your character's class colour for the ring", 10, "useClassColor"),
                        useHighVis = RingToggle("High Visibility Mode", "Use high visibility green colour for the ring", 20, "useHighVis"),
                        customColor = {
                            name = "Custom Ring Colour",
                            desc = "Choose a custom colour for the ring effect",
                            type = "color",
                            order = 30,
                            disabled = function() return RingOff() or Ring().useHighVis end,
                            get = function()
                                local c = Ring().customColor
                                return c.r, c.g, c.b
                            end,
                            set = function(_, r, g, b)
                                local c = Ring().customColor
                                c.r, c.g, c.b = r, g, b
                                ET.Ring.UpdateAppearance()
                            end,
                        },
                    }),
                },
            },
        },
    }
end
