-- Know Your Enemy: settings panel in the standard Interface > AddOns options.
-- Every control applies immediately (no /reload) and is saved in SavedVariables.
local _, ET = ...
local L = ET.L

local panel, category
local refreshers = {}

local function S() return ET.db.settings end

local function set(key, value)
    S()[key] = value
    ET:Fire("SETTINGS_CHANGED", key)
end

local function addRefresher(fn) refreshers[#refreshers + 1] = fn end

local function refreshAll()
    for _, fn in ipairs(refreshers) do pcall(fn) end
end

local function checkbox(parent, x, y, label, key, onChange)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(26, 26)
    cb:SetPoint("TOPLEFT", x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    fs:SetText(label)
    cb.label = fs
    cb:SetScript("OnClick", function(self)
        local v = self:GetChecked() and true or false
        if onChange then onChange(v) else set(key, v) end
    end)
    addRefresher(function() cb:SetChecked(S()[key]) end)
    return cb
end

local sliderCount = 0
local function slider(parent, x, y, label, key, minV, maxV, step, fmt)
    sliderCount = sliderCount + 1
    local name = "EnemyTrackerOptionSlider" .. sliderCount
    local ok, s = pcall(CreateFrame, "Slider", name, parent, "OptionsSliderTemplate")
    if not ok then
        s = CreateFrame("Slider", name, parent)
        s:SetOrientation("HORIZONTAL")
        s:SetHeight(16)
        s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
        local bg = s:CreateTexture(nil, "BACKGROUND")
        bg:SetPoint("LEFT"); bg:SetPoint("RIGHT"); bg:SetHeight(6)
        bg:SetColorTexture(1, 1, 1, 0.2)
    end
    for _, suffix in ipairs({ "Low", "High", "Text" }) do
        local r = _G[name .. suffix]
        if r then r:SetText("") end
    end
    s:SetWidth(220)
    s:SetPoint("TOPLEFT", x, y - 18)
    s:SetMinMaxValues(minV, maxV)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    local title = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("BOTTOMLEFT", s, "TOPLEFT", 0, 4)
    title:SetText(label)
    local valueText = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    valueText:SetPoint("LEFT", s, "RIGHT", 10, 0)
    local updating = false
    s:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v / step + 0.5) * step
        valueText:SetText(string.format(fmt, v))
        if not updating and S()[key] ~= v then set(key, v) end
    end)
    addRefresher(function()
        updating = true
        s:SetValue(S()[key])
        valueText:SetText(string.format(fmt, S()[key]))
        updating = false
    end)
    return s
end

local function button(parent, text, w)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(w or 140, 22)
    b:SetText(text)
    return b
end

-- "< value >" selector, avoids dropdown APIs that differ between clients.
local function cycler(parent, x, y, label, getItems, key, labelOf, labelW, valueW)
    local title = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", x, y)
    title:SetText(label)
    local prev = button(parent, "<", 26)
    prev:SetPoint("TOPLEFT", x + (labelW or 130), y + 4)
    local valueText = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    valueText:SetPoint("LEFT", prev, "RIGHT", 8, 0)
    valueText:SetWidth(valueW or 150)
    local nextB = button(parent, ">", 26)
    nextB:SetPoint("LEFT", valueText, "RIGHT", 8, 0)
    local function step(dir)
        local items = getItems()
        local idx = 1
        for i, v in ipairs(items) do if v == S()[key] then idx = i end end
        idx = (idx - 1 + dir) % #items + 1
        set(key, items[idx])
        valueText:SetText(labelOf(items[idx]))
    end
    prev:SetScript("OnClick", function() step(-1) end)
    nextB:SetScript("OnClick", function() step(1) end)
    addRefresher(function() valueText:SetText(labelOf(S()[key])) end)
end

local function build()
    panel = CreateFrame("Frame", "EnemyTrackerOptionsPanel")
    panel.name = "Know Your Enemy"

    -- The settings are taller than the window: they sit on a page that
    -- scrolls (mouse wheel or the bar on the right).
    local ok, scroll = pcall(CreateFrame, "ScrollFrame", "EnemyTrackerOptionsScroll", panel, "UIPanelScrollFrameTemplate")
    if not ok or not scroll then scroll = CreateFrame("ScrollFrame", "EnemyTrackerOptionsScroll", panel) end
    scroll:SetPoint("TOPLEFT", 0, -4)
    scroll:SetPoint("BOTTOMRIGHT", -28, 4)
    local page = CreateFrame("Frame", nil, scroll)
    page:SetSize(620, 800)
    scroll:SetScrollChild(page)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local max = self:GetVerticalScrollRange() or 0
        local v = (self:GetVerticalScroll() or 0) - delta * 40
        self:SetVerticalScroll(math.max(0, math.min(max, v)))
    end)
    scroll:SetScript("OnSizeChanged", function(self, w) if w and w > 0 then page:SetWidth(w) end end)
    panel.scroll, panel.page = scroll, page

    local title = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Know Your Enemy " .. ET.version)

    local y = -48
    checkbox(page, 16, y, L.OPT_SCAN, "scanEnabled", function(v) ET:SetScanning(v) end); y = y - 28
    checkbox(page, 16, y, L.OPT_VISUAL, "visual"); y = y - 28
    checkbox(page, 16, y, L.OPT_SOUND, "sound"); y = y - 32
    cycler(page, 20, y, L.OPT_ALERT_MODE, function() return ET.ALERT_MODES end, "alertMode",
        function(m) return L["ALERT_MODE_" .. tostring(m)] or tostring(m) end)
    y = y - 40

    slider(page, 20, y, L.OPT_SCALE, "scale", 0.5, 2.0, 0.05, "%.2f"); y = y - 56
    slider(page, 20, y, L.OPT_AUTOHIDE, "autoHide", 0, 120, 5, "%d"); y = y - 56

    cycler(page, 20, y, L.OPT_SOUND_CHOICE, function()
        local keys = {}
        for _, s in ipairs(ET:GetSounds()) do keys[#keys + 1] = s.key end
        return keys
    end, "soundKey", function(k) local s = ET:GetSound(k); return s and s.label or tostring(k) end)
    y = y - 32
    cycler(page, 20, y, L.OPT_CHANNEL, function() return ET.CHANNELS end, "soundChannel",
        function(c) return L["CHANNEL_" .. tostring(c)] or tostring(c) end)
    y = y - 30

    local volumeNote = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    volumeNote:SetPoint("TOPLEFT", 20, y)
    volumeNote:SetWidth(560)
    volumeNote:SetJustifyH("LEFT")
    addRefresher(function() volumeNote:SetText(string.format(L.OPT_VOLUME_NOTE, ET:GetChannelVolume())) end)
    y = y - 34

    local testSound = button(page, L.OPT_TEST_SOUND, 150)
    testSound:SetPoint("TOPLEFT", 20, y)
    testSound:SetScript("OnClick", function() ET:PlayAlertSound(true) end)
    local testAlert = button(page, L.OPT_TEST_ALERT, 150)
    testAlert:SetPoint("LEFT", testSound, "RIGHT", 10, 0)
    testAlert:SetScript("OnClick", function() ET:TestAlert() end)
    y = y - 36

    checkbox(page, 16, y, L.OPT_COUNTER, "showCounter"); y = y - 28
    checkbox(page, 16, y, L.OPT_FLAGS, "showFlags"); y = y - 28
    checkbox(page, 16, y, L.OPT_PLATE_MARKS, "plateMarks"); y = y - 28
    checkbox(page, 16, y, L.OPT_MINIMAP, "showMinimap"); y = y - 28
    local clCheck = checkbox(page, 16, y, L.OPT_COMBATLOG, "useCombatLog"); y = y - 28
    addRefresher(function()
        local off = ET.combatLogAvailable == false
        clCheck:SetEnabled(not off)
        clCheck.label:SetText(L.OPT_COMBATLOG .. (off and (" " .. L.OPT_COMBATLOG_UNAVAILABLE) or ""))
    end)
    checkbox(page, 16, y, L.OPT_GROUP, "useGroupTargets"); y = y - 28
    checkbox(page, 16, y, L.OPT_LOCK, "locked", function(v)
        if not ET:SetLocked(v) then refreshAll() end
    end)
    local resetPos = button(page, L.OPT_RESETPOS, 150)
    resetPos:SetPoint("TOPLEFT", 400, y)
    resetPos:SetScript("OnClick", function() ET:ResetPositions() end)
    y = y - 28
    checkbox(page, 16, y, L.OPT_DEBUG, "debug"); y = y - 28
    -- Windows are built once, so the other look takes a reload.
    checkbox(page, 16, y, L.OPT_OLD_UI, "oldInterface", function(v)
        set("oldInterface", v)
        ET:ShowPopup("ENEMYTRACKER_RELOAD", L.STYLE_RELOAD, nil, nil, L.BTN_RELOAD, L.BTN_LATER)
    end); y = y - 36

    local note = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", 20, y)
    note:SetWidth(560)
    note:SetJustifyH("LEFT")
    note:SetText(L.OPT_DETECTION_NOTE)
    page:SetHeight(-y + (note:GetStringHeight() or 40) + 40)

    -- Right column: corner note with the player's description.
    local rx, ry = 360, -48
    local header = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", rx, ry)
    header:SetText(L.OPT_NOTE_HEADER)
    ry = ry - 22
    checkbox(page, rx - 4, ry, L.OPT_NOTE, "noteEnabled"); ry = ry - 36
    cycler(page, rx, ry, L.OPT_NOTE_CORNER, function() return ET.NOTE_CORNERS end, "noteCorner",
        function(c) return L["CORNER_" .. tostring(c)] or tostring(c) end, 90, 110)
    ry = ry - 36
    slider(page, rx + 4, ry, L.OPT_NOTE_SCALE, "noteScale", 0.5, 2.0, 0.05, "%.2f"); ry = ry - 56
    slider(page, rx + 4, ry, L.OPT_NOTE_DURATION, "noteDuration", 0, 60, 1, "%d"); ry = ry - 40
    local testNote = button(page, L.OPT_TEST_NOTE, 150)
    testNote:SetPoint("TOPLEFT", rx + 4, ry)
    testNote:SetScript("OnClick", function() ET:TestDescriptionNote() end)
    ry = ry - 44

    -- Addon language; switching offers a reload so every window follows.
    local langHeader = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    langHeader:SetPoint("TOPLEFT", rx, ry)
    langHeader:SetText(L.OPT_LANGUAGE)
    ry = ry - 24
    local langPrev = button(page, "<", 26)
    langPrev:SetPoint("TOPLEFT", rx, ry + 4)
    local langText = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    langText:SetPoint("LEFT", langPrev, "RIGHT", 8, 0)
    langText:SetWidth(150)
    local langNext = button(page, ">", 26)
    langNext:SetPoint("LEFT", langText, "RIGHT", 8, 0)
    local function stepLanguage(dir)
        local list, idx = ET.LANGUAGES, 1
        for i, v in ipairs(list) do if v == S().language then idx = i end end
        ET:SetLanguage(list[(idx - 1 + dir) % #list + 1])
    end
    langPrev:SetScript("OnClick", function() stepLanguage(-1) end)
    langNext:SetScript("OnClick", function() stepLanguage(1) end)
    panel.langNext, panel.langText = langNext, langText
    addRefresher(function() langText:SetText(L["LANG_" .. tostring(S().language)] or tostring(S().language)) end)

    panel:SetScript("OnShow", refreshAll)

    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

function ET:OpenOptions()
    if category and Settings and Settings.OpenToCategory then
        local id = category.GetID and category:GetID() or category.ID
        Settings.OpenToCategory(id)
    elseif InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel) -- first call may only open the frame
    end
end

ET:On("DB_READY", build)
ET:On("SETTINGS_CHANGED", function() if panel and panel:IsShown() then refreshAll() end end)
ET:On("LOCK_CHANGED", function() if panel and panel:IsShown() then refreshAll() end end)
