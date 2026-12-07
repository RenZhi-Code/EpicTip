local addonName, ET = ...

local Config = {}
ET.UI = { Config = Config }
local L = ET.L

-- shared by every section: options grey out while the addon is off
function Config.Disabled() return not EpicTipDB.enabled end
local Disabled = Config.Disabled
local function NotFixed() return EpicTipDB.anchoring ~= "fixed" end

function Config.GetGeneralConfig()
    return {
        name = "|cFFFFD700General|r",
        type = "group",
        order = 1,
        args = {
            headerDesc = {
                name = "|cFFFF0000Epic|r|cFF33CCFFTip|r - Enhanced tooltip addon with modern styling and advanced features\n\n|cFFFFA500» Modern Interface » Advanced Styling » Text Filtering » Performance Optimized|r\n\n|cFF90EE90Configure your tooltip experience below:|r",
                type = "description",
                order = 1,
                fontSize = "medium",
                width = "full",
            },
            enabled = {
                name = "|cFFFF6B6BEnable EpicTip|r",
                desc = L["Master switch to enable or disable the addon completely"],
                type = "toggle",
                order = 2,
                width = "full",
                get = function() return EpicTipDB.enabled end,
                set = function(_, val)
                    EpicTipDB.enabled = val
                    ET:RefreshRuntime()
                end,
            },
            scale = {
                name = L["Tooltip Scale"],
                desc = "Overall size of tooltips (1.0 = normal size)",
                type = "range",
                order = 3,
                min = 0.5,
                max = 2.0,
                step = 0.05,
                disabled = Disabled,
                get = function() return EpicTipDB.scale end,
                set = function(_, val)
                    EpicTipDB.scale = val
                end,
            },
            allowRestrictedCosmetics = {
                name = "Apply Cosmetics In Instances",
                desc = "Experimental: allow scale, border/background, fonts, and max-width wrapping in dungeons/raids/scenarios (Midnight). Unit tooltip enhancements still stay paused to avoid taint/secret-value issues.",
                type = "toggle",
                order = 4,
                width = "full",
                disabled = Disabled,
                get = function() return EpicTipDB.allowRestrictedCosmetics end,
                set = function(_, val)
                    EpicTipDB.allowRestrictedCosmetics = val
                end,
            },
            hideInCombat = {
                name = L["Hide Tooltips In Combat"],
                desc = L["Hide all tooltips during combat"],
                type = "toggle",
                order = 5,
                disabled = Disabled,
                get = function() return EpicTipDB.hideInCombat end,
                set = function(_, val)
                    EpicTipDB.hideInCombat = val
                end,
            },
            anchoring = {
                name = L["Tooltip Positioning"],
                desc = L["Choose how tooltips are positioned relative to your cursor"],
                type = "select",
                order = 6,
                disabled = Disabled,
                values = {
                    ["default"] = L["Default (WoW Default)"],
                    ["mouse"] = L["Follow Mouse Cursor"],
                    ["smart"] = L["Smart Positioning"],
                    ["fixed"] = L["Fixed Position"]
                },
                get = function() return EpicTipDB.anchoring end,
                set = function(_, val)
                    EpicTipDB.anchoring = val
                end,
            },
            fixedAnchorPoint = {
                name = L["Anchor Point"],
                desc = L["Choose which corner or edge of the screen to anchor the tooltip to"],
                type = "select",
                order = 6.1,
                hidden = NotFixed,
                disabled = Disabled,
                values = {
                    ["TOPLEFT"] = "Top Left",
                    ["TOP"] = "Top",
                    ["TOPRIGHT"] = "Top Right",
                    ["LEFT"] = "Left",
                    ["CENTER"] = "Center",
                    ["RIGHT"] = "Right",
                    ["BOTTOMLEFT"] = "Bottom Left",
                    ["BOTTOM"] = "Bottom",
                    ["BOTTOMRIGHT"] = "Bottom Right",
                },
                get = function() return EpicTipDB.fixedAnchorPoint end,
                set = function(_, val)
                    EpicTipDB.fixedAnchorPoint = val
                end,
            },
            fixedAnchorX = {
                name = L["X Offset"],
                desc = L["Horizontal offset from the anchor point"],
                type = "range",
                order = 6.2,
                min = -800,
                max = 800,
                step = 1,
                hidden = NotFixed,
                disabled = Disabled,
                get = function() return EpicTipDB.fixedAnchorX end,
                set = function(_, val)
                    EpicTipDB.fixedAnchorX = val
                end,
            },
            fixedAnchorY = {
                name = L["Y Offset"],
                desc = L["Vertical offset from the anchor point"],
                type = "range",
                order = 6.3,
                min = -800,
                max = 800,
                step = 1,
                hidden = NotFixed,
                disabled = Disabled,
                get = function() return EpicTipDB.fixedAnchorY end,
                set = function(_, val)
                    EpicTipDB.fixedAnchorY = val
                end,
            },
            showAnchorFrame = {
                name = L["Show/Move Anchor"],
                desc = L["Show a draggable anchor to visually position the tooltip"],
                type = "execute",
                order = 6.4,
                hidden = NotFixed,
                disabled = Disabled,
                func = function()
                    ET.TooltipAnchoring:ShowAnchorFrame()
                end,
            },
            enableInspect = {
                name = L["Enable Player Inspection"],
                desc = L["Allow addon to inspect other players for detailed information"],
                type = "toggle",
                order = 7,
                disabled = Disabled,
                get = function() return EpicTipDB.enableInspect end,
                set = function(_, val)
                    EpicTipDB.enableInspect = val
                end,
            },
        }
    }
end
