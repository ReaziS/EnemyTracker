-- Know Your Enemy: the dashboard, as a bounty hunter's journal.
--
-- Left: the list on parchment (race portrait with the faction emblem and the
-- class icon on its corners, name, when last seen and kills, a warning sign
-- while the player is nearby), with search and a faction select above it.
-- Right: the page of the selected player (race portrait, faction, what we
-- know of them, kills each way, the note). Bottom, on the leather: add,
-- settings, and the actions on the selected player.
-- The list is virtual (a fixed set of rows and a scroll offset), so it stays
-- fast with hundreds of entries.
-- With "Old interface" on, DashboardFlat.lua is used instead.
local _, ET = ...
local L = ET.L
local UI = ET.UI

local W, H = 930, 600
local LIST_X, LIST_Y, LIST_W, LIST_H = 33, 138, 512, 395
local PAGE_X, PAGE_Y = 549, 78
local PAGE_W, PAGE_H = W - PAGE_X - 20, 461
local ROW_H, VISIBLE_ROWS = 62, 5
local ROW_W = 470
local FOOTER_TOP, FOOTER_BOTTOM = PAGE_Y + PAGE_H, H - 12   -- the leather band
local BTN_H = 34

local frame, rows, slider, searchBox, addBox, countText, scanCheck, filterBtn, filterMenu
local clearBtn, removeBtn, descBox, descSave
local page = {}
local descKey           -- record whose description is in descBox
local data = {}         -- filtered + sorted entries { key, e, shared }
local offset = 0
local selectedKey

local FILTERS = { "all", "Horde", "Alliance", "shared" }
local filter = "all"

local function factionName(f)
    if f == "Horde" then return L.HORDE elseif f == "Alliance" then return L.ALLIANCE end
end

local function ownFaction(e)
    local mine = ET.UnitFaction("player")
    return mine ~= nil and e.faction == mine
end

local function passes(e, shared)
    if filter == "all" then return true end
    if filter == "shared" then return shared end
    return e.faction == filter
end

local function rebuildData()
    wipe(data)
    local text = searchBox and ET.Utf8Lower(ET.Trim(searchBox:GetText() or "")) or ""
    for key, e in pairs(ET.db.enemies) do
        if (text == "" or key:find(text, 1, true)) and passes(e, false) then
            data[#data + 1] = { key = key, e = e }
        end
    end
    -- Players shared by groups, listed with the player's own.
    for key, e in pairs(ET.sharedView) do
        if (text == "" or key:find(text, 1, true)) and passes(e, true) then
            data[#data + 1] = { key = key, e = e, shared = true }
        end
    end
    -- Nearby first, then the most recently seen.
    table.sort(data, function(a, b)
        local na, nb = ET.nearby[a.key] and 1 or 0, ET.nearby[b.key] and 1 or 0
        if na ~= nb then return na > nb end
        local sa, sb = a.e.lastSeen or 0, b.e.lastSeen or 0
        if sa ~= sb then return sa > sb end
        return a.key < b.key
    end)
end

-- When last seen, the way people say it: "5 min ago", "3 h ago", "2 d ago";
-- after a week just "long ago" with a short date.
function ET.FormatSeen(ts)
    if not ts or ts == 0 then return L.NEVER end
    local diff = time() - ts
    if diff < 60 then return L.JUST_NOW end
    if diff < 3600 then return string.format(L.MIN_AGO, math.floor(diff / 60)) end
    if diff < 86400 then return string.format(L.HOURS_AGO, math.floor(diff / 3600)) end
    if diff < 7 * 86400 then return string.format(L.DAYS_AGO, math.floor(diff / 86400)) end
    return string.format(L.LONG_AGO, date("%d.%m.%y", ts))
end

local function seenText(key, e)
    if ET.nearby[key] then return UI.Color("accent", L.JUST_NOW) end
    if (e.lastSeen or 0) == 0 then return UI.Color("muted", L.NEVER) end
    return ET.FormatSeen(e.lastSeen)
end

-------------------------------------------------------------------------------
-- The page of the selected player
-------------------------------------------------------------------------------
local function updatePage()
    local key = selectedKey
    local e = key and ET:GetTracked(key)
    page.content:SetShown(e ~= nil)
    page.empty:SetShown(e == nil)
    if not e then return end
    local looks = ET:LooksOf(key)
    UI.SetRacePortrait(page.portrait, looks and looks.race)
    page.classIcon:SetShown(UI.SetClassIcon(page.classIcon, looks and looks.class))
    local name = e.name
    if not e.needsSurname then name = (ET:ColoredName(key, name)) end
    page.name:SetText(name)
    local known = UI.SetFactionIcon(page.factionIcon, e.faction)
    page.factionIcon:SetShown(known)
    page.faction:SetText(known and UI.Color(e.faction == "Horde" and "horde" or "alliance", factionName(e.faction))
        or UI.Color("muted", L.FACTION_UNKNOWN))
    local line = ""
    if looks and (looks.level or looks.class) then
        local level = looks.level == -1 and "??" or (looks.level and tostring(looks.level) or "?")
        line = string.format(L.LOOKS_LINE, level, looks.class and ET.ClassName(looks.class) or "")
    end
    page.looks:SetText(line)
    page.guild:SetText(looks and looks.guild and string.format(L.LOOKS_GUILD, looks.guild) or "")

    local own = ownFaction(e)
    page.kills:SetShown(not own)
    page.deaths:SetShown(not own)
    page.killsIcon:SetShown(not own)
    page.deathsIcon:SetShown(not own)
    page.ownNote:SetShown(own)
    page.kills:SetFormattedText(L.STAT_YOU_KILLED, e.stats and e.stats.iKilled or 0)
    page.deaths:SetFormattedText(L.STAT_KILLED_YOU, e.stats and e.stats.killedMe or 0)
    local times = e.stats and e.stats.detections or 0
    page.seen:SetText(string.format(L.STAT_SEEN, seenText(key, e)) .. (times > 0 and UI.Color("muted", "  •  " ..
        string.format(L.STAT_TIMES, times)) or ""))
    page.origin:SetText(e.shared and UI.Color("shared", string.format(L.SHARED_BY, e.owner or e.by or "?")) or "")
end

local function updateRows()
    if not frame or not frame:IsShown() then return end
    local maxOffset = math.max(0, #data - VISIBLE_ROWS)
    if offset > maxOffset then offset = maxOffset end
    slider:SetMinMaxValues(0, maxOffset)
    slider:SetValue(offset)
    slider:SetShown(maxOffset > 0)
    for i = 1, VISIBLE_ROWS do
        local row = rows[i]
        local item = data[offset + i]
        if item then
            local e = item.e
            row.key = item.key
            local looks = ET:LooksOf(item.key)
            local label = e.name
            if e.needsSurname then
                label = label .. "  " .. UI.Color("muted", L.NO_SURNAME)
            else
                local colored, hasClass = ET:ColoredName(item.key, label)
                label = hasClass and colored or (item.shared and UI.Color("shared", label) or label)
                if looks and looks.level then
                    label = label .. "  " .. UI.Color("muted", looks.level == -1 and "??" or tostring(looks.level))
                end
            end
            row.cols.name:SetText(label)
            local own = ownFaction(e)
            -- Your own faction is not watched, so instead of when they were
            -- seen the row shows what you wrote about them.
            if own then
                local desc = ET:DescriptionOf(item.key)
                row.cols.lastSeen:SetWidth(ROW_W - 74 - 56)
                row.cols.lastSeen:SetText(UI.Color("muted", desc ~= "" and ET.EscapeText(desc) or L.OWN_FACTION_SHORT))
            else
                row.cols.lastSeen:SetWidth(0)
                row.cols.lastSeen:SetText(seenText(item.key, e))
            end
            local extra = own and "" or ("   •   " .. string.format(L.ROW_KILLS, e.stats and e.stats.iKilled or 0))
            if item.shared then extra = extra .. "   •   " .. UI.Color("shared", L.FROM_GROUP) end
            row.cols.kills:SetText(extra)
            -- Race portrait, faction emblem at its bottom left, class icon at
            -- its bottom right.
            UI.SetRacePortrait(row.portrait, looks and looks.race)
            row.faction:SetShown(UI.SetFactionIcon(row.faction, e.faction))
            row.class:SetShown(UI.SetClassIcon(row.class, looks and looks.class))
            -- The warning sign: red while they are nearby, faded otherwise;
            -- none for players of your own faction.
            row.warn:SetShown(not own)
            row.warn:SetTexture(ET.nearby[item.key] and UI.TEX.WarnActive or UI.TEX.Warn)
            row.warn:SetAlpha(ET.nearby[item.key] and 1 or 0.55)
            local selected = item.key == selectedKey
            row.sel:SetShown(selected)
            row.line:SetShown(not selected)
            row:Show()
        else
            row.key = nil
            row:Hide()
        end
    end
    local shared = 0
    for _ in pairs(ET.sharedView) do shared = shared + 1 end
    countText:SetText(string.format(L.LIST_COUNT, ET:EnemyCount()) ..
        (shared > 0 and ("   •   " .. string.format(L.LIST_SHARED, shared)) or ""))
    filterBtn.label:SetText(L["FILTER_" .. filter:upper()])

    local hasSel = selectedKey and ET.db.enemies[selectedKey] ~= nil
    local sharedSel = selectedKey and not hasSel and ET.sharedView[selectedKey] ~= nil
    clearBtn:SetEnabled(hasSel and true or false)
    -- For a shared player the button adds them to the player's own list.
    removeBtn:SetText(sharedSel and L.BTN_ADD_TO_MINE or L.BTN_REMOVE)
    removeBtn:SetEnabled((hasSel or sharedSel) and true or false)
    scanCheck:SetChecked(ET.db.settings.scanEnabled)
    -- Load the selected player's description, but never overwrite what the
    -- user is typing for the same player.
    if descKey ~= selectedKey then
        descKey = hasSel and selectedKey or nil
        descBox:SetText(descKey and ET.db.enemies[descKey].description
            or (sharedSel and ET.sharedView[selectedKey].description) or "")
        descBox:ClearFocus()
    end
    descBox:SetEnabled(hasSel and true or false)
    descSave:SetEnabled(hasSel and true or false)
    updatePage()
end

local function refresh()
    if not frame or not frame:IsShown() then return end
    if selectedKey and not ET:GetTracked(selectedKey) then selectedKey = nil end
    rebuildData()
    updateRows()
end

-------------------------------------------------------------------------------
-- Building
-------------------------------------------------------------------------------
local function createRow(list, i)
    local row = CreateFrame("Button", "EnemyTrackerDashboardRow" .. i, list)
    row:SetSize(ROW_W, ROW_H)
    row:SetPoint("TOPLEFT", 12, -12 - (i - 1) * ROW_H)
    local sel = row:CreateTexture(nil, "BACKGROUND", nil, 1)
    sel:SetTexture(UI.TEX.RowSelected)
    sel:SetPoint("TOPLEFT", -4, 3)
    sel:SetPoint("BOTTOMRIGHT", 4, -3)
    sel:Hide()
    row.sel = sel
    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetTexture(UI.TEX.RowSelected)
    hl:SetAllPoints(sel)
    hl:SetAlpha(0.35)
    local line = row:CreateTexture(nil, "BACKGROUND", nil, 2)
    line:SetColorTexture(0.42, 0.27, 0.13, 0.45)
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", 6, 0)
    line:SetPoint("BOTTOMRIGHT", -6, 0)
    row.line = line

    local portrait = row:CreateTexture(nil, "ARTWORK")
    portrait:SetSize(50, 50)
    portrait:SetPoint("LEFT", 8, 0)
    row.portrait = portrait
    local faction = row:CreateTexture(nil, "OVERLAY")
    faction:SetSize(20, 20)
    faction:SetPoint("CENTER", portrait, "BOTTOMLEFT", 4, 5)
    row.faction = faction
    local class = row:CreateTexture(nil, "OVERLAY")
    class:SetSize(19, 19)
    class:SetPoint("CENTER", portrait, "BOTTOMRIGHT", -4, 5)
    row.class = class
    local warn = row:CreateTexture(nil, "ARTWORK")
    warn:SetSize(28, 28)
    warn:SetPoint("RIGHT", -14, 0)
    row.warn = warn

    row.cols = {}
    local name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    UI.Font(name, "heading", "text")
    name:SetPoint("TOPLEFT", 74, -12)
    name:SetPoint("RIGHT", warn, "LEFT", -10, 0)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    row.cols.name = name
    local seen = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    UI.Font(seen, "body", "muted")
    seen:SetPoint("TOPLEFT", 74, -35)
    seen:SetWordWrap(false)
    seen:SetJustifyH("LEFT")
    row.cols.lastSeen = seen
    local kills = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    UI.Font(kills, "body", "muted")
    kills:SetPoint("LEFT", seen, "RIGHT", 0, 0)
    kills:SetJustifyH("LEFT")
    row.cols.kills = kills

    row:SetScript("OnClick", function(self)
        if filterMenu then filterMenu:Hide() end
        selectedKey = (selectedKey == self.key) and nil or self.key
        updateRows()
    end)
    row:SetScript("OnEnter", function(self)
        local e = self.key and ET:GetTracked(self.key)
        if not e then return end
        local desc = ET:DescriptionOf(self.key)
        if desc == "" then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(e.name, 1, 0.3, 0.3)
        GameTooltip:AddLine(ET.EscapeText(desc), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

-- The faction select: a parchment list under the button.
local function createFilter()
    filterBtn = CreateFrame("Button", "EnemyTrackerDashboardFilter", frame)
    filterBtn:SetSize(143, 40)
    filterBtn:SetPoint("TOPLEFT", 393, -90)
    UI.Plate(filterBtn, "select")
    local fl = filterBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    UI.Font(fl, "body", "label", true)
    fl:SetPoint("LEFT", 14, 0)
    fl:SetPoint("RIGHT", -38, 0)
    fl:SetJustifyH("LEFT")
    fl:SetWordWrap(false)
    filterBtn.label = fl
    local fh = filterBtn:CreateTexture(nil, "HIGHLIGHT")
    fh:SetColorTexture(0.72, 0.54, 0.25, 0.12)
    fh:SetPoint("TOPLEFT", 4, -4)
    fh:SetPoint("BOTTOMRIGHT", -4, 4)

    local OPT_H = 26
    filterMenu = CreateFrame("Frame", "EnemyTrackerDashboardFilterMenu", frame)
    filterMenu:SetSize(160, #FILTERS * OPT_H + 18)
    filterMenu:SetPoint("TOPLEFT", filterBtn, "BOTTOMLEFT", 0, -2)
    filterMenu:SetFrameLevel(filterBtn:GetFrameLevel() + 20)
    filterMenu:EnableMouse(true)
    UI.Parchment(filterMenu, "Card")
    filterMenu:Hide()
    filterMenu.options = {}
    for i, value in ipairs(FILTERS) do
        local o = CreateFrame("Button", "EnemyTrackerDashboardFilterOption" .. i, filterMenu)
        o:SetPoint("TOPLEFT", 8, -9 - (i - 1) * OPT_H)
        o:SetPoint("TOPRIGHT", -8, -9 - (i - 1) * OPT_H)
        o:SetHeight(OPT_H)
        local hl = o:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetTexture(UI.TEX.RowSelected)
        hl:SetAlpha(0.6)
        local mark = o:CreateTexture(nil, "ARTWORK")
        mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        mark:SetVertexColor(0.56, 0.09, 0.09)
        mark:SetSize(16, 16)
        mark:SetPoint("LEFT", 4, 0)
        o.mark = mark
        local t = o:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        UI.Font(t, "body", "text")
        t:SetPoint("LEFT", 26, 0)
        t:SetText(L["FILTER_" .. value:upper()])
        o:SetScript("OnClick", function()
            filter = value
            offset = 0
            filterMenu:Hide()
            refresh()
        end)
        filterMenu.options[i] = o
    end
    filterMenu:SetScript("OnShow", function(self)
        for i, o in ipairs(self.options) do o.mark:SetShown(FILTERS[i] == filter) end
    end)
    filterBtn:SetScript("OnClick", function() filterMenu:SetShown(not filterMenu:IsShown()) end)
end

-- An icon with a line of text beside it, on the page.
local function statLine(parent, icon, y)
    local ic = parent:CreateTexture(nil, "ARTWORK")
    ic:SetTexture(icon)
    ic:SetSize(24, 24)
    ic:SetPoint("TOPLEFT", 28, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    UI.Font(fs, 14, "text")
    fs:SetPoint("LEFT", ic, "RIGHT", 12, 0)
    fs:SetPoint("RIGHT", parent, "RIGHT", -24, 0)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs, ic
end

local function createPage()
    local p = CreateFrame("Frame", nil, frame)
    p:SetPoint("TOPLEFT", PAGE_X, -PAGE_Y)
    p:SetSize(PAGE_W, PAGE_H)
    UI.Parchment(p, "Page")
    page.frame = p

    local empty = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    UI.Font(empty, "body", "muted")
    empty:SetPoint("CENTER", 0, 20)
    empty:SetWidth(PAGE_W - 80)
    empty:SetText(L.SELECT_HINT)
    page.empty = empty

    local c = CreateFrame("Frame", nil, p)
    c:SetAllPoints()
    page.content = c

    local portrait = c:CreateTexture(nil, "ARTWORK")
    portrait:SetSize(90, 90)
    portrait:SetPoint("TOPLEFT", 22, -24)
    page.portrait = portrait
    local classIcon = c:CreateTexture(nil, "OVERLAY")
    classIcon:SetSize(26, 26)
    classIcon:SetPoint("CENTER", portrait, "BOTTOMRIGHT", -8, 9)
    page.classIcon = classIcon

    local TX = 126
    local name = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    UI.Font(name, 17, "text")
    name:SetPoint("TOPLEFT", TX, -30)
    name:SetPoint("RIGHT", c, "RIGHT", -24, 0)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    page.name = name
    local fi = c:CreateTexture(nil, "ARTWORK")
    fi:SetSize(24, 24)
    fi:SetPoint("TOPLEFT", TX - 2, -54)
    page.factionIcon = fi
    local faction = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    UI.Font(faction, 14, "accent")
    faction:SetPoint("LEFT", fi, "RIGHT", 8, 0)
    faction:SetPoint("RIGHT", c, "RIGHT", -24, 0)
    faction:SetJustifyH("LEFT")
    faction:SetWordWrap(false)
    page.faction = faction
    local looks = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    UI.Font(looks, "small", "muted")
    looks:SetPoint("TOPLEFT", TX, -84)
    looks:SetPoint("RIGHT", c, "RIGHT", -24, 0)
    looks:SetJustifyH("LEFT")
    looks:SetWordWrap(false)
    page.looks = looks
    local guild = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    UI.Font(guild, "small", "ok")
    guild:SetPoint("TOPLEFT", TX, -100)
    guild:SetPoint("RIGHT", c, "RIGHT", -24, 0)
    guild:SetJustifyH("LEFT")
    guild:SetWordWrap(false)
    page.guild = guild

    local div = UI.SealDivider(c, PAGE_W - 60)
    div:SetPoint("TOP", 0, -124)

    page.kills, page.killsIcon = statLine(c, UI.TEX.IconKills, -160)
    page.deaths, page.deathsIcon = statLine(c, UI.TEX.IconDeaths, -192)
    page.seen = statLine(c, UI.TEX.IconSeen, -224)
    local own = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    UI.Font(own, "small", "muted")
    own:SetPoint("TOPLEFT", 30, -164)
    own:SetPoint("RIGHT", c, "RIGHT", -24, 0)
    own:SetJustifyH("LEFT")
    own:SetText(L.OWN_FACTION)
    page.ownNote = own
    local origin = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    UI.Font(origin, "small", "muted")
    origin:SetPoint("TOPLEFT", 64, -248)
    origin:SetPoint("RIGHT", c, "RIGHT", -24, 0)
    origin:SetJustifyH("LEFT")
    origin:SetWordWrap(false)
    page.origin = origin

    -- The note: a writing area at the bottom of the page, saved with Enter
    -- or the button.
    local notes = statLine(c, UI.TEX.IconNotes, -274)
    notes:SetText(L.DESCRIPTION)
    descSave = UI.Button(c, L.BTN_SAVE, 112)
    descSave:SetHeight(28)
    descSave:SetPoint("TOPRIGHT", -24, -272)
    descBox = UI.InkBox(p, PAGE_W - 52, 92, "EnemyTrackerDashboardDescription", L.PH_DESCRIPTION)
    descBox:SetMaxLetters(ET.DESCRIPTION_MAX)
    descBox:SetPoint("TOPLEFT", 26, -308)
    -- Descriptions reach the whole group; keep them about play.
    local hint = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    UI.Font(hint, "tiny", "muted")
    hint:SetPoint("TOPLEFT", descBox, "BOTTOMLEFT", 2, -6)
    hint:SetWidth(PAGE_W - 56)
    hint:SetJustifyH("LEFT")
    hint:SetText(L.DESC_HINT)
    frame.descHint = hint
    local function saveDescription()
        local e = descKey and ET.db.enemies[descKey]
        if e and ET:SetDescription(e.name, descBox:GetText()) then
            descBox:SetText(e.description) -- as stored (trimmed)
        end
        descBox:ClearFocus()
    end
    descSave:SetScript("OnClick", saveDescription)
    descBox:SetScript("OnEnterPressed", saveDescription)
    descBox:SetScript("OnEscapePressed", function(self)
        local e = descKey and ET.db.enemies[descKey]
        self:SetText(e and e.description or "")
        self:ClearFocus()
    end)
end

-- The leather band at the bottom: the list's buttons centred under the
-- list, the selected player's under the page, all in the band's middle.
local function createFooter()
    local y = -(FOOTER_TOP + math.floor((FOOTER_BOTTOM - FOOTER_TOP - BTN_H) / 2))
    local ADD_W, BOX_W, SET_W, GAP = 176, 150, 150, 10
    local left = LIST_X + math.floor((LIST_W - (ADD_W + 6 + BOX_W + GAP + SET_W)) / 2)

    local addBtn = UI.Button(frame, L.BTN_ADD_ENEMY, ADD_W, "EnemyTrackerDashboardAdd", "primary", UI.TEX.IconPlus)
    addBtn:SetHeight(BTN_H)
    addBtn:SetPoint("TOPLEFT", left, y)
    addBox = UI.EditBox(frame, BOX_W, "EnemyTrackerDashboardAddBox", L.PH_NAME)
    addBox:SetHeight(BTN_H)
    addBox:SetPoint("LEFT", addBtn, "RIGHT", 6, 0)
    local function doAdd()
        local text = ET.Trim(addBox:GetText() or "")
        if text ~= "" then
            if ET:AddEnemyManual(text) then addBox:SetText("") end
        else
            ET:AddTarget()
        end
        addBox:ClearFocus()
    end
    addBtn:SetScript("OnClick", doAdd)
    addBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L.ADD_TIP, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    addBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    addBox:SetScript("OnEnterPressed", doAdd)
    addBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    local settingsBtn = UI.Button(frame, L.BTN_SETTINGS, SET_W, nil, nil, UI.TEX.IconGear)
    settingsBtn:SetHeight(BTN_H)
    settingsBtn:SetPoint("LEFT", addBox, "RIGHT", GAP, 0)
    settingsBtn:SetScript("OnClick", function() ET:OpenOptions() end)

    local ACT_W = 150
    local right = PAGE_X + math.floor((PAGE_W - (ACT_W * 2 + GAP)) / 2)
    clearBtn = UI.Button(frame, L.BTN_CLEAR, ACT_W)
    clearBtn:SetHeight(BTN_H)
    clearBtn:SetPoint("TOPLEFT", right, y)
    clearBtn:SetScript("OnClick", function()
        local e = selectedKey and ET.db.enemies[selectedKey]
        if e then ET:ConfirmClear(e.name) end
    end)
    removeBtn = UI.Button(frame, L.BTN_REMOVE, ACT_W, nil, "danger")
    removeBtn:SetHeight(BTN_H)
    removeBtn:SetPoint("LEFT", clearBtn, "RIGHT", GAP, 0)
    removeBtn:SetScript("OnClick", function()
        local e = selectedKey and ET.db.enemies[selectedKey]
        if e then ET:ConfirmRemove(e.name) return end
        local v = selectedKey and ET.sharedView[selectedKey]
        if v and ET:AddEnemy(v.name) then ET.db.enemies[selectedKey].faction = v.faction end
    end)
end

local function create()
    frame = UI.Window("EnemyTrackerDashboard", W, H, "Know Your Enemy")
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        ET.SavePosition(self, ET.db.positions.dashboard)
    end)

    -- Header, on the leather: scanning and the groups window.
    local groupsBtn = UI.Button(frame, L.BTN_GROUPS, 110)
    groupsBtn:SetHeight(30)
    groupsBtn:SetPoint("TOPRIGHT", -58, -31)
    groupsBtn:SetScript("OnClick", function() ET:ToggleGroupsPanel() end)
    frame.groupsBtn = groupsBtn
    scanCheck = UI.Check(frame, L.SCANNING, nil, true)
    scanCheck:SetPoint("RIGHT", groupsBtn, "LEFT", -18 - (scanCheck.label:GetStringWidth() + 8), 0)
    scanCheck:SetScript("OnClick", function(self) ET:SetScanning(self:GetChecked()) end)

    -- Search and the faction select.
    searchBox = UI.EditBox(frame, 335, "EnemyTrackerDashboardSearch", L.SEARCH, true)
    searchBox:SetHeight(40)
    searchBox:SetPoint("TOPLEFT", 44, -90)
    searchBox:SetScript("OnTextChanged", function() offset = 0; refresh() end)
    searchBox:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    createFilter()

    -- The list on parchment.
    local list = CreateFrame("Frame", nil, frame)
    list:SetPoint("TOPLEFT", LIST_X, -LIST_Y)
    list:SetSize(LIST_W, LIST_H)
    UI.Parchment(list, "ListPanel")
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        offset = math.max(0, math.min(offset - delta, math.max(0, #data - VISIBLE_ROWS)))
        updateRows()
    end)
    rows = {}
    for i = 1, VISIBLE_ROWS do rows[i] = createRow(list, i) end
    slider = UI.Scrollbar(list)
    slider:SetPoint("TOPRIGHT", -14, -16)
    slider:SetHeight(ROW_H * VISIBLE_ROWS - 8)
    slider:SetScript("OnValueChanged", function(_, value)
        value = math.floor(value + 0.5)
        if value ~= offset then offset = value; updateRows() end
    end)
    countText = list:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    UI.Font(countText, "body", "text")
    countText:SetPoint("BOTTOM", 0, 26)

    createPage()
    createFooter()

    frame:SetScript("OnShow", refresh)
    frame:SetScript("OnHide", function() filterMenu:Hide() end)
    ET.RestorePosition(frame, ET.db.positions.dashboard, "CENTER", 0, 0)
end

function ET:ToggleDashboard()
    if not UI.IsLedger() then return ET.FlatDashboard.Toggle() end
    if not frame then create() end
    frame:SetShown(not frame:IsShown())
end

function ET:ShowDashboard()
    if not UI.IsLedger() then return ET.FlatDashboard.Show() end
    if not frame then create() end
    frame:Show()
end

ET:On("DB_READY", function()
    ET.db.positions.dashboard = ET.db.positions.dashboard or {}
end)
ET:On("BLACKLIST_CHANGED", refresh)
ET:On("NEARBY_CHANGED", refresh)
ET:On("LOOKS_CHANGED", refresh)
ET:On("SHARED_CHANGED", refresh)
ET:On("GROUPS_CHANGED", refresh)
ET:On("SETTINGS_CHANGED", refresh)
ET:On("POSITIONS_RESET", function()
    ET.db.positions.dashboard = {}
    if frame then ET.RestorePosition(frame, ET.db.positions.dashboard, "CENTER", 0, 0) end
end)
