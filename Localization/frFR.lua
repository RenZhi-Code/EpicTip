local addonName, ET = ...

-- French; anything missing falls back to english
if GetLocale() ~= "frFR" then return end

local L = ET.L

L["Show Item Level"] = "Afficher le niveau d'objet"
L["Show PvP Rating"] = "Afficher le classement JcJ"
L["Tooltip Scale"] = "Échelle de l'info-bulle"
L["Target:"] = "Cible :"
L["Specialization:"] = "Spécialisation :"
L["Role:"] = "Rôle :"
L["Mythic+ Rating:"] = "Classement Mythic+ :"
L["PvP Rating:"] = "Classement JcJ :"
L["Item Level:"] = "Niveau d'objet :"
L["Source:"] = "Source :"
L["Type:"] = "Type :"
L["Slot:"] = "Emplacement :"
L["Stack:"] = "Pile :"
L["Mount Type:"] = "Type de monture :"
L["Status:"] = "Statut :"
L["Faction:"] = "Faction :"
L["Mount Information"] = "Informations de monture"
L["True Stat Values"] = "Vraies valeurs de statistiques"
