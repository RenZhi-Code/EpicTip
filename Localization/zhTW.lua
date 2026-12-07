local addonName, ET = ...

-- Traditional Chinese; anything missing falls back to english
if GetLocale() ~= "zhTW" then return end

local L = ET.L

L["Show Item Level"] = "顯示物品等級"
L["Show PvP Rating"] = "顯示PvP評級"
L["Tooltip Scale"] = "滑鼠提示縮放"
L["Target:"] = "目標:"
L["Specialization:"] = "專精:"
L["Role:"] = "角色:"
L["Mythic+ Rating:"] = "大秘境評級:"
L["PvP Rating:"] = "PvP評級:"
L["Item Level:"] = "物品等級:"
L["Source:"] = "來源:"
L["Type:"] = "類型:"
L["Slot:"] = "位置:"
L["Stack:"] = "堆疊:"
L["Mount Type:"] = "坐騎類型:"
L["Status:"] = "狀態:"
L["Faction:"] = "陣營:"
L["Mount Information"] = "坐騎資訊"
L["True Stat Values"] = "真實屬性值"
