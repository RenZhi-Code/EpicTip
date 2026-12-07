local addonName, ET = ...

-- builds the options table from the UI/Config sections and registers it

local ConfigManager = {}
ET.ConfigManager = ConfigManager

local Config = ET.UI.Config
local CACHE_SECONDS = 10

local cachedTable, cachedAt = nil, 0
local launcher

function ConfigManager.GetOptionsTable()
    local args = {
        general = Config.GetGeneralConfig(),
        playerinfo = Config.GetPlayerInfoConfig(),
        appearance = Config.GetAppearanceConfig(),
        features = Config.GetFeaturesConfig(),
        truestat = Config.GetTrueStatConfig(),
        cursor = Config.GetCursorConfig(),
    }
    args.profiles = LibStub("AceDBOptions-3.0"):GetOptionsTable(ET.db)
    args.profiles.order = 10

    return {
        name = "|cFFFF0000Epic|r|cFF33CCFFTip|r v" .. ET.VERSION,
        handler = ET,
        type = "group",
        childGroups = "tab",
        args = args,
    }
end

-- AceConfig asks for the table often, so reuse it for a few seconds
local function GetCachedOptionsTable()
    local now = GetTime()
    if not cachedTable or now - cachedAt >= CACHE_SECONDS then
        cachedTable = ConfigManager.GetOptionsTable()
        cachedAt = now
    end
    return cachedTable
end

function ConfigManager.ClearCache()
    cachedTable = nil
    ET.SettingsUI.RefreshOverview()
end

function ConfigManager.OpenConfigDialog()
    return (pcall(ET.SettingsUI.Open))
end

-- a small page in blizzard's addon options with a button that opens our window
local function CreateLauncher()
    launcher = CreateFrame("Frame")
    launcher.name = "EpicTip"
    local title = launcher:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("EpicTip")
    local button = CreateFrame("Button", nil, launcher, "UIPanelButtonTemplate")
    button:SetPoint("TOPLEFT", 16, -48)
    button:SetSize(220, 26)
    button:SetText("Open EpicTip Settings")
    button:SetScript("OnClick", function()
        if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
        ConfigManager.OpenConfigDialog()
    end)
    if Settings and Settings.RegisterCanvasLayoutCategory then
        Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(launcher, "EpicTip"))
    else
        InterfaceOptions_AddCategory(launcher)
    end
end

function ConfigManager.Initialize()
    LibStub("AceConfig-3.0"):RegisterOptionsTable("EpicTip", GetCachedOptionsTable)
    if not launcher then CreateLauncher() end
end
