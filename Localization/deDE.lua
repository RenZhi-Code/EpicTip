local addonName, ET = ...

-- German; anything missing falls back to english
if GetLocale() ~= "deDE" then return end

local L = ET.L

L["Show Item Level"] = "Gegenstandsstufe anzeigen"
L["Show PvP Rating"] = "PvP-Wertung anzeigen"
L["Tooltip Scale"] = "Tooltip-Skalierung"
L["Target:"] = "Ziel:"
L["Specialization:"] = "Spezialisierung:"
L["Role:"] = "Rolle:"
L["Mythic+ Rating:"] = "Mythic+ Wertung:"
L["PvP Rating:"] = "PvP-Wertung:"
L["Item Level:"] = "Gegenstandsstufe:"
L["Source:"] = "Quelle:"
L["Type:"] = "Typ:"
L["Slot:"] = "Platz:"
L["Stack:"] = "Stapel:"
L["Mount Type:"] = "Reittiertyp:"
L["Faction:"] = "Fraktion:"
