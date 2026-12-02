-- Cuts the ledger UI out of the art in art/ into Media/*.tga:
--   mockup.png     the window, panels, buttons, row highlight, icons
--   portraits.png  the race portraits (one atlas)
--   leather.jpg, parchment.jpg  material to fill what the mockup's text covered
--   seal.jpg       the wax seal
-- Run tools/textures/make.ps1; it dumps the pictures to raw pixels and calls
--   luajit build.lua <dir with the raw dumps> <Media dir>
-- Coordinates are pixels of art/mockup.png (1672 x 941).
local kit, out = arg[1], arg[2]
package.path = (arg[0]:match("^(.*)[/\\]") or ".") .. "/?.lua;" .. package.path
local I = require("img")
local m = I.load(kit .. "/mock.raw")
local leather = I.load(kit .. "/leather.raw")
local parch = I.load(kit .. "/parch.raw")

local function smooth(t) if t <= 0 then return 0 elseif t >= 1 then return 1 end return t * t * (3 - 2 * t) end
local function clamp(v) return v < 0 and 0 or (v > 1 and 1 or v) end

-- Mean and spread of a rect.
local function meanStd(im, x, y, w, h)
    local s, q, n = { 0, 0, 0 }, { 0, 0, 0 }, 0
    for j = y, y + h - 1 do for i = x, x + w - 1 do
        local c = { im:get(i, j) }
        for k = 1, 3 do s[k] = s[k] + c[k]; q[k] = q[k] + c[k] * c[k] end
        n = n + 1
    end end
    local mu, sd = {}, {}
    for k = 1, 3 do mu[k] = s[k] / n; sd[k] = math.sqrt(math.max(0, q[k] / n - mu[k] ^ 2)) end
    return mu, sd
end

-- A w x h piece of `src` (rect sx, sy, sw, sh) recoloured to the mean and
-- spread measured on the mockup.
local function matched(src, sx, sy, sw, sh, w, h, mu, sd)
    local piece = src:resize(w, h, sx, sy, sw, sh)
    local pm, ps = meanStd(piece, 0, 0, w, h)
    return piece:map(function(_, _, r, g, b, a)
        local c = { r, g, b }
        for k = 1, 3 do c[k] = clamp(mu[k] + (c[k] - pm[k]) * (sd[k] / math.max(ps[k], 1e-3))) end
        return c[1], c[2], c[3], a
    end)
end

-- Covers rect (x, y, w, h) of `im` with `piece`, feathered `f` px.
local function cover(im, piece, x, y, f)
    im:paste(piece, x, y, I.feather(piece.w, piece.h, f))
end

-- Mirror-tiles the rect (sx, sy, sw, sh) of im into (x, y, w, h): erases
-- text with the surrounding texture.
local function mirrorFill(im, x, y, w, h, sx, sy, sw, sh, f)
    local src = im:crop(sx, sy, sw, sh)
    local piece = I.new(w, h)
    for j = 0, h - 1 do for i = 0, w - 1 do
        local k = i % (2 * sw); if k >= sw then k = 2 * sw - 1 - k end
        local l = j % (2 * sh); if l >= sh then l = 2 * sh - 1 - l end
        piece:set(i, j, src:get(k, l))
    end end
    cover(im, piece, x, y, f or 4)
end

-- Fills (x, y, w, h) row by row with the mean colour of columns
-- [cx0, cx1] of the same rows (a button's vertical gradient).
local function rowFill(im, x, y, w, h, cols, f)
    local piece = I.new(w, h)
    for j = 0, h - 1 do
        local r, g, b, n = 0, 0, 0, 0
        for _, c in ipairs(cols) do
            for i = c[1], c[2] do local R, G, B = im:get(i, y + j); r, g, b, n = r + R, g + G, b + B, n + 1 end
        end
        for i = 0, w - 1 do piece:set(i, j, r / n, g / n, b / n, 1) end
    end
    cover(im, piece, x, y, f or 3)
end

-- Alpha by distance from a background colour; colour un-blended from it.
local function keyOut(im, bg, t0, t1)
    return im:map(function(_, _, r, g, b, a)
        local d = math.max(math.abs(r - bg[1]), math.abs(g - bg[2]), math.abs(b - bg[3]))
        local k = smooth((d - t0) / (t1 - t0))
        if k <= 0 then return 0, 0, 0, 0 end
        local c = { r, g, b }
        for i = 1, 3 do c[i] = clamp((c[i] - (1 - k) * bg[i]) / k) end
        return c[1], c[2], c[3], k * a
    end)
end

local function borderMean(im)
    local s, n = { 0, 0, 0 }, 0
    for i = 0, im.w - 1 do for _, j in ipairs({ 0, 1, im.h - 2, im.h - 1 }) do
        local c = { im:get(i, j) }; for k = 1, 3 do s[k] = s[k] + c[k] end; n = n + 1 end end
    for j = 0, im.h - 1 do for _, i in ipairs({ 0, 1, im.w - 2, im.w - 1 }) do
        local c = { im:get(i, j) }; for k = 1, 3 do s[k] = s[k] + c[k] end; n = n + 1 end end
    return { s[1] / n, s[2] / n, s[3] / n }
end

-- Trims to the opaque part and centres it in a size x size square.
local function fit(im, size, pad)
    pad = pad or 2
    local x0, y0, x1, y1 = im.w, im.h, -1, -1
    for j = 0, im.h - 1 do for i = 0, im.w - 1 do
        local _, _, _, a = im:get(i, j)
        if a > 0.08 then x0, y0, x1, y1 = math.min(x0, i), math.min(y0, j), math.max(x1, i), math.max(y1, j) end
    end end
    local w, h = x1 - x0 + 1, y1 - y0 + 1
    local s = (size - pad * 2) / math.max(w, h)
    local tw, th = math.max(1, math.floor(w * s + 0.5)), math.max(1, math.floor(h * s + 0.5))
    local o = I.new(size, size, 0, 0, 0, 0)
    o:paste(im:resize(tw, th, x0, y0, w, h), math.floor((size - tw) / 2), math.floor((size - th) / 2))
    return o
end

local function icon(name, x, y, w, h, t0, t1, bg)
    local c = m:crop(x, y, w, h)
    keyOut(c, bg or borderMean(c), t0 or 0.09, t1 or 0.22)
    fit(c, 64):saveTGA(out .. "/" .. name .. ".tga")
    print("icon", name)
end

-------------------------------------------------------------------------------
-- Colours measured on clean parts of the mockup.
-------------------------------------------------------------------------------
local leatherMu, leatherSd = meanStd(m, 400, 775, 175, 55)
local panelMu, panelSd = meanStd(m, 300, 692, 400, 40)
local pageMu, pageSd = meanStd(m, 830, 712, 290, 45)

-------------------------------------------------------------------------------
-- Frame: the window with its header, seal and close button; the inside is
-- plain leather (panels and buttons are drawn over it).
-------------------------------------------------------------------------------
do
    local FX, FY, FW, FH = 104, 136, 1088, 716
    local f = m:crop(FX, FY, FW, FH)
    -- Title text out: the plain header further right, moved over it.
    mirrorFill(f, 290 - FX, 174 - FY, 250, 54, 700 - FX, 174 - FY, 250, 54, 10)
    -- Inside: leather matched to the mockup's.
    local lw, lh = 1022, 600
    local soft = { leatherSd[1] * 0.8, leatherSd[2] * 0.8, leatherSd[3] * 0.8 }
    cover(f, matched(leather, 0, 0, 1024, 1024, lw, lh, leatherMu, soft), 148 - FX, 235 - FY, 5)
    -- Outside the frame (and the seal) transparent.
    f:map(function(i, j, r, g, b, a)
        local x, y = i + FX, j + FY
        local inside = 1
        local dx = math.min(x - 126, 1187 - x)
        local dy = math.min(y - 163, 847 - y)
        inside = clamp(math.min(dx, dy) / 1.5)
        local sd = math.sqrt((x - 221) ^ 2 + (y - 194) ^ 2)
        local seal = clamp((54 - sd) / 1.5)
        return r, g, b, math.max(inside, seal)
    end)
    f:resize(1024, 1024):saveTGA(out .. "/Frame.tga")
    print("Frame")
end

-------------------------------------------------------------------------------
-- List panel: burnt-edged parchment, rows taken out.
-------------------------------------------------------------------------------
do
    local X, Y, W, H = 147, 310, 636, 470
    local p = m:crop(X, Y, W, H)
    cover(p, matched(parch, 60, 60, 925, 477, 600, 448, panelMu, panelSd), 167 - X, 320 - Y, 8)
    -- The selected row's glow touches the top and side edges: replace them
    -- with the (flipped) bottom edge and the lower parts of the sides.
    local bottom = p:crop(0, 757 - Y, W, 16)
    local flipped = I.new(W, 16)
    for j = 0, 15 do for i = 0, W - 1 do flipped:set(i, j, bottom:get(i, 15 - j)) end end
    p:paste(flipped, 0, 315 - Y, I.feather(W, 16, 2))
    p:paste(p:crop(0, 600 - Y, 22, 95), 0, 318 - Y, I.feather(22, 95, 3))
    p:paste(p:crop(W - 22, 600 - Y, 22, 95), W - 22, 318 - Y, I.feather(22, 95, 3))
    -- Outside the parchment (the leather around it) transparent.
    p:map(function(i, j, r, g, b, a)
        local x, y = i + X, j + Y
        local d = math.min(x - 153, 777 - x, y - 315, 777 - y)
        return r, g, b, clamp(d / 2)
    end)
    p:resize(512, 512):saveTGA(out .. "/ListPanel.tga")
    print("ListPanel")
end

-------------------------------------------------------------------------------
-- Detail page: torn-edged parchment, content taken out.
-------------------------------------------------------------------------------
do
    local X, Y, W, H = 790, 234, 376, 556
    local p = m:crop(X, Y, W, H)
    cover(p, matched(parch, 60, 60, 925, 477, 332, 512, pageMu, pageSd), 812 - X, 256 - Y, 10)
    p:map(function(i, j, r, g, b, a)
        local x, y = i + X, j + Y
        local d = math.min(x - 795, 1162 - x, y - 238, 785 - y)
        return r, g, b, clamp(d / 2)
    end)
    p:resize(512, 512):saveTGA(out .. "/Page.tga")
    print("Page")
end

-------------------------------------------------------------------------------
-- Card: the toast's parchment without its seal and text (alerts, notes).
-------------------------------------------------------------------------------
do
    local X, Y, W, H = 1290, 336, 312, 152
    local c = m:crop(X, Y, W, H)
    local mu, sd = meanStd(m, 1308, 395, 50, 75)
    cover(c, matched(parch, 60, 60, 925, 477, 282, 124, mu, sd), 1305 - X, 352 - Y, 9)
    mirrorFill(c, 1412 - X, 336 - Y, 86, 28, 1325 - X, 336 - Y, 80, 28, 4) -- the seal's foot
    c:map(function(i, j, r, g, b, a)
        local x, y = i + X, j + Y
        local d = math.min(x - 1294, 1598 - x, y - 340, 485 - y)
        return r, g, b, clamp(d / 2)
    end)
    c:resize(512, 256):saveTGA(out .. "/Card.tga")
    print("Card")
end

-------------------------------------------------------------------------------
-- Selected row: the gold glow box, text and icons taken out.
-------------------------------------------------------------------------------
do
    local X, Y, W, H = 157, 317, 618, 92
    local r = m:crop(X, Y, W, H)
    mirrorFill(r, 168 - X, 326 - Y, 540, 75, 425 - X, 326 - Y, 120, 75, 6)
    mirrorFill(r, 700 - X, 326 - Y, 66, 75, 600 - X, 326 - Y, 90, 75, 6)
    r:map(function(i, j, R, G, B, a)
        local x, y = i + X, j + Y
        local d = math.min(x - 159, 773 - x, y - 319, 407 - y)
        return R, G, B, clamp(d / 1.5)
    end)
    r:resize(512, 128):saveTGA(out .. "/RowSelected.tga")
    print("RowSelected")
end

-------------------------------------------------------------------------------
-- Controls are cut exactly at the outside of their bronze rim, and what is
-- outside the rim's corners (bevelled on buttons, rounded on fields) is made
-- transparent, so no background shows at their sides.
-------------------------------------------------------------------------------
local function rimMask(im, corner, kind)
    return im:map(function(i, j, r, g, b, a)
        local dx = math.min(i + 0.5, im.w - i - 0.5)
        local dy = math.min(j + 0.5, im.h - j - 0.5)
        local k = 1
        if dx < corner and dy < corner then
            if kind == "bevel" then
                k = clamp(dx + dy - corner + 0.5)
            else
                local d = math.sqrt((corner - dx) ^ 2 + (corner - dy) ^ 2)
                k = clamp(corner - d + 0.5)
            end
        end
        return r, g, b, a * k
    end)
end

-- Search box (magnifier kept), a plain input, the faction select (arrow kept).
do
    local X, Y, W, H = 160, 250, 418, 50
    local s = m:crop(X, Y, W, H)
    mirrorFill(s, 210 - X, 258 - Y, 150, 36, 400 - X, 258 - Y, 140, 36, 5)
    rimMask(s, 7, "round")
    s:resize(512, 64):saveTGA(out .. "/Search.tga")
    print("Search")
    mirrorFill(s, 168 - X, 258 - Y, 48, 36, 420 - X, 258 - Y, 48, 36, 4)
    rimMask(s, 7, "round")
    s:resize(512, 64):saveTGA(out .. "/Input.tga")
    print("Input")
    X, Y, W, H = 597, 251, 174, 48
    local d = m:crop(X, Y, W, H)
    cover(d, m:crop(380, 258, 130, 36):resize(124, 36), 606 - X, 258 - Y, 5)
    rimMask(d, 7, "round")
    d:resize(256, 64):saveTGA(out .. "/Dropdown.tga")
    print("Dropdown")
end

-- Buttons: red (primary, destructive) and dark leather, without label and icon.
do
    local X, Y, W, H = 183, 772, 208, 47
    local b = m:crop(X, Y, W, H)
    rowFill(b, 196 - X, 781 - Y, 183, 30, { { 198 - X, 214 - X }, { 364 - X, 376 - X } }, 3)
    rimMask(b, 8, "bevel")
    b:resize(256, 64):saveTGA(out .. "/ButtonRed.tga")
    print("ButtonRed")
    X, Y, W, H = 592, 773, 169, 46
    local d = m:crop(X, Y, W, H)
    rowFill(d, 603 - X, 780 - Y, 147, 34, { { 603 - X, 612 - X }, { 740 - X, 749 - X } }, 3)
    rimMask(d, 8, "bevel")
    d:resize(256, 64):saveTGA(out .. "/ButtonDark.tga")
    print("ButtonDark")
end

-------------------------------------------------------------------------------
-- Divider with a small seal (detail page, toast).
-------------------------------------------------------------------------------
do
    local c = m:crop(822, 412, 304, 44)
    keyOut(c, borderMean(c), 0.07, 0.2)
    c:resize(512, 64):saveTGA(out .. "/SealDivider.tga")
    print("SealDivider")
end

-------------------------------------------------------------------------------
-- Portrait frame: the inside cleared.
-------------------------------------------------------------------------------
do
    local X, Y, W, H = 818, 272, 134, 138
    local p = m:crop(X, Y, W, H)
    keyOut(p, borderMean(p), 0.08, 0.2)
    p:map(function(i, j, r, g, b, a)
        local x, y = i + X, j + Y
        if x >= 833 and x <= 937 and y >= 288 and y <= 395 then return 0, 0, 0, 0 end
        return r, g, b, a
    end)
    -- (not shipped: the race portraits carry their own frame)
end

-------------------------------------------------------------------------------
-- Icons keyed out of their background.
-------------------------------------------------------------------------------
icon("Horde", 168, 503, 78, 82)
icon("Alliance", 168, 412, 78, 84)
icon("WarnActive", 708, 337, 60, 56)
icon("Warn", 708, 425, 60, 56)
icon("IconKills", 828, 462, 50, 46)
icon("IconDeaths", 828, 508, 50, 44)
icon("IconSeen", 828, 553, 50, 44)
icon("IconNotes", 828, 604, 50, 52)
icon("IconPlus", 221, 784, 30, 26, 0.15, 0.35)
icon("IconGear", 617, 781, 37, 33, 0.12, 0.3)

-------------------------------------------------------------------------------
-- Race portraits (art/portraits.png): one 1024x512 atlas of 128x128 cells,
-- 8 per row, in the order below (Dashboard.lua's PORTRAITS must match).
-------------------------------------------------------------------------------
do
    local e = I.load(kit .. "/emblems.raw")
    local cells = {
        { 48, 368, 188, 204 },   -- 0 human
        { 264, 384, 184, 192 },  -- 1 dwarf
        { 476, 384, 196, 192 },  -- 2 night elf
        { 804, 372, 192, 208 },  -- 3 gnome
        { 1064, 376, 196, 204 }, -- 4 highmountain tauren
        { 1316, 380, 188, 200 }, -- 5 worgen
        { 36, 584, 200, 200 },   -- 6 orc
        { 264, 588, 200, 200 },  -- 7 tauren
        { 492, 588, 192, 196 },  -- 8 troll
        { 800, 592, 200, 200 },  -- 9 undead
        { 1072, 588, 188, 208 }, -- 10 blood elf
        { 1316, 588, 184, 200 }, -- 11 goblin
        { 108, 796, 240, 204 },  -- 12 pandaren
        { 384, 800, 204, 196 },  -- 13 void elf / nightborne
        { 644, 800, 200, 196 },  -- 14 draenei
        { 912, 800, 208, 200 },  -- 15 dracthyr
        { 1208, 800, 204, 204 }, -- 16 unknown
    }
    local atlas = I.new(1024, 512, 0, 0, 0, 0)
    for k, c in ipairs(cells) do
        local s = math.max(c[3], c[4]) + 6
        local cx, cy = c[1] + c[3] / 2, c[2] + c[4] / 2
        local p = e:resize(128, 128, cx - s / 2, cy - s / 2, s, s)
        atlas:paste(p, ((k - 1) % 8) * 128, math.floor((k - 1) / 8) * 128)
    end
    atlas:saveTGA(out .. "/Portraits.tga")
    print("Portraits")
end

-------------------------------------------------------------------------------
-- The wax seal (art/seal.jpg), its white background cut away.
-------------------------------------------------------------------------------
do
    local s = I.load(kit .. "/seal.raw")
    local c = s:resize(128, 128, 150, 85, 690, 735)
    keyOut(c, { 1, 1, 1 }, 0.025, 0.24)
    c:saveTGA(out .. "/Seal.tga")
    print("Seal")
end

-------------------------------------------------------------------------------
-- The addon's icon: the skull seal on dark leather inside a bronze ring.
-- Icon.tga for the game's addon list; avatar.raw (400 x 400) for the
-- CurseForge project picture (make.ps1 turns it into docs/curseforge/avatar.png).
-------------------------------------------------------------------------------
local function emblem(size)
    local o = I.new(size, size, 0, 0, 0, 0)
    local c = size / 2
    local R = size / 2 - 0.5
    local ring = size * 0.055
    local base = leather:resize(size, size, 200, 200, 600, 600)
    o:map(function(i, j)
        local d = math.sqrt((i + 0.5 - c) ^ 2 + (j + 0.5 - c) ^ 2)
        local a = clamp(R - d + 0.5)
        if a <= 0 then return 0, 0, 0, 0 end
        local r, g, b = base:get(i, j)
        -- darker leather towards the rim
        local v = 0.55 * (1 - 0.45 * (d / R) ^ 2)
        r, g, b = r * v, g * v, b * v
        if d > R - ring then
            -- bronze ring with a light top edge
            local t = (d - (R - ring)) / ring
            local lit = 0.75 + 0.35 * (-(j + 0.5 - c) / R)
            local k = (1 - math.abs(t - 0.5) * 1.2) * lit
            r, g, b = 0.72 * k + 0.12, 0.54 * k + 0.08, 0.25 * k + 0.04
        elseif d > R - ring - size * 0.012 then
            r, g, b = 0.08, 0.04, 0.02
        end
        return r, g, b, a
    end)
    local s = I.load(kit .. "/seal.raw")
    local inner = math.floor(size * 0.80)
    local seal = s:resize(inner, inner, 150, 85, 690, 735)
    keyOut(seal, { 1, 1, 1 }, 0.025, 0.24)
    o:paste(seal, math.floor((size - inner) / 2), math.floor((size - inner) / 2) + math.floor(size * 0.01))
    return o
end
emblem(128):saveTGA(out .. "/Icon.tga")
emblem(400):saveRaw(kit .. "/avatar.raw")
print("Icon")

-------------------------------------------------------------------------------
-- Class icons (art/classes.png): round medallions on a white sheet, cut to a
-- clean circle with transparent corners, 64 x 64. Only the classes whose
-- medallion is whole on the sheet; the rest keep the game's class circles.
-- Centre x, y and diameter of each medallion, measured on the sheet.
-------------------------------------------------------------------------------
local CLASSES = {
    HUNTER  = { 299.5, 91.5, 76 },
    SHAMAN  = { 122.0, 91.5, 72 },
    DRUID   = { 38.0, 182.0, 75 },
    PALADIN = { 122.5, 182.0, 77 },
    ROGUE   = { 296.0, 181.0, 77 },
}
local sheet = I.load(kit .. "/classes.raw")
for class, c in pairs(CLASSES) do
    local size = 64
    -- Trim 1.5 px of the sheet's own anti-aliased edge (it blends to white).
    local d = c[3] - 3
    local o = sheet:resize(size, size, c[1] - d / 2, c[2] - d / 2, d, d)
    local R = size / 2 - 0.5
    o:map(function(i, j, r, g, b, a)
        local dist = math.sqrt((i + 0.5 - size / 2) ^ 2 + (j + 0.5 - size / 2) ^ 2)
        return r, g, b, a * clamp(R - dist + 0.5)
    end)
    local name = class:sub(1, 1) .. class:sub(2):lower()
    o:saveTGA(out .. "/Class" .. name .. ".tga")
    print("Class" .. name)
end
