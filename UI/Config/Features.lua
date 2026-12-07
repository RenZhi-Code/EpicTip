local addonName, ET = ...

local Config = ET.UI.Config
local Disabled = Config.Disabled
local L = ET.L

local isRetail = ET.APICompatibility.isRetail

function Config.GetFeaturesConfig()
    local config = {
        name = "|cFFFF69B4Features|r",
        type = "group",
        order = 4,
        childGroups = "tab",
        args = {
            desc = {
                name = "|cFFFF69B4» Enable advanced features for enhanced tooltip information. Each section contains related features with detailed explanations.|r",
                type = "description",
                order = 1,
                fontSize = "medium",
            },
        }
    }

    -- mythic+ and rated pvp are retail only
    if isRetail then
        config.args.competitive = {
                name = "|cFFFF6347Competitive|r",
                type = "group",
                order = 2,
                args = {
                    competitiveHeader = {
                        name = "|cFFFF6347» Mythic+ and PvP Information|r\n\nDisplay competitive ratings and achievements to assess player skill and experience in challenging content.",
                        type = "description",
                        order = 1,
                        fontSize = "medium",
                    },
                    showMythicRating = {
                        name = "Show Mythic+ Rating",
                        desc = "Displays the player's current Mythic+ rating and seasonal progress. This is crucial for understanding a player's experience level in high-end dungeon content and helps with group formation decisions.",
                        type = "toggle",
                        order = 2,
                        width = "full",
                        disabled = Disabled,
                        get = function() return EpicTipDB.showMythicRating end,
                        set = function(_, val)
                            EpicTipDB.showMythicRating = val
                        end,
                    },
                    mythicRatingFormat = {
                        name = "Mythic+ Display Format",
                        desc = "Choose what specific Mythic+ information to display. 'Score Only' shows just the rating number, 'Highest Key' shows their best completed level, 'Both' shows rating and key level, 'Detailed' includes additional statistics.",
                        type = "select",
                        order = 3,
                        width = "full",
                        disabled = function() return not (EpicTipDB.enabled and EpicTipDB.showMythicRating) end,
                        values = {
                            ["score"] = L["Score Only"],
                    ["key"] = L["Highest Key Only"],
                    ["both"] = L["Score + Highest Key"],
                    ["detailed"] = L["Detailed Stats"]
                        },
                        get = function() return EpicTipDB.mythicRatingFormat end,
                        set = function(_, val)
                            EpicTipDB.mythicRatingFormat = val
                        end,
                    },
                    mythicRatingDetails = {
                        name = "Show Detailed M+ Statistics",
                        desc = "Adds additional Mythic+ statistics such as completion ratios, timing success rates, and seasonal progress. This provides deeper insight into a player's consistency and reliability in challenging content.",
                        type = "toggle",
                        order = 4,
                        width = "full",
                        disabled = function() return not (EpicTipDB.enabled and EpicTipDB.showMythicRating) end,
                        get = function() return EpicTipDB.mythicRatingDetails end,
                        set = function(_, val)
                            EpicTipDB.mythicRatingDetails = val
                        end,
                    },
                    showPvPRating = {
                        name = L["Show PvP Rating"],
                        desc = "Displays PvP ratings for Arena (2v2, 3v3, RBG) and current PvP achievements. Essential for understanding a player's PvP experience and skill level in competitive player-versus-player content.",
                        type = "toggle",
                        order = 5,
                        width = "full",
                        disabled = Disabled,
                        get = function() return EpicTipDB.showPvPRating end,
                        set = function(_, val)
                            EpicTipDB.showPvPRating = val
                        end,
                    },
                }
            }
        end

    -- mount info is retail only
    if isRetail then
        config.args.world = {
                name = "|cFF98FB98World Content|r",
                type = "group",
                order = 3,
                args = {
                    worldHeader = {
                        name = "|cFF98FB98» NPCs, Mounts, and World Information|r\n\nEnhance tooltips for world content including NPCs, mounts, and other interactive elements you encounter while exploring.",
                        type = "description",
                        order = 1,
                        fontSize = "medium",
                    },
                    showMountInfo = {
                        name = L["Mount Information"],
                        desc = "Shows detailed mount information when hovering over mounted players, including mount name, rarity, acquisition method, and collection status. Perfect for mount collectors and those curious about rare mounts they see.",
                        type = "toggle",
                        order = 3,
                        width = "full",
                        disabled = Disabled,
                        get = function() return EpicTipDB.showMountInfo end,
                        set = function(_, val)
                            EpicTipDB.showMountInfo = val
                        end,
                    },
                }
            }
        end

    -- unit status and auras work on every client
    config.args.unitStatus = {
        name = "|cFF87CEEB Unit Status|r",
        type = "group",
        order = 5,
        args = {
            statusHeader = {
                name = "|cFF87CEEB» Buffs, Debuffs, and Unit Status|r\n\nDisplay additional unit information including auras, raid markers, targeting info, and player status.",
                type = "description",
                order = 1,
                fontSize = "medium",
            },
            -- buffs and debuffs
            aurasHeader = {
                name = "|cFFFFD700Buff/Debuff Display|r",
                type = "header",
                order = 2,
            },
            showAuras = {
                name = L["Show Buffs/Debuffs"] or "Show Buffs/Debuffs",
                desc = "Display buff and debuff icons on unit tooltips. Shows active auras with their icons for quick assessment of the unit's current state.",
                type = "toggle",
                order = 3,
                width = "full",
                disabled = Disabled,
                get = function() return EpicTipDB.showAuras end,
                set = function(_, val)
                    EpicTipDB.showAuras = val
                end,
            },
            showBuffs = {
                name = L["Show Buffs"] or "Show Buffs",
                desc = "Display beneficial auras (buffs) on the tooltip.",
                type = "toggle",
                order = 4,
                width = "normal",
                disabled = function() return not (EpicTipDB.enabled and EpicTipDB.showAuras) end,
                get = function() return EpicTipDB.showBuffs ~= false end,
                set = function(_, val)
                    EpicTipDB.showBuffs = val
                end,
            },
            showDebuffs = {
                name = L["Show Debuffs"] or "Show Debuffs",
                desc = "Display harmful auras (debuffs) on the tooltip.",
                type = "toggle",
                order = 5,
                width = "normal",
                disabled = function() return not (EpicTipDB.enabled and EpicTipDB.showAuras) end,
                get = function() return EpicTipDB.showDebuffs ~= false end,
                set = function(_, val)
                    EpicTipDB.showDebuffs = val
                end,
            },
            showOnlyMyAuras = {
                name = L["Only Show My Auras"] or "Only Show My Auras",
                desc = "Only display buffs and debuffs that you cast. Useful for tracking your own contributions in group content.",
                type = "toggle",
                order = 6,
                width = "full",
                disabled = function() return not (EpicTipDB.enabled and EpicTipDB.showAuras) end,
                get = function() return EpicTipDB.showOnlyMyAuras end,
                set = function(_, val)
                    EpicTipDB.showOnlyMyAuras = val
                end,
            },
            maxAurasDisplay = {
                name = L["Max Auras Displayed"] or "Max Auras Displayed",
                desc = "Maximum number of buff/debuff icons to show per category. Higher values may extend tooltip length.",
                type = "range",
                order = 7,
                min = 4,
                max = 16,
                step = 1,
                disabled = function() return not (EpicTipDB.enabled and EpicTipDB.showAuras) end,
                get = function() return EpicTipDB.maxAurasDisplay or 8 end,
                set = function(_, val)
                    EpicTipDB.maxAurasDisplay = val
                end,
            },
            auraIconSize = {
                name = L["Aura Icon Size"] or "Aura Icon Size",
                desc = "Size of buff/debuff icons in pixels.",
                type = "range",
                order = 8,
                min = 14,
                max = 32,
                step = 1,
                disabled = function() return not (EpicTipDB.enabled and EpicTipDB.showAuras) end,
                get = function() return EpicTipDB.auraIconSize or 20 end,
                set = function(_, val)
                    EpicTipDB.auraIconSize = val
                end,
            },
            -- afk/dnd, raid icon and targeted by
            statusHeader2 = {
                name = "|cFFFFD700Unit Status & Info|r",
                type = "header",
                order = 10,
            },
            showPlayerStatus = {
                name = L["Show AFK/DND Status"] or "Show AFK/DND Status",
                desc = "Display player status indicators such as AFK (Away From Keyboard), DND (Do Not Disturb), Offline, Dead, or Ghost status.",
                type = "toggle",
                order = 11,
                width = "full",
                disabled = Disabled,
                get = function() return EpicTipDB.showPlayerStatus end,
                set = function(_, val)
                    EpicTipDB.showPlayerStatus = val
                end,
            },
            showRaidIcon = {
                name = L["Show Raid Target Icon"] or "Show Raid Target Icon",
                desc = "Display the raid target marker (skull, X, moon, etc.) assigned to the unit. Helpful for quickly identifying marked targets.",
                type = "toggle",
                order = 12,
                width = "full",
                disabled = Disabled,
                get = function() return EpicTipDB.showRaidIcon end,
                set = function(_, val)
                    EpicTipDB.showRaidIcon = val
                end,
            },
            showTargetedBy = {
                name = L["Show 'Targeted By'"] or "Show 'Targeted By'",
                desc = "Display which party or raid members are currently targeting this unit. Very useful for tanks to see threat distribution and healers to coordinate healing assignments.",
                type = "toggle",
                order = 13,
                width = "full",
                disabled = Disabled,
                get = function() return EpicTipDB.showTargetedBy end,
                set = function(_, val)
                    EpicTipDB.showTargetedBy = val
                end,
            },
        }
    }

    return config
end