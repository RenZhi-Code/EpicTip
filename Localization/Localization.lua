local addonName, ET = ...

-- the english text is the key itself, so a missing translation shows english;
-- locale files only list strings that differ
local L = setmetatable({}, {
    __index = function(t, k)
        local v = tostring(k)
        rawset(t, k, v)
        return v
    end,
})
ET.L = L
