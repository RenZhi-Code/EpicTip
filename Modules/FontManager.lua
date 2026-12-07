local addonName, ET = ...

-- custom fonts for tooltip lines; settings changes set fontsInitialized to false

local FontManager = {}
ET.FontManager = FontManager
FontManager.fontsInitialized = false

local DEFAULT_FONT = "Fonts\\FRIZQT__.TTF"
local GetLines = ET.GetTooltipLines

local fonts

local function SetFont(font, family, size)
    if not pcall(font.SetFont, font, family, size, "") then
        font:SetFont(DEFAULT_FONT, size, "")
    end
end

local function UpdateFonts()
    if not fonts then
        fonts = {
            title = CreateFont("EpicTipTitleFont"),
            header = CreateFont("EpicTipHeaderFont"),
            info = CreateFont("EpicTipInfoFont"),
            description = CreateFont("EpicTipDescriptionFont"),
        }
    end

    local db = EpicTipDB
    local family = db.fontFamily or DEFAULT_FONT
    -- only blizzard's own fonts; addon paths may not exist on every install
    if family:find("Interface\\", 1, true) or family:find("AddOns\\", 1, true) then
        family = DEFAULT_FONT
    end

    SetFont(fonts.title, family, db.titleFontSize or 14)
    SetFont(fonts.header, family, db.headerFontSize or 13)
    SetFont(fonts.info, family, db.infoFontSize or 12)
    SetFont(fonts.description, family, db.descriptionFontSize or 11)
    FontManager.fontsInitialized = true
end

function FontManager:ApplyFonts(tooltip)
    if not self.fontsInitialized then UpdateFonts() end

    for i = 1, tooltip:NumLines() do
        local left, right = GetLines(tooltip, i)
        if left and left:IsShown() then
            if i == 1 then
                left:SetFontObject(fonts.title)
            elseif i <= 3 then
                left:SetFontObject(fonts.header)
            else
                left:SetFontObject(fonts.info)
            end
        end
        if right and right:IsShown() then
            right:SetFontObject(fonts.description)
        end
    end
end
