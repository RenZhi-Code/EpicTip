local addonName, ET = ...

-- Russian; anything missing falls back to english
if GetLocale() ~= "ruRU" then return end

local L = ET.L

L["Show Item Level"] = "Показать уровень предмета"
L["Show PvP Rating"] = "Показать рейтинг PvP"
L["Tooltip Scale"] = "Масштаб подсказки"
L["Target:"] = "Цель:"
L["Specialization:"] = "Специализация:"
L["Role:"] = "Роль:"
L["Mythic+ Rating:"] = "Рейтинг Мифик+:"
L["PvP Rating:"] = "Рейтинг PvP:"
L["Item Level:"] = "Уровень предмета:"
L["Source:"] = "Источник:"
L["Type:"] = "Тип:"
L["Slot:"] = "Ячейка:"
L["Stack:"] = "Стак:"
L["Mount Type:"] = "Тип маунта:"
L["Status:"] = "Статус:"
L["Faction:"] = "Фракция:"
L["Mount Information"] = "Информация о транспорте"
L["True Stat Values"] = "Истинные значения характеристик"
