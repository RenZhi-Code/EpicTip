local addonName, ET = ...
local build = tonumber((select(4, GetBuildInfo())))
local issecretvalue = issecretvalue

function ET.IsSecret(value)
    return issecretvalue and issecretvalue(value) or false
end

-- forever is the retail engine with a 1.x interface number
ET.APICompatibility = {
    isRetail = build >= 100000,
    isForever = build >= 16000 and build < 20000,
}
