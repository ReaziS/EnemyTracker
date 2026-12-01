-- Know Your Enemy: a mark over the nameplate of listed players, so they stand
-- out in a crowd. Players of the other faction get the red flag; players of
-- your own faction (who stay quiet with "enemies only") a grey one.
-- The mark is a plain texture frame on the client's nameplate: not secure,
-- so it can be shown and hidden in combat too. Nameplates the client keeps
-- from addons (instances) simply get none.
local _, ET = ...

local FLAG = "Interface\\AddOns\\EnemyTracker\\Media\\Flag"
local SIZE = 24
local RECHECK = 0.3            -- the unit's name may not be filled in yet

local marks = {}               -- nameplate frame -> mark frame
local marked = {}              -- unit token -> nameplate frame it marks

local function enabled() return ET.db and ET.db.settings.plateMarks end

local function plateOf(unit)
    if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return nil end
    local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
    if not ok or ET.IsSecret(plate) or type(plate) ~= "table" then return nil end
    return plate
end

local function unmark(unit)
    local plate = marked[unit]
    if plate and marks[plate] then marks[plate]:Hide() end
    marked[unit] = nil
end

local function mark(unit, quiet)
    local plate = plateOf(unit)
    if not plate then return unmark(unit) end
    if marked[unit] and marked[unit] ~= plate then unmark(unit) end
    local f = marks[plate]
    if not f then
        f = CreateFrame("Frame", nil, plate)
        f:SetSize(SIZE, SIZE)
        f:SetPoint("BOTTOM", plate, "TOP", 0, -4)
        if f.EnableMouse then f:EnableMouse(false) end
        f.tex = f:CreateTexture(nil, "OVERLAY")
        f.tex:SetAllPoints()
        f.tex:SetTexture(FLAG)
        marks[plate] = f
    end
    if f.tex.SetDesaturated then f.tex:SetDesaturated(quiet and true or false) end
    f.tex:SetAlpha(quiet and 0.7 or 1)
    f.quiet = quiet and true or false
    if plate.GetFrameLevel then f:SetFrameLevel((plate:GetFrameLevel() or 1) + 20) end
    f:Show()
    marked[unit] = plate
end

-- Marks or unmarks one nameplate unit.
function ET:UpdatePlate(unit)
    if not enabled() then return unmark(unit) end
    local name = ET.PlayerName(unit)
    local key = name and ET.NameKey(name)
    local entry = key and self:GetTracked(key)
    if entry then mark(unit, self:IsAlly(key)) else unmark(unit) end
end

function ET:UpdateAllPlates()
    for unit in pairs(marked) do unmark(unit) end
    if not (enabled() and C_NamePlate and C_NamePlate.GetNamePlates) then return end
    local ok, plates = pcall(C_NamePlate.GetNamePlates)
    if not ok or type(plates) ~= "table" then return end
    for _, p in ipairs(plates) do
        local unit = p.namePlateUnitToken
        if type(unit) == "string" then self:UpdatePlate(unit) end
    end
end

-- The mark frame over a unit's nameplate, if shown (for tests and debugging).
function ET:PlateMark(unit)
    local plate = marked[unit]
    local f = plate and marks[plate]
    return f and f:IsShown() and f or nil
end

ET:RegisterEvent("NAME_PLATE_UNIT_ADDED", function(_, unit)
    ET:UpdatePlate(unit)
    C_Timer.After(RECHECK, function() ET:UpdatePlate(unit) end)
end)
ET:RegisterEvent("NAME_PLATE_UNIT_REMOVED", function(_, unit) unmark(unit) end)

ET:On("BLACKLIST_CHANGED", function() ET:UpdateAllPlates() end)
ET:On("SHARED_CHANGED", function() ET:UpdateAllPlates() end)
ET:On("SETTINGS_CHANGED", function(what)
    if what == "plateMarks" or what == "alertMode" then ET:UpdateAllPlates() end
end)
