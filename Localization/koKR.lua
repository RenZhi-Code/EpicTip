local addonName, ET = ...

-- Korean; anything missing falls back to english
if GetLocale() ~= "koKR" then return end

local L = ET.L

L["Show Item Level"] = "아이템 레벨 표시"
L["Show PvP Rating"] = "PvP 등급 표시"
L["Tooltip Scale"] = "툴팁 크기"
L["Target:"] = "대상:"
L["Specialization:"] = "전문화:"
L["Role:"] = "역할:"
L["Mythic+ Rating:"] = "쐐기돌 등급:"
L["PvP Rating:"] = "PvP 등급:"
L["Item Level:"] = "아이템 레벨:"
L["Source:"] = "출처:"
L["Type:"] = "유형:"
L["Slot:"] = "슬롯:"
L["Stack:"] = "묶음:"
L["Mount Type:"] = "탈것 유형:"
L["Status:"] = "상태:"
L["Faction:"] = "진영:"
L["Mount Information"] = "탈것 정보"
L["True Stat Values"] = "실제 능력치 값"
