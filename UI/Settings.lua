local addonName, ET = ...
local UI = {}
ET.SettingsUI = UI

local nav = {
    { "overview", "Overview" }, { "general", "General" },
    { "playerinfo", "Player Info" }, { "appearance", "Appearance" },
    { "features", "Features" }, { "truestat", "Items & Stats" },
    { "cursor", "Cursor" }, { "profiles", "Profiles" },
}
local backdrop = {
    bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
local navBackdrop = {
    bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = false, edgeSize = 8,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
}
local window, body, overview, scroll, summary, hint, pageTitle
local sideChild, clientLabel
local buttons, rows, headings = {}, {}, {}
local pages, navItems = {}, {}
local selected = "overview"
local unpack = unpack

local function Plain(text)
    text = (text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    return (text:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function Value(value, info)
    if type(value) == "function" then return value(info) end
    return value
end

local function Label(parent, font, text, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    return fs
end

local function SortedKeys(group)
    local keys = {}
    for key in pairs(group.args or {}) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b)
        local x, y = group.args[a].order or 100, group.args[b].order or 100
        if x == y then return a < b end
        return x < y
    end)
    return keys
end

local function Collect(group, path, result, blocked, options)
    for _, key in ipairs(SortedKeys(group)) do
        local opt = group.args[key]
        local info = { unpack(path) }
        info[#info + 1] = key
        info.options, info.handler, info.arg = options, ET, opt.arg
        if not Value(opt.hidden, info) then
            local disabled = blocked or Value(opt.disabled, info)
            if opt.type == "group" then
                Collect(opt, info, result, disabled, options)
            elseif opt.type == "toggle" and type(opt.get) == "function" then
                result[#result + 1] = {
                    label = Plain(Value(opt.name, info)), path = path,
                    on = opt.get(info) and true or false, disabled = disabled,
                    desc = Plain(Value(opt.desc, info)),
                }
            end
        end
    end
end

local function NewRow()
    local row = CreateFrame("Button", nil, overview)
    row:SetHeight(22)
    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.06)
    row.dot = row:CreateTexture(nil, "ARTWORK")
    row.dot:SetSize(8, 8)
    row.dot:SetPoint("LEFT", 4, 0)
    row.state = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.state:SetPoint("RIGHT", -4, 0)
    row.state:SetWidth(48)
    row.state:SetJustifyH("RIGHT")
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.label:SetPoint("LEFT", row.dot, "RIGHT", 8, 0)
    row.label:SetPoint("RIGHT", row.state, "LEFT", -6, 0)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    row:SetScript("OnClick", function(self)
        GameTooltip:Hide()
        UI.ShowPage(unpack(self.def.path))
    end)
    row:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.def.label, 1, 0.82, 0)
        if self.def.desc ~= "" then GameTooltip:AddLine(self.def.desc, 0.8, 0.8, 0.8, true) end
        if self.def.disabled then
            GameTooltip:AddLine("This setting is currently inactive.", 0.7, 0.7, 0.7, true)
        end
        GameTooltip:AddLine("Click to open its settings.", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    row:SetScript("OnHide", function(self)
        if GameTooltip:GetOwner() == self then GameTooltip:Hide() end
    end)
    return row
end

function UI.RefreshOverview()
    if not window or not window:IsShown() or selected ~= "overview" then return end
    local options = ET.ConfigManager.GetOptionsTable()
    local width = scroll:GetWidth()
    overview:SetWidth(width)
    local colWidth = math.floor((width - 36) / 2)
    local colY = { -76, -76 }
    local rowCount, groupCount, onCount, total = 0, 0, 0, 0
    for i = 2, #nav - 1 do
        local id, title = unpack(nav[i])
        local group = options.args[id]
        local defs = {}
        if group then Collect(group, { id }, defs, false, options) end
        if #defs > 0 then
            groupCount = groupCount + 1
            local col = colY[1] >= colY[2] and 1 or 2
            local x, y = 10 + (col - 1) * (colWidth + 16), colY[col]
            local head = headings[groupCount]
            if not head then
                head = Label(overview, "GameFontNormal", "", 0, 0)
                head.rule = overview:CreateTexture(nil, "ARTWORK")
                head.rule:SetColorTexture(1, 0.82, 0, 0.25)
                head.rule:SetHeight(1)
                headings[groupCount] = head
            end
            head:ClearAllPoints()
            head:SetPoint("TOPLEFT", x, y)
            head:SetText(title)
            head:Show()
            head.rule:ClearAllPoints()
            head.rule:SetPoint("TOPLEFT", x, y - 17)
            head.rule:SetWidth(colWidth)
            head.rule:Show()
            y = y - 24
            for _, def in ipairs(defs) do
                rowCount = rowCount + 1
                local row = rows[rowCount] or NewRow()
                rows[rowCount] = row
                row.def = def
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", x, y)
                row:SetWidth(colWidth)
                row.label:SetText(def.label)
                local on = def.on and not def.disabled
                row.dot:SetColorTexture(on and 0.25 or 0.35, on and 0.85 or 0.35, 0.35, 1)
                local shade = on and 0.95 or 0.55
                row.label:SetTextColor(shade, shade, shade)
                row.state:SetText(def.disabled and "|cff888888Inactive|r" or (on and "|cff66dd77On|r" or "|cff888888Off|r"))
                row:Show()
                total = total + 1
                if on then onCount = onCount + 1 end
                y = y - 22
            end
            colY[col] = y - 14
        end
    end
    for i = rowCount + 1, #rows do rows[i]:Hide() end
    for i = groupCount + 1, #headings do headings[i]:Hide(); headings[i].rule:Hide() end
    summary:SetText(("|cff66dd77%d|r of %d options active"):format(onCount, total))
    hint:SetText(EpicTipDB.enabled and "Green is on; grey is off or inactive. Click a line to open its settings."
        or "EpicTip is disabled. Open General to turn it on; your preferences are saved.")
    overview:SetHeight(math.abs(math.min(colY[1], colY[2])) + 12)
    scroll:UpdateScrollChildRect()
end

local function StyleNav(item, active, parentActive)
    local b = item.button
    if active then
        b:SetBackdropColor(0.2, 0.2, 0.2, 1)
        b:SetBackdropBorderColor(1, 0.82, 0, 1)
        b.text:SetTextColor(1, 0.82, 0)
    elseif item.top then
        b:SetBackdropColor(0.15, 0.15, 0.15, 0.8)
        b:SetBackdropBorderColor(0.35, 0.35, 0.35, 0.8)
        b.text:SetTextColor(0.9, 0.9, 0.9)
    else
        b:SetBackdropColor(0.12, 0.12, 0.12, 0.7)
        b:SetBackdropBorderColor(0.25, 0.25, 0.25, 0.6)
        b.text:SetTextColor(0.7, 0.7, 0.7)
    end
    if b.accent then b.accent:SetColorTexture(1, 0.82, 0, (active or parentActive) and 1 or 0.4) end
end

local function NavButton(key, top)
    local b = buttons[key]
    if b then return b end
    b = CreateFrame("Button", nil, sideChild, "BackdropTemplate")
    b:SetBackdrop(navBackdrop)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(0.3, 0.3, 0.3, 0.3)
    b.text = b:CreateFontString(nil, "OVERLAY", top and "GameFontNormal" or "GameFontNormalSmall")
    b.text:SetPoint("LEFT", 10, 0)
    b.text:SetPoint("RIGHT", -4, 0)
    b.text:SetJustifyH("LEFT")
    b.text:SetWordWrap(false)
    if top then
        b.accent = b:CreateTexture(nil, "ARTWORK")
        b.accent:SetPoint("TOPLEFT", 2, -3)
        b.accent:SetPoint("BOTTOMLEFT", 2, 3)
        b.accent:SetWidth(3)
    end
    b:SetScript("OnClick", function(self) UI.ShowPage(unpack(self.item.path)) end)
    buttons[key] = b
    return b
end

-- Sidebar: each section is a heading; its tabs (child groups) sit under it as
-- indented sub-pages, the same layout as ChatterNatter's settings.
local function BuildSidebar()
    local options = ET.ConfigManager.GetOptionsTable()
    wipe(pages)
    wipe(navItems)
    for _, entry in ipairs(nav) do
        local id, title = entry[1], entry[2]
        local group = options.args[id]
        if id == "overview" or group then
            local top = { key = id, path = { id }, text = title, top = true }
            navItems[#navItems + 1] = top
            if group then
                for _, sub in ipairs(SortedKeys(group)) do
                    local opt = group.args[sub]
                    local info = { id, sub, options = options, handler = ET, arg = opt.arg }
                    if opt.type == "group" and not opt.inline and not opt.guiInline and not Value(opt.hidden, info) then
                        local item = { key = id .. "." .. sub, path = { id, sub }, text = Plain(Value(opt.name, info)), parent = top }
                        top.first = top.first or item
                        navItems[#navItems + 1] = item
                        pages[item.key] = item
                    end
                end
            end
            pages[id] = top.first or top
        end
    end
    for _, b in pairs(buttons) do b:Hide() end
    local y = -6
    for _, item in ipairs(navItems) do
        local b = NavButton(item.key, item.top)
        b.item = item
        item.button = b
        b:ClearAllPoints()
        if item.top then
            b:SetPoint("TOPLEFT", 4, y)
            b:SetSize(156, 34)
        else
            b:SetPoint("TOPLEFT", 18, y)
            b:SetSize(142, 28)
        end
        b.text:SetText(item.text)
        b:Show()
        y = y - b:GetHeight() - 2
    end
    clientLabel:ClearAllPoints()
    clientLabel:SetPoint("TOPLEFT", 10, y - 12)
    sideChild:SetHeight(math.abs(y) + 36)
end

function UI.ShowPage(...)
    local path = { ... }
    local item
    while #path > 0 do
        item = pages[table.concat(path, ".")]
        if item then break end
        path[#path] = nil
    end
    item = item or pages.overview
    selected = item.key
    for _, entry in ipairs(navItems) do
        StyleNav(entry, entry == item, entry == item.parent)
    end
    body:ReleaseChildren()
    body.frame:Hide()
    scroll:Hide()
    pageTitle:Hide()
    if selected == "overview" then
        scroll:Show()
        scroll:SetVerticalScroll(0)
        UI.RefreshOverview()
    else
        pageTitle:SetText(item.parent and (item.parent.text .. "  |cff888888>|r  |cffffffff" .. item.text .. "|r") or item.text)
        pageTitle:Show()
        body.frame:Show()
        LibStub("AceConfigDialog-3.0"):Open("EpicTip", body, unpack(item.path))
    end
end

function UI.Open()
    if not EpicTipDB then return false end
    if not window then
        window = CreateFrame("Frame", "EpicTipSettingsWindow", UIParent, "BackdropTemplate")
        window:SetSize(960, 640)
        window:SetPoint("CENTER")
        window:SetBackdrop(backdrop)
        window:SetBackdropColor(0.05, 0.05, 0.07, 0.97)
        window:SetBackdropBorderColor(0.4, 0.4, 0.4, 1)
        window:SetFrameStrata("DIALOG")
        window:SetClampedToScreen(true)
        window:SetMovable(true)
        window:EnableMouse(true)
        window:RegisterForDrag("LeftButton")
        window:SetScript("OnDragStart", window.StartMoving)
        window:SetScript("OnDragStop", window.StopMovingOrSizing)
        window:SetScript("OnHide", function(self)
            self:StopMovingOrSizing()
            body:ReleaseChildren()
        end)
        tinsert(UISpecialFrames, "EpicTipSettingsWindow")
        local bar = window:CreateTexture(nil, "BACKGROUND")
        bar:SetPoint("TOPLEFT", 4, -4)
        bar:SetPoint("TOPRIGHT", -4, -4)
        bar:SetHeight(40)
        bar:SetColorTexture(0.15, 0.15, 0.15, 0.8)
        Label(window, "GameFontNormalHuge", "EpicTip", 20, -13)
        local version = Label(window, "GameFontNormalSmall", "v" .. ET.VERSION, 800, -18)
        version:SetTextColor(0.6, 0.6, 0.6)
        local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        close:SetScript("OnClick", function() window:Hide() end)
        local sidebar = CreateFrame("Frame", nil, window, "BackdropTemplate")
        sidebar:SetPoint("TOPLEFT", 10, -50)
        sidebar:SetPoint("BOTTOMLEFT", 10, 10)
        sidebar:SetWidth(190)
        sidebar:SetBackdrop(backdrop)
        sidebar:SetBackdropColor(0.1, 0.1, 0.1, 0.9)
        sidebar:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
        local sideScroll = CreateFrame("ScrollFrame", nil, sidebar, "UIPanelScrollFrameTemplate")
        sideScroll:SetPoint("TOPLEFT", 4, -4)
        sideScroll:SetPoint("BOTTOMRIGHT", -24, 4)
        sideChild = CreateFrame("Frame", nil, sideScroll)
        sideChild:SetSize(162, 1)
        sideScroll:SetScrollChild(sideChild)
        local client = ET.APICompatibility.isForever and "WoW Forever" or "World of Warcraft"
        clientLabel = Label(sideChild, "GameFontNormalSmall", client, 10, -6)
        pageTitle = Label(window, "GameFontNormalLarge", "", 216, -60)
        body = LibStub("AceGUI-3.0"):Create("SimpleGroup")
        body:SetAutoAdjustHeight(false)
        body.frame:SetParent(window)
        body.frame:SetFrameStrata("DIALOG")
        body.frame:ClearAllPoints()
        body.frame:SetPoint("TOPLEFT", 212, -86)
        body:SetWidth(732)
        body:SetHeight(540)
        scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 210, -54)
        scroll:SetPoint("BOTTOMRIGHT", -34, 14)
        overview = CreateFrame("Frame", nil, scroll)
        overview:SetSize(716, 1)
        scroll:SetScrollChild(overview)
        Label(overview, "GameFontNormalLarge", "Overview", 10, -10)
        summary = Label(overview, "GameFontHighlight", "", 130, -12)
        hint = Label(overview, "GameFontNormalSmall", "", 10, -35)
        hint:SetWidth(690)
        hint:SetTextColor(0.7, 0.7, 0.7)
    end
    BuildSidebar()
    window:SetScale(math.min(1, UIParent:GetWidth() / 980, UIParent:GetHeight() / 660))
    window:Show()
    UI.ShowPage("overview")
    return true
end
