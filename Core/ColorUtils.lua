local addonName, ET = ...

ET.ColorUtils = ET.ColorUtils or {}
local ColorUtils = ET.ColorUtils

function ColorUtils:GetClassColor(classFileName)
    local color = classFileName and RAID_CLASS_COLORS[classFileName]
    if color then
        return color.r, color.g, color.b
    end
    return 1, 1, 1
end
