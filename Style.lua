-- Foe Ledger: visual style shared by every window.
--
-- Two themes, picked once per session from the "old interface" option (a
-- switch costs a reload, as windows are built once):
--  * "ledger" (default): a bounty hunter's journal. Windows are bound in dark
--    leather with a wax seal and a forged close button, pages are aged
--    parchment, buttons are leather (or red wax for the main and destructive
--    ones) in bronze frames. Every piece is its own texture in Media/, cut
--    from the art in art/ by tools/textures/build.lua, and is laid out with
--    the helpers below (9-slice panels, 3-slice buttons), so any window can
--    be built from them.
--  * "flat" (the old interface): flat dark surfaces, 1-pixel borders, one red
--    accent, from a plain white texture only. To be dropped one day.
-- Every window reads its colours from UI.C at build time, so the palette is
-- switched in place before the first window is built (on DB_READY).
local _, ET = ...

local UI = {}
ET.UI = UI

local WHITE = "Interface\\Buttons\\WHITE8X8"
local MEDIA = "Interface\\AddOns\\EnemyTracker\\Media\\"
UI.TEX = {}
for _, n in ipairs({ "Frame", "ListPanel", "Page", "Card", "RowSelected", "Search", "Input", "Dropdown",
    "ButtonRed", "ButtonDark", "SealDivider", "Seal", "Horde", "Alliance", "WarnActive", "Warn",
    "IconKills", "IconDeaths", "IconSeen", "IconNotes", "IconPlus", "IconGear", "Portraits", "Flag", "Icon",
    "ClassHunter", "ClassShaman", "ClassDruid", "ClassPaladin", "ClassRogue" }) do
    UI.TEX[n] = MEDIA .. n
end

local function rgb(hex, a)
    return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255,
        tonumber(hex:sub(5, 6), 16) / 255, a or 1 }
end

local PALETTES = {
    flat = {
        bg        = { 0.067, 0.071, 0.086, 0.96 },
        surface   = { 0.110, 0.118, 0.141, 1 },
        hover     = { 0.150, 0.160, 0.190, 1 },
        border    = { 0.210, 0.224, 0.260, 1 },
        text      = { 0.93, 0.93, 0.95 },
        muted     = { 0.56, 0.58, 0.64 },
        accent    = { 0.92, 0.33, 0.33 },
        shared    = { 0.45, 0.67, 0.88 },
        ok        = { 0.38, 0.82, 0.52 },
        warn      = { 1.00, 0.80, 0.30 },
        title     = { 0.93, 0.93, 0.95 },
        label     = { 0.93, 0.93, 0.95 },
        gold      = { 1.00, 0.82, 0.30 },
        horde     = { 0.92, 0.33, 0.33 },
        alliance  = { 0.45, 0.67, 0.88 },
    },
    -- The journal: ink on parchment, gold and light parchment on leather.
    ledger = {
        bg        = rgb("C99A5B"),           -- main parchment
        surface   = rgb("95643A", 0.22),     -- dark parchment, as a tint
        hover     = rgb("B88A3F", 0.22),
        border    = rgb("76502D"),           -- bronze
        text      = rgb("29170D"),           -- ink
        muted     = rgb("5A3B20"),           -- faded ink
        accent    = rgb("8E1717"),           -- wax red
        shared    = rgb("1D3A6B"),
        ok        = rgb("2F5A1A"),
        warn      = rgb("7A4A08"),
        title     = rgb("E2BD83"),           -- light parchment, on leather
        label     = rgb("EBCB92"),           -- button labels, on leather
        gold      = rgb("B88A3F"),
        horde     = rgb("8E1717"),
        alliance  = rgb("1D3A6B"),
    },
}

local C = {}
for k, v in pairs(PALETTES.ledger) do C[k] = { unpack(v) } end
UI.C = C

local theme = "ledger"
function UI.Theme() return theme end
local function ledger() return theme == "ledger" end
UI.IsLedger = ledger

local function hex(c)
    return string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
end

-- "|cffRRGGBB" for a palette colour, for inline text colouring.
function UI.Hex(name) return hex(C[name]) end
function UI.Color(name, text) return hex(C[name]) .. text .. "|r" end

-- A bright colour ("ffRRGGBB", e.g. a class colour) made readable on the
-- theme's page: darkened to ink strength on parchment, unchanged on flat.
function UI.Ink(colorStr)
    if not ledger() or type(colorStr) ~= "string" then return colorStr end
    local a, r, g, b = colorStr:match("^(%x%x)(%x%x)(%x%x)(%x%x)$")
    if not a then return colorStr end
    local function d(x) return string.format("%02x", math.floor(tonumber(x, 16) * 0.55)) end
    return a .. d(r) .. d(g) .. d(b)
end

-------------------------------------------------------------------------------
-- Fonts: the client's own font (it has every alphabet the locale needs), in
-- sizes that read well on parchment. Ink on parchment has no shadow; light
-- text on leather keeps one.
-------------------------------------------------------------------------------
local function fontFile()
    local f = GameFontNormal and GameFontNormal.GetFont and GameFontNormal:GetFont()
    return f or "Fonts\\FRIZQT__.TTF"
end

UI.SIZES = { title = 19, heading = 16, body = 13, small = 11, tiny = 10 }

function UI.Font(fs, size, color, onLeather)
    if fs.SetFont then fs:SetFont(fontFile(), UI.SIZES[size] or size or 13, "") end
    local c = C[color or "text"]
    fs:SetTextColor(c[1], c[2], c[3])
    if fs.SetShadowColor then
        if onLeather then
            fs:SetShadowColor(0, 0, 0, 1)
            if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
        else
            fs:SetShadowColor(0, 0, 0, 0)
        end
    end
    return fs
end

local FLAT = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 }

-- Flat fill and border. On a ledger-textured frame it does nothing: the
-- textures are the look.
local function paint(f, bg, border)
    if not f.SetBackdrop or f.etTextured then return end
    f:SetBackdrop(FLAT)
    f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
    f:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
end
UI.Paint = paint

-- CreateFrame with BackdropTemplate where the client needs it.
function UI.Frame(frameType, name, parent, template)
    local tpl = template
    if BackdropTemplateMixin then
        tpl = tpl and (tpl .. ",BackdropTemplate") or "BackdropTemplate"
    end
    return CreateFrame(frameType, name, parent, tpl)
end

function UI.Text(parent, font, color, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY", font or "GameFontHighlightSmall")
    local c = C[color or "text"]
    fs:SetTextColor(c[1], c[2], c[3])
    fs:SetJustifyH("LEFT")
    if ledger() then
        local size = (font == "GameFontNormalLarge" or font == "GameFontHighlightLarge") and "heading"
            or (font == "GameFontNormalSmall" or font == "GameFontDisableSmall") and "small" or "body"
        UI.Font(fs, size, color)
    end
    return fs
end

-------------------------------------------------------------------------------
-- Slicing: a texture laid over a frame as 9 pieces (corners keep their size,
-- edges and middle stretch) or 3 (left cap, middle, right cap).
--  tex  texture path;  tc = { l, r, t, b } insets as fractions of the texture;
--  px = { l, r, t, b } the same insets on screen.
-------------------------------------------------------------------------------
function UI.Slice9(f, tex, tc, px, layer, sub)
    local parts = {}
    local xs = { 0, tc[1], 1 - tc[2], 1 }
    local ys = { 0, tc[3], 1 - tc[4], 1 }
    for row = 1, 3 do
        for col = 1, 3 do
            local t = f:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -6)
            t:SetTexture(tex)
            t:SetTexCoord(xs[col], xs[col + 1], ys[row], ys[row + 1])
            -- Top-left and bottom-right corners of the piece, each from the
            -- nearest frame corner, so pieces follow the frame's size.
            local tlV, tlH = row == 3 and "BOTTOM" or "TOP", col == 3 and "RIGHT" or "LEFT"
            local tlX = col == 1 and 0 or (col == 2 and px[1] or -px[2])
            local tlY = row == 1 and 0 or (row == 2 and -px[3] or px[4])
            local brV, brH = row == 1 and "TOP" or "BOTTOM", col == 1 and "LEFT" or "RIGHT"
            local brX = col == 1 and px[1] or (col == 2 and -px[2] or 0)
            local brY = row == 1 and -px[3] or (row == 2 and px[4] or 0)
            t:SetPoint("TOPLEFT", f, tlV .. tlH, tlX, tlY)
            t:SetPoint("BOTTOMRIGHT", f, brV .. brH, brX, brY)
            parts[#parts + 1] = t
        end
    end
    return parts
end

function UI.Slice3(f, tex, capL, capR, pxL, pxR, layer, sub)
    local parts = {}
    local l = f:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -6)
    l:SetTexture(tex); l:SetTexCoord(0, capL, 0, 1)
    l:SetPoint("TOPLEFT"); l:SetPoint("BOTTOMLEFT"); l:SetWidth(pxL)
    local r = f:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -6)
    r:SetTexture(tex); r:SetTexCoord(1 - capR, 1, 0, 1)
    r:SetPoint("TOPRIGHT"); r:SetPoint("BOTTOMRIGHT"); r:SetWidth(pxR)
    local m = f:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -6)
    m:SetTexture(tex); m:SetTexCoord(capL, 1 - capR, 0, 1)
    m:SetPoint("TOPLEFT", l, "TOPRIGHT"); m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT")
    parts[1], parts[2], parts[3] = l, m, r
    return parts
end

local function eachPart(parts, fn) for _, t in ipairs(parts) do fn(t) end end

-- Plates: bronze-rimmed controls cut at their rim. Caps are the parts that
-- must not stretch (the rim's corners, the magnifier, the select's arrow),
-- as fractions of the texture and in pixels on screen.
local PLATES = {
    red    = { tex = "ButtonRed",  l = 14 / 208, r = 14 / 208, pl = 11, pr = 11 },
    dark   = { tex = "ButtonDark", l = 14 / 169, r = 14 / 169, pl = 11, pr = 11 },
    search = { tex = "Search",     l = 60 / 418, r = 14 / 418, pl = 48, pr = 11 },
    input  = { tex = "Input",      l = 14 / 418, r = 14 / 418, pl = 11, pr = 11 },
    select = { tex = "Dropdown",   l = 14 / 174, r = 46 / 174, pl = 11, pr = 37 },
}
UI.PLATES = PLATES

function UI.Plate(f, kind, layer, sub)
    local p = PLATES[kind]
    return UI.Slice3(f, UI.TEX[p.tex], p.l, p.r, p.pl, p.pr, layer or "BACKGROUND", sub or -5)
end

-- The textures' slices (fractions of the texture, and their size on screen).
local SLICE = {
    Frame     = { tc = { 186 / 1088, 72 / 1088, 104 / 716, 92 / 716 }, px = { 149, 58, 83, 74 } },
    ListPanel = { tc = { 26 / 636, 26 / 636, 26 / 470, 26 / 470 }, px = { 20, 20, 20, 20 } },
    Page      = { tc = { 30 / 376, 30 / 376, 30 / 556, 30 / 556 }, px = { 24, 24, 24, 24 } },
    Card      = { tc = { 20 / 312, 20 / 312, 20 / 152, 20 / 152 }, px = { 16, 16, 16, 16 } },
}
UI.FRAME_INSETS = SLICE.Frame.px

-------------------------------------------------------------------------------
-- Material surfaces
-------------------------------------------------------------------------------
-- Parchment panel with burnt edges (lists, the counter).
function UI.Parchment(f, kind)
    local s = SLICE[kind or "ListPanel"]
    f.etTextured = true
    f.etParts = UI.Slice9(f, UI.TEX[kind or "ListPanel"], s.tc, s.px, "BACKGROUND", -7)
    return f
end

-- A plain panel: parchment on the ledger theme, the flat background otherwise.
function UI.Panel(f)
    if ledger() then return UI.Parchment(f, "ListPanel") end
    paint(f, C.bg, C.border)
    return f
end

-- A wax seal with the skull.
function UI.Seal(parent, size, layer)
    local t = parent:CreateTexture(nil, layer or "OVERLAY")
    t:SetTexture(UI.TEX.Seal)
    t:SetSize(size, size)
    return t
end

-- A red line with a small seal in its middle, between sections.
function UI.SealDivider(parent, width, layer)
    local t = parent:CreateTexture(nil, layer or "ARTWORK")
    t:SetTexture(UI.TEX.SealDivider)
    t:SetSize(width, width * 64 / 512 * 0.95)
    return t
end

-- 1-pixel horizontal line from x1 to the right edge minus x2, at y.
function UI.Divider(parent, y, x1, x2)
    local t = parent:CreateTexture(nil, "ARTWORK")
    local c = ledger() and rgb("95643A", 0.7) or C.border
    t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
    t:SetHeight(1)
    t:SetPoint("TOPLEFT", x1 or 0, y)
    t:SetPoint("TOPRIGHT", -(x2 or 0), y)
    return t
end

-- Small muted caption above a section.
function UI.Section(parent, text)
    local fs = UI.Text(parent, "GameFontNormalSmall", "muted")
    fs:SetText(text)
    return fs
end

-------------------------------------------------------------------------------
-- Heraldry: faction emblems and race portraits.
-------------------------------------------------------------------------------
-- Sets `tex` to the faction's emblem; returns false for an unknown faction.
function UI.SetFactionIcon(tex, faction)
    if faction == "Horde" or faction == "Alliance" then
        tex:SetTexture(UI.TEX[faction])
        tex:SetTexCoord(0, 1, 0, 1)
        return true
    end
    tex:SetTexture(UI.TEX.Seal)
    tex:SetTexCoord(0, 1, 0, 1)
    return false
end

-- Cells of Media/Portraits (8 x 3 grid of 128 px in a 1024 x 512 texture).
local PORTRAIT = {
    Human = 0, KulTiran = 0,
    Dwarf = 1, DarkIronDwarf = 1, EarthenDwarf = 1,
    NightElf = 2,
    Gnome = 3, Mechagnome = 3,
    HighmountainTauren = 4,
    Worgen = 5,
    Orc = 6, MagharOrc = 6,
    Tauren = 7,
    Troll = 8, ZandalariTroll = 8,
    Scourge = 9, Undead = 9,
    BloodElf = 10,
    Goblin = 11,
    Pandaren = 12,
    VoidElf = 13, Nightborne = 13,
    Draenei = 14, LightforgedDraenei = 14,
    Dracthyr = 15,
}
local UNKNOWN_PORTRAIT = 16
UI.PORTRAITS = PORTRAIT

-- Sets `tex` to the race's portrait (the hooded stranger when unknown).
function UI.SetRacePortrait(tex, race)
    local cell = PORTRAIT[race or ""] or UNKNOWN_PORTRAIT
    local col, row = cell % 8, math.floor(cell / 8)
    tex:SetTexture(UI.TEX.Portraits)
    tex:SetTexCoord(col / 8, (col + 1) / 8, row / 4, (row + 1) / 4)
    return PORTRAIT[race or ""] ~= nil
end

-- Sets `tex` to the class's round icon from the game's own set (every class,
-- one painted style); returns false (and hides nothing) for an unknown class.
-- Classes with our own round medallion (Media/Class<Name>.tga); the others
-- use the game's class circles.
local CLASS_MEDALLION = { HUNTER = "Hunter", SHAMAN = "Shaman", DRUID = "Druid", PALADIN = "Paladin", ROGUE = "Rogue" }

function UI.SetClassIcon(tex, class)
    local own = class and CLASS_MEDALLION[class]
    if own then
        tex:SetTexture(UI.TEX["Class" .. own])
        tex:SetTexCoord(0, 1, 0, 1)
        return true
    end
    local coords = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    if not coords then return false end
    tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
    tex:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
    return true
end

-------------------------------------------------------------------------------
-- Buttons. kind: nil (default), "primary" (accent fill), "danger" (accent
-- text), "ghost" (no background until hovered). icon: an optional texture
-- path shown before the label (ledger only).
-- Ledger: leather in a bronze frame, or red wax for primary and danger;
-- gold glow on hover, darker when pressed, faded when disabled.
-------------------------------------------------------------------------------
local KINDS = {}

local function buildKinds()
    wipe(KINDS)
    KINDS.default = { bg = C.surface, hover = C.hover, border = C.border, text = C.text }
    KINDS.primary = { bg = { C.accent[1] * 0.75, C.accent[2] * 0.75, C.accent[3] * 0.75, 1 },
                      hover = { C.accent[1], C.accent[2], C.accent[3], 1 },
                      border = { C.accent[1], C.accent[2], C.accent[3], 1 }, text = { 1, 1, 1 } }
    KINDS.danger  = { bg = C.surface, hover = { 0.24, 0.12, 0.13, 1 }, border = { 0.42, 0.20, 0.21, 1 }, text = C.accent }
    KINDS.ghost   = { bg = { 0, 0, 0, 0 }, hover = C.hover, border = { 0, 0, 0, 0 }, text = C.muted }
end

-- Switches the theme ("ledger" or "flat"); call before any window is built.
function UI.ApplyTheme(name)
    theme = PALETTES[name] and name or "ledger"
    for k, v in pairs(PALETTES[theme]) do
        C[k] = C[k] or {}
        for i = 1, 4 do C[k][i] = v[i] end
    end
    buildKinds()
end
buildKinds()

local function restyle(b)
    local enabled = b:IsEnabled()
    if b.etParts then
        local shade = (not enabled) and 0.55 or (b.etDown and 0.72 or 1)
        eachPart(b.etParts, function(t)
            t:SetVertexColor(shade, shade, shade)
            if t.SetDesaturated then t:SetDesaturated(not enabled) end
        end)
        if b.etGlow then eachPart(b.etGlow, function(t) t:SetShown(enabled and b.etHover and not b.etDown) end) end
        local c = enabled and C.label or { 0.62, 0.55, 0.45 }
        if b.etLabel then b.etLabel:SetTextColor(c[1], c[2], c[3]) end
        if b.etIcon then b.etIcon:SetDesaturated(not enabled) end
        return
    end
    local k = b.etKind
    local bg = (b.etHover and enabled) and k.hover or k.bg
    paint(b, bg, k.border)
    local c = enabled and k.text or C.muted
    if b.etLabel then b.etLabel:SetTextColor(c[1], c[2], c[3]) end
    b:SetAlpha(enabled and 1 or 0.5)
end

function UI.Button(parent, text, w, name, kind, icon)
    local b = UI.Frame("Button", name, parent)
    local h = ledger() and 30 or 24
    b:SetSize(w or 100, h)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", 8, 0)
    fs:SetPoint("RIGHT", -8, 0)
    fs:SetJustifyH("CENTER")
    fs:SetWordWrap(false)
    b:SetFontString(fs)
    b.etLabel = fs
    b.etKind = KINDS[kind or "default"]
    if ledger() then
        local plate = (kind == "primary" or kind == "danger") and "red" or "dark"
        b.etTextured = true
        b.etParts = UI.Plate(b, plate)
        -- Hover: the same shape glowing gold over it.
        b.etGlow = UI.Plate(b, plate, "ARTWORK", 1)
        eachPart(b.etGlow, function(t)
            t:SetBlendMode("ADD")
            t:SetVertexColor(0.72, 0.54, 0.25, 0.55)
            t:Hide()
        end)
        UI.Font(fs, "body", "label", true)
        if icon then
            -- Icon and label are centred together, with a gap between them.
            local ic = b:CreateTexture(nil, "OVERLAY")
            ic:SetTexture(icon)
            ic:SetSize(18, 18)
            b.etIcon = ic
            local function center(self)
                local tw = fs:GetStringWidth() or 0
                local total = 18 + 8 + tw
                ic:ClearAllPoints()
                ic:SetPoint("LEFT", self, "CENTER", -total / 2, 0)
                fs:ClearAllPoints()
                fs:SetPoint("LEFT", ic, "RIGHT", 8, 0)
                fs:SetWidth(tw + 2)
            end
            hooksecurefunc(b, "SetText", center)
            b:HookScript("OnSizeChanged", center)
        end
        b:HookScript("OnMouseDown", function(self) if self:IsEnabled() then self.etDown = true restyle(self) end end)
        b:HookScript("OnMouseUp", function(self) self.etDown = false restyle(self) end)
    end
    b:SetText(text)
    b:HookScript("OnEnter", function(self) self.etHover = true restyle(self) end)
    b:HookScript("OnLeave", function(self) self.etHover = false self.etDown = false restyle(self) end)
    for _, m in ipairs({ "SetEnabled", "Enable", "Disable" }) do
        hooksecurefunc(b, m, restyle)
    end
    restyle(b)
    return b
end

-- "×" close button for card corners. On a ledger window the frame's forged
-- close button is part of its texture, and UI.Window lays a hit area over it.
function UI.CloseButton(parent, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(22, 22)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    fs:SetPoint("CENTER", 0, 1)
    fs:SetText("×")
    local idle, hot = C.muted, C.accent
    if ledger() then UI.Font(fs, 18, "muted") end
    fs:SetTextColor(idle[1], idle[2], idle[3])
    b:SetScript("OnEnter", function() fs:SetTextColor(hot[1], hot[2], hot[3]) end)
    b:SetScript("OnLeave", function() fs:SetTextColor(idle[1], idle[2], idle[3]) end)
    b:SetScript("OnClick", onClick or function() parent:Hide() end)
    return b
end

-------------------------------------------------------------------------------
-- Text input with a placeholder. Ledger: a dark inset in a bronze frame
-- (with a magnifier for search), light text; flat: an accent border while
-- focused.
-------------------------------------------------------------------------------
function UI.EditBox(parent, w, name, placeholder, search)
    local e = UI.Frame("EditBox", name, parent)
    e:SetAutoFocus(false)
    e:SetFontObject("ChatFontNormal")
    e:SetMaxLetters(48)
    local ph = e:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ph:SetJustifyH("LEFT")
    ph:SetWordWrap(false)
    ph:SetText(placeholder or "")
    e.placeholder = ph
    if ledger() then
        e:SetSize(w, 30)
        e.etTextured = true
        -- Text starts clear of the magnifier (search) or the rim.
        local left = search and 46 or 14
        e.etParts = UI.Plate(e, search and "search" or "input")
        e:SetTextInsets(left, 12, 0, 0)
        if e.SetFont then e:SetFont(fontFile(), 13, "") end
        e:SetTextColor(C.label[1], C.label[2], C.label[3])
        UI.Font(ph, "body", "gold", true)
        ph:SetAlpha(0.8)
        ph:SetPoint("LEFT", left + 1, 0)
        ph:SetPoint("RIGHT", -10, 0)
    else
        e:SetSize(w, 24)
        e:SetTextInsets(8, 8, 0, 0)
        paint(e, C.surface, C.border)
        ph:SetPoint("LEFT", 9, 0)
        ph:SetPoint("RIGHT", -8, 0)
    end
    local function update()
        ph:SetShown((e:GetText() or "") == "" and not e:HasFocus())
    end
    e:HookScript("OnEditFocusGained", function(self)
        if self.etParts then eachPart(self.etParts, function(t) t:SetVertexColor(1.15, 1.05, 0.9) end)
        else paint(self, C.surface, C.accent) end
        update()
    end)
    e:HookScript("OnEditFocusLost", function(self)
        if self.etParts then eachPart(self.etParts, function(t) t:SetVertexColor(1, 1, 1) end)
        else paint(self, C.surface, C.border) end
        update()
    end)
    e:HookScript("OnTextChanged", update)
    hooksecurefunc(e, "SetText", update)
    for _, m in ipairs({ "SetEnabled", "Enable", "Disable" }) do
        hooksecurefunc(e, m, function(self) self:SetAlpha(self:IsEnabled() and 1 or 0.5) end)
    end
    update()
    return e
end

-- A text line written on parchment (descriptions): no box, an inked
-- underline; flat: the usual input.
function UI.InkLine(parent, w, name, placeholder)
    if not ledger() then return UI.EditBox(parent, w, name, placeholder) end
    local e = UI.Frame("EditBox", name, parent)
    e:SetAutoFocus(false)
    e:SetFontObject("ChatFontNormal")
    e:SetMaxLetters(48)
    e:SetSize(w, 22)
    e:SetTextInsets(2, 2, 0, 0)
    if e.SetFont then e:SetFont(fontFile(), 13, "") end
    e:SetTextColor(C.text[1], C.text[2], C.text[3])
    if e.SetShadowColor then e:SetShadowColor(0, 0, 0, 0) end
    local line = e:CreateTexture(nil, "BACKGROUND")
    line:SetColorTexture(0.46, 0.31, 0.18, 0.6)
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", 0, 1)
    line:SetPoint("BOTTOMRIGHT", 0, 1)
    local ph = e:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    UI.Font(ph, "body", "muted")
    ph:SetAlpha(0.75)
    ph:SetPoint("LEFT", 3, 0)
    ph:SetPoint("RIGHT", -2, 0)
    ph:SetJustifyH("LEFT")
    ph:SetWordWrap(false)
    ph:SetText(placeholder or "")
    e.placeholder = ph
    local function update() ph:SetShown((e:GetText() or "") == "" and not e:HasFocus()) end
    e:HookScript("OnEditFocusGained", function() line:SetColorTexture(0.56, 0.09, 0.09, 0.9); update() end)
    e:HookScript("OnEditFocusLost", function() line:SetColorTexture(0.46, 0.31, 0.18, 0.6); update() end)
    e:HookScript("OnTextChanged", update)
    hooksecurefunc(e, "SetText", update)
    for _, m in ipairs({ "SetEnabled", "Enable", "Disable" }) do
        hooksecurefunc(e, m, function(self) self:SetAlpha(self:IsEnabled() and 1 or 0.5) end)
    end
    update()
    return e
end

-- A writing area on parchment for longer text (descriptions): several lines
-- that wrap inside it, a slightly darker field with a bronze rim. Enter is
-- left to the caller (OnEnterPressed); line breaks are not kept.
-- Flat: the usual one-line input.
function UI.InkBox(parent, w, h, name, placeholder)
    if not ledger() then return UI.EditBox(parent, w, name, placeholder) end
    local e = UI.Frame("EditBox", name, parent)
    e:SetAutoFocus(false)
    e:SetMultiLine(true)
    e:SetFontObject("ChatFontNormal")
    e:SetMaxLetters(48)
    e:SetSize(w, h)
    e:SetTextInsets(8, 8, 7, 7)
    if e.SetFont then e:SetFont(fontFile(), 13, "") end
    e:SetTextColor(C.text[1], C.text[2], C.text[3])
    if e.SetShadowColor then e:SetShadowColor(0, 0, 0, 0) end
    e.etTextured = true
    local field = e:CreateTexture(nil, "BACKGROUND", nil, -2)
    field:SetAllPoints()
    field:SetColorTexture(0.35, 0.22, 0.10, 0.12)
    local rim = {}
    for k, pts in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
                           { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local t = e:CreateTexture(nil, "BORDER")
        t:SetColorTexture(0.46, 0.31, 0.18, 0.75)
        t:SetPoint(pts[1]); t:SetPoint(pts[2])
        if k <= 2 then t:SetHeight(1) else t:SetWidth(1) end
        rim[k] = t
    end
    local ph = e:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    UI.Font(ph, "body", "muted")
    ph:SetAlpha(0.75)
    ph:SetPoint("TOPLEFT", 9, -8)
    ph:SetPoint("RIGHT", -8, 0)
    ph:SetJustifyH("LEFT")
    ph:SetText(placeholder or "")
    e.placeholder = ph
    local function update() ph:SetShown((e:GetText() or "") == "" and not e:HasFocus()) end
    local function rimColor(r, g, b, a) for _, t in ipairs(rim) do t:SetColorTexture(r, g, b, a) end end
    e:HookScript("OnEditFocusGained", function() rimColor(0.56, 0.09, 0.09, 0.9); update() end)
    e:HookScript("OnEditFocusLost", function() rimColor(0.46, 0.31, 0.18, 0.75); update() end)
    e:HookScript("OnTextChanged", function(self, userInput)
        -- One paragraph: a typed line break becomes a space.
        local t = self:GetText() or ""
        if userInput and t:find("\n", 1, true) then self:SetText((t:gsub("\n", " "))) end
        update()
    end)
    hooksecurefunc(e, "SetText", update)
    for _, m in ipairs({ "SetEnabled", "Enable", "Disable" }) do
        hooksecurefunc(e, m, function(self) self:SetAlpha(self:IsEnabled() and 1 or 0.5) end)
    end
    update()
    return e
end

-------------------------------------------------------------------------------
-- Square toggle with a label; a CheckButton, so GetChecked/OnClick work.
-- onLeather: the label is written in gold (on a window's leather).
-------------------------------------------------------------------------------
function UI.Check(parent, label, name, onLeather)
    local c = UI.Frame("CheckButton", name, parent)
    c:SetSize(16, 16)
    local mark = c:CreateTexture(nil, "ARTWORK")
    if ledger() then
        c:SetSize(18, 18)
        c.etTextured = true
        c.etParts = UI.Slice3(c, UI.TEX.Input, 14 / 418, 14 / 418, 6, 6, "BACKGROUND", -5)
        mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        mark:SetVertexColor(0.95, 0.72, 0.30)
        mark:SetPoint("TOPLEFT", -3, 3)
        mark:SetPoint("BOTTOMRIGHT", 3, -3)
    else
        paint(c, C.surface, C.border)
        mark:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1)
        mark:SetPoint("TOPLEFT", 3, -3)
        mark:SetPoint("BOTTOMRIGHT", -3, 3)
    end
    c:SetCheckedTexture(mark)
    local fs = UI.Text(c, "GameFontHighlightSmall", "text")
    if ledger() then UI.Font(fs, "body", onLeather and "label" or "text", onLeather) end
    fs:SetPoint("LEFT", c, "RIGHT", 7, 0)
    fs:SetText(label)
    c.label = fs
    c:SetHitRectInsets(0, -(fs:GetStringWidth() + 10), 0, 0) -- the label is clickable too
    return c
end

-------------------------------------------------------------------------------
-- Thin vertical scrollbar (a Slider with a bronze thumb).
-------------------------------------------------------------------------------
function UI.Scrollbar(parent)
    local s = CreateFrame("Slider", nil, parent)
    s:SetOrientation("VERTICAL")
    s:EnableMouse(true)
    s:SetWidth(6)
    s:SetValueStep(1)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    local track = s:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    local thumb = s:CreateTexture(nil, "OVERLAY")
    if ledger() then
        track:SetColorTexture(0.29, 0.17, 0.08, 0.25)
        thumb:SetColorTexture(0.46, 0.31, 0.18, 1)
    else
        track:SetColorTexture(1, 1, 1, 0.04)
        thumb:SetColorTexture(C.border[1] * 1.6, C.border[2] * 1.6, C.border[3] * 1.6, 1)
    end
    thumb:SetSize(6, 36)
    s:SetThumbTexture(thumb)
    return s
end

-------------------------------------------------------------------------------
-- Window: title, close button, draggable, closes with Escape.
-- Ledger: bound in leather with the seal at the top left and a forged close
-- button at the top right (both part of the frame); the title is written in
-- light parchment on the leather header. opts.page = true lays a parchment
-- page over the inside (UI.WindowPage for its insets).
-- Flat: a dark panel with an accent line on top.
-------------------------------------------------------------------------------
UI.HEADER_H = 44   -- where content starts below the header (set per theme)
UI.FOOTER_H = 0    -- leather band at the bottom (ledger)

function UI.Window(name, w, h, title, subtitle, opts)
    opts = opts or {}
    local f = UI.Frame("Frame", name, UIParent)
    f:SetSize(w, h)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    tinsert(UISpecialFrames, name)

    if ledger() then
        f.etTextured = true
        local s = SLICE.Frame
        f.etParts = UI.Slice9(f, UI.TEX.Frame, s.tc, s.px, "BACKGROUND", -8)
        local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        UI.Font(t, "title", "title", true)
        t:SetPoint("LEFT", f, "TOPLEFT", 149, -46)
        t:SetJustifyH("LEFT")
        t:SetText(title)
        f.title = t
        if subtitle then
            local st = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            UI.Font(st, "small", "gold", true)
            st:SetPoint("LEFT", t, "RIGHT", 10, -1)
            st:SetText(subtitle)
            f.subtitle = st
        end
        -- The forged close button is drawn by the frame; this is its hit
        -- area, glowing when hovered.
        local close = CreateFrame("Button", nil, f)
        close:SetSize(32, 30)
        close:SetPoint("TOPRIGHT", -11, -30)
        local glow = close:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 0.55, 0.2, 0.18)
        glow:SetBlendMode("ADD")
        close:SetScript("OnClick", function() f:Hide() end)
        f.close = close
        if opts.page then
            local page = CreateFrame("Frame", nil, f)
            page:SetPoint("TOPLEFT", 26, -UI.HEADER_H + 4)
            page:SetPoint("BOTTOMRIGHT", -26, UI.FOOTER_H - 4)
            UI.Parchment(page, "Page")
            f.page = page
        end
        return f
    end

    paint(f, C.bg, C.border)
    local bar = f:CreateTexture(nil, "ARTWORK")
    bar:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1)
    bar:SetHeight(2)
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", -1, -1)
    UI.Divider(f, -UI.HEADER_H, 1, 1)
    local t = UI.Text(f, "GameFontNormalLarge", "text")
    t:SetPoint("TOPLEFT", 16, -14)
    t:SetText(title)
    f.title = t
    if subtitle then
        local s = UI.Text(f, "GameFontNormalSmall", "muted")
        s:SetPoint("LEFT", t, "RIGHT", 10, -1)
        s:SetText(subtitle)
        f.subtitle = s
    end
    local close = UI.CloseButton(f)
    close:SetPoint("TOPRIGHT", -8, -10)
    f.close = close
    return f
end

-------------------------------------------------------------------------------
-- Card: small floating panel (alerts, notes). Ledger: a parchment notice
-- with burnt edges; flat: an accent strip on the left.
-------------------------------------------------------------------------------
function UI.Card(f, accent)
    if ledger() then return UI.Parchment(f, "Card") end
    paint(f, { 0.067, 0.071, 0.086, 0.94 }, C.border)
    local strip = f:CreateTexture(nil, "ARTWORK")
    local c = accent or C.accent
    strip:SetColorTexture(c[1], c[2], c[3], 1)
    strip:SetWidth(3)
    strip:SetPoint("TOPLEFT", 1, -1)
    strip:SetPoint("BOTTOMLEFT", 1, 1)
    f.strip = strip
    return f
end

-- The theme follows the "old interface" option, read once when the saved
-- settings are loaded, before any window is built.
ET:On("DB_READY", function()
    UI.ApplyTheme(ET.db.settings.oldInterface and "flat" or "ledger")
    UI.HEADER_H = ledger() and 92 or 44
    UI.FOOTER_H = ledger() and 74 or 0
end)
