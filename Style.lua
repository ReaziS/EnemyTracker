-- Enemy Tracker: visual style shared by every window.
--
-- Two themes, picked once per session from the "old interface" option (a
-- switch costs a reload, as windows are built once):
--  * "ledger" (default): a leather-bound book. Windows are leather with a
--    parchment page, a wax seal by the title and a gold ornament under the
--    header; text is dark ink. Textures are ours (Media/, built from art/ by
--    tools/make_textures.ps1).
--  * "flat" (the old interface): flat dark surfaces, 1-pixel borders, one red
--    accent, from a plain white texture only. To be dropped one day.
-- Every window reads its colours from UI.C at build time, so the palette is
-- switched in place before the first window is built (on DB_READY).
local _, ET = ...

local UI = {}
ET.UI = UI

local WHITE = "Interface\\Buttons\\WHITE8X8"
local MEDIA = "Interface\\AddOns\\EnemyTracker\\Media\\"
UI.TEX = {
    leather = MEDIA .. "Leather",
    parchment = MEDIA .. "Parchment",
    seal = MEDIA .. "Seal",
    ornament = MEDIA .. "Ornament",
}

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
        title     = { 0.93, 0.93, 0.95 },   -- window title (on the header)
        light     = { 0.45, 0.67, 0.88 },   -- "shared" on a dark game tooltip
    },
    ledger = {
        bg        = { 0.87, 0.78, 0.60, 0.97 },  -- parchment, where a texture is not used
        surface   = { 0.42, 0.28, 0.14, 0.13 },
        hover     = { 0.42, 0.28, 0.14, 0.25 },
        border    = { 0.45, 0.31, 0.16, 0.80 },
        text      = { 0.20, 0.12, 0.06 },        -- ink
        muted     = { 0.44, 0.33, 0.21 },
        accent    = { 0.62, 0.09, 0.07 },        -- wax red
        shared    = { 0.12, 0.29, 0.54 },
        ok        = { 0.14, 0.42, 0.13 },
        warn      = { 0.62, 0.36, 0.03 },
        title     = { 0.94, 0.82, 0.55 },        -- gold, on leather
        light     = { 0.45, 0.67, 0.88 },
    },
}

local C = {}
for k, v in pairs(PALETTES.ledger) do C[k] = { unpack(v) } end
UI.C = C

local theme = "ledger"
function UI.Theme() return theme end
local function ledger() return theme == "ledger" end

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

local FLAT = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 }

local function paint(f, bg, border)
    if not f.SetBackdrop then return end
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
    if ledger() and fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0) end -- ink has no shadow
    return fs
end

-- 1-pixel horizontal line from x1 to the right edge minus x2, at y.
function UI.Divider(parent, y, x1, x2)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetColorTexture(C.border[1], C.border[2], C.border[3], 1)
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

-- A texture filling f (inset by `inset`), tiled when `tile` is its size.
local function fill(f, path, layer, sub, inset, tile)
    local t = f:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -7)
    inset = inset or 0
    t:SetPoint("TOPLEFT", inset, -inset)
    t:SetPoint("BOTTOMRIGHT", -inset, inset)
    if tile then
        t:SetTexture(path, "REPEAT", "REPEAT")
        local function retile()
            local w, h = f:GetSize()
            t:SetTexCoord(0, math.max(1, (w or tile) / tile), 0, math.max(1, (h or tile) / tile))
        end
        retile()
        if f.HookScript then f:HookScript("OnSizeChanged", retile) end
    else
        t:SetTexture(path)
    end
    return t
end

-- A plain panel (the counter, its list): parchment on the ledger theme, the
-- flat background otherwise. Its border stays the backdrop's.
function UI.Panel(f)
    paint(f, C.bg, C.border)
    if ledger() then f.etPage = fill(f, UI.TEX.parchment, "BACKGROUND", -7, 1) end
    return f
end

-------------------------------------------------------------------------------
-- Buttons. kind: nil (default), "primary" (accent fill), "danger" (accent
-- text), "ghost" (no background until hovered).
-------------------------------------------------------------------------------
local KINDS = {}

local function buildKinds()
    wipe(KINDS)
    if ledger() then
        local gold, parch = { 0.66, 0.50, 0.26, 1 }, { 0.96, 0.88, 0.70 }
        KINDS.default = { bg = { 0.28, 0.17, 0.09, 0.95 }, hover = { 0.38, 0.24, 0.12, 1 }, border = gold, text = parch }
        KINDS.primary = { bg = { 0.50, 0.07, 0.05, 1 }, hover = { 0.66, 0.10, 0.07, 1 },
                          border = { 0.80, 0.34, 0.22, 1 }, text = { 1, 0.93, 0.84 } }
        KINDS.danger  = { bg = { 0.28, 0.17, 0.09, 0.95 }, hover = { 0.42, 0.12, 0.08, 1 },
                          border = { 0.62, 0.24, 0.16, 1 }, text = { 1, 0.64, 0.54 } }
        KINDS.ghost   = { bg = { 0, 0, 0, 0 }, hover = C.hover, border = { 0, 0, 0, 0 }, text = C.muted }
    else
        KINDS.default = { bg = C.surface, hover = C.hover, border = C.border, text = C.text }
        KINDS.primary = { bg = { C.accent[1] * 0.75, C.accent[2] * 0.75, C.accent[3] * 0.75, 1 },
                          hover = { C.accent[1], C.accent[2], C.accent[3], 1 },
                          border = { C.accent[1], C.accent[2], C.accent[3], 1 }, text = { 1, 1, 1 } }
        KINDS.danger  = { bg = C.surface, hover = { 0.24, 0.12, 0.13, 1 }, border = { 0.42, 0.20, 0.21, 1 }, text = C.accent }
        KINDS.ghost   = { bg = { 0, 0, 0, 0 }, hover = C.hover, border = { 0, 0, 0, 0 }, text = C.muted }
    end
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
    local k = b.etKind
    local enabled = b:IsEnabled()
    local bg = (b.etHover and enabled) and k.hover or k.bg
    paint(b, bg, k.border)
    local c = enabled and k.text or C.muted
    if b.etLabel then b.etLabel:SetTextColor(c[1], c[2], c[3]) end
    b:SetAlpha(enabled and 1 or 0.5)
end

function UI.Button(parent, text, w, name, kind)
    local b = UI.Frame("Button", name, parent)
    b:SetSize(w or 100, 24)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", 8, 0)
    fs:SetPoint("RIGHT", -8, 0)
    fs:SetJustifyH("CENTER")
    fs:SetWordWrap(false)
    b:SetFontString(fs)
    b.etLabel = fs
    b.etKind = KINDS[kind or "default"]
    b:SetText(text)
    b:HookScript("OnEnter", function(self) self.etHover = true restyle(self) end)
    b:HookScript("OnLeave", function(self) self.etHover = false restyle(self) end)
    for _, m in ipairs({ "SetEnabled", "Enable", "Disable" }) do
        hooksecurefunc(b, m, restyle)
    end
    restyle(b)
    return b
end

-- "×" close button for window and card corners. onLeather: on a window's
-- header, where the ledger theme writes in gold.
function UI.CloseButton(parent, onClick, onLeather)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(22, 22)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    fs:SetPoint("CENTER", 0, 1)
    fs:SetText("×")
    local idle = (onLeather and ledger()) and C.title or C.muted
    fs:SetTextColor(idle[1], idle[2], idle[3])
    b:SetScript("OnEnter", function() fs:SetTextColor(C.accent[1] * 1.4, C.accent[2] * 1.4, C.accent[3] * 1.4) end)
    b:SetScript("OnLeave", function() fs:SetTextColor(idle[1], idle[2], idle[3]) end)
    b:SetScript("OnClick", onClick or function() parent:Hide() end)
    return b
end

-------------------------------------------------------------------------------
-- Text input with a placeholder and an accent border while focused.
-------------------------------------------------------------------------------
function UI.EditBox(parent, w, name, placeholder)
    local e = UI.Frame("EditBox", name, parent)
    e:SetSize(w, 24)
    e:SetAutoFocus(false)
    e:SetFontObject("ChatFontNormal")
    e:SetTextInsets(8, 8, 0, 0)
    e:SetMaxLetters(48)
    -- On parchment: a lighter, paper-white field written in ink.
    local field = ledger() and { 1, 0.97, 0.88, 0.55 } or C.surface
    if ledger() and e.SetTextColor then e:SetTextColor(C.text[1], C.text[2], C.text[3]) end
    paint(e, field, C.border)
    local ph = e:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ph:SetPoint("LEFT", 9, 0)
    ph:SetPoint("RIGHT", -8, 0)
    ph:SetJustifyH("LEFT")
    ph:SetWordWrap(false)
    ph:SetText(placeholder or "")
    if ledger() then ph:SetTextColor(C.muted[1], C.muted[2], C.muted[3]) end
    e.placeholder = ph
    local function update()
        ph:SetShown((e:GetText() or "") == "" and not e:HasFocus())
    end
    e:HookScript("OnEditFocusGained", function(self)
        paint(self, field, C.accent)
        update()
    end)
    e:HookScript("OnEditFocusLost", function(self)
        paint(self, field, C.border)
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

-------------------------------------------------------------------------------
-- Square toggle with a label; a CheckButton, so GetChecked/OnClick work.
-------------------------------------------------------------------------------
function UI.Check(parent, label, name)
    local c = UI.Frame("CheckButton", name, parent)
    c:SetSize(16, 16)
    paint(c, C.surface, C.border)
    local mark = c:CreateTexture(nil, "ARTWORK")
    mark:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1)
    mark:SetPoint("TOPLEFT", 3, -3)
    mark:SetPoint("BOTTOMRIGHT", -3, 3)
    c:SetCheckedTexture(mark)
    local fs = UI.Text(c, "GameFontHighlightSmall", "text")
    fs:SetPoint("LEFT", c, "RIGHT", 8, 0)
    fs:SetText(label)
    c.label = fs
    c:SetHitRectInsets(0, -(fs:GetStringWidth() + 10), 0, 0) -- the label is clickable too
    return c
end

-------------------------------------------------------------------------------
-- Thin vertical scrollbar (a Slider with a flat thumb).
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
    if ledger() then track:SetColorTexture(0.30, 0.20, 0.10, 0.12) else track:SetColorTexture(1, 1, 1, 0.04) end
    local thumb = s:CreateTexture(nil, "OVERLAY")
    if ledger() then
        thumb:SetColorTexture(0.45, 0.31, 0.16, 0.9)
    else
        thumb:SetColorTexture(C.border[1] * 1.6, C.border[2] * 1.6, C.border[3] * 1.6, 1)
    end
    thumb:SetSize(6, 36)
    s:SetThumbTexture(thumb)
    return s
end

-------------------------------------------------------------------------------
-- Window: title + subtitle, close button, draggable by the header, closes
-- with Escape. Flat: a dark panel with an accent line on top. Ledger: a
-- leather cover with a parchment page below the header, a wax seal by the
-- title and a gold ornament where header and page meet.
-------------------------------------------------------------------------------
UI.HEADER_H = 44
local PAGE_INSET = 8

function UI.Window(name, w, h, title, subtitle)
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

    local titleX = 16
    if ledger() then
        paint(f, { 0.16, 0.10, 0.06, 1 }, { 0.55, 0.40, 0.20, 1 })
        f.etLeather = fill(f, UI.TEX.leather, "BACKGROUND", -7, 1, 256)
        local page = f:CreateTexture(nil, "BACKGROUND", nil, -6)
        page:SetTexture(UI.TEX.parchment)
        page:SetPoint("TOPLEFT", PAGE_INSET, -UI.HEADER_H)
        page:SetPoint("BOTTOMRIGHT", -PAGE_INSET, PAGE_INSET)
        f.etPage = page
        local seal = f:CreateTexture(nil, "ARTWORK")
        seal:SetTexture(UI.TEX.seal)
        seal:SetSize(52, 52)
        seal:SetPoint("TOPLEFT", -12, 12)
        f.etSeal = seal
        local orn = f:CreateTexture(nil, "ARTWORK")
        orn:SetTexture(UI.TEX.ornament)
        orn:SetSize(176, 44)
        orn:SetPoint("CENTER", f, "TOP", 0, -UI.HEADER_H)
        f.etOrnament = orn
        titleX = 46
    else
        paint(f, C.bg, C.border)
        local bar = f:CreateTexture(nil, "ARTWORK")
        bar:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1)
        bar:SetHeight(2)
        bar:SetPoint("TOPLEFT", 1, -1)
        bar:SetPoint("TOPRIGHT", -1, -1)
        UI.Divider(f, -UI.HEADER_H, 1, 1)
    end

    local t = UI.Text(f, "GameFontNormalLarge", "title")
    t:SetPoint("TOPLEFT", titleX, -14)
    t:SetText(title)
    if ledger() and t.SetShadowColor then t:SetShadowColor(0, 0, 0, 1) end -- gold on leather keeps its shadow
    f.title = t
    if subtitle then
        local s = UI.Text(f, "GameFontNormalSmall", ledger() and "title" or "muted")
        s:SetPoint("LEFT", t, "RIGHT", 10, -1)
        s:SetText(subtitle)
        if ledger() then s:SetAlpha(0.7) end
        f.subtitle = s
    end
    local close = UI.CloseButton(f, nil, true)
    close:SetPoint("TOPRIGHT", -8, -10)
    f.close = close
    return f
end

-------------------------------------------------------------------------------
-- Card: small floating panel (alerts, notes). Flat: an accent strip on the
-- left. Ledger: a parchment card with a wax seal on its corner.
-------------------------------------------------------------------------------
function UI.Card(f, accent)
    if ledger() then
        paint(f, C.bg, { 0.36, 0.23, 0.11, 1 })
        f.etPage = fill(f, UI.TEX.parchment, "BACKGROUND", -7, 1)
        local seal = f:CreateTexture(nil, "OVERLAY")
        seal:SetTexture(UI.TEX.seal)
        seal:SetSize(30, 30)
        seal:SetPoint("CENTER", f, "TOPLEFT", 2, -2)
        f.etSeal = seal
        return f
    end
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
end)
