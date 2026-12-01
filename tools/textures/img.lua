-- Tiny image kit (LuaJIT FFI): float RGBA images 0..1.
local ffi = require("ffi")
local M = {}
local Img = {}
Img.__index = Img

function M.new(w, h, r, g, b, a)
    local im = setmetatable({ w = w, h = h, d = ffi.new("float[?]", w * h * 4) }, Img)
    if r then
        for i = 0, w * h - 1 do
            im.d[i * 4], im.d[i * 4 + 1], im.d[i * 4 + 2], im.d[i * 4 + 3] = r, g, b, a or 1
        end
    end
    return im
end

-- raw: int32 w, int32 h, BGRA bytes top-down.
function M.load(path)
    local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close()
    local p = ffi.cast("const uint8_t*", s)
    local w = ffi.cast("const int32_t*", p)[0]
    local h = ffi.cast("const int32_t*", p)[1]
    local im = M.new(w, h)
    local src = p + 8
    for i = 0, w * h - 1 do
        im.d[i * 4] = src[i * 4 + 2] / 255
        im.d[i * 4 + 1] = src[i * 4 + 1] / 255
        im.d[i * 4 + 2] = src[i * 4] / 255
        im.d[i * 4 + 3] = src[i * 4 + 3] / 255
    end
    return im
end

local function byte(v)
    v = math.floor(v * 255 + 0.5)
    if v < 0 then return 0 elseif v > 255 then return 255 end
    return v
end

function Img:bytesBGRA()
    local n = self.w * self.h
    local out = ffi.new("uint8_t[?]", n * 4)
    for i = 0, n - 1 do
        out[i * 4] = byte(self.d[i * 4 + 2])
        out[i * 4 + 1] = byte(self.d[i * 4 + 1])
        out[i * 4 + 2] = byte(self.d[i * 4])
        out[i * 4 + 3] = byte(self.d[i * 4 + 3])
    end
    return out, n * 4
end

function Img:saveRaw(path)
    local b, n = self:bytesBGRA()
    local hdr = ffi.new("int32_t[2]", self.w, self.h)
    local f = assert(io.open(path, "wb"))
    f:write(ffi.string(hdr, 8)); f:write(ffi.string(b, n)); f:close()
end

-- 32-bit uncompressed TGA, top-left origin.
function Img:saveTGA(path)
    local b, n = self:bytesBGRA()
    local h = string.char(0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        self.w % 256, math.floor(self.w / 256), self.h % 256, math.floor(self.h / 256), 32, 0x28)
    local f = assert(io.open(path, "wb"))
    f:write(h); f:write(ffi.string(b, n)); f:close()
end

function Img:get(x, y)
    if x < 0 then x = 0 elseif x >= self.w then x = self.w - 1 end
    if y < 0 then y = 0 elseif y >= self.h then y = self.h - 1 end
    local i = (y * self.w + x) * 4
    return self.d[i], self.d[i + 1], self.d[i + 2], self.d[i + 3]
end

function Img:set(x, y, r, g, b, a)
    if x < 0 or y < 0 or x >= self.w or y >= self.h then return end
    local i = (y * self.w + x) * 4
    self.d[i], self.d[i + 1], self.d[i + 2], self.d[i + 3] = r, g, b, a
end

-- Bilinear sample at continuous coords (pixel centres at +0.5).
function Img:sample(fx, fy)
    fx, fy = fx - 0.5, fy - 0.5
    local x0, y0 = math.floor(fx), math.floor(fy)
    local tx, ty = fx - x0, fy - y0
    local r1, g1, b1, a1 = self:get(x0, y0)
    local r2, g2, b2, a2 = self:get(x0 + 1, y0)
    local r3, g3, b3, a3 = self:get(x0, y0 + 1)
    local r4, g4, b4, a4 = self:get(x0 + 1, y0 + 1)
    local function l(a, b, c, d) return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty end
    return l(r1, r2, r3, r4), l(g1, g2, g3, g4), l(b1, b2, b3, b4), l(a1, a2, a3, a4)
end

function Img:crop(x, y, w, h)
    local o = M.new(w, h)
    for j = 0, h - 1 do for i = 0, w - 1 do o:set(i, j, self:get(x + i, y + j)) end end
    return o
end

-- Resample src rect (x, y, w, h; floats ok) into a w2 x h2 image. Downscaling
-- averages a box of samples so it does not alias.
function Img:resize(w2, h2, x, y, w, h)
    x, y, w, h = x or 0, y or 0, w or self.w, h or self.h
    local o = M.new(w2, h2)
    local sx, sy = w / w2, h / h2
    local nx, ny = math.max(1, math.ceil(sx)), math.max(1, math.ceil(sy))
    for j = 0, h2 - 1 do
        for i = 0, w2 - 1 do
            local r, g, b, a = 0, 0, 0, 0
            for v = 0, ny - 1 do
                for u = 0, nx - 1 do
                    local fx = x + (i + (u + 0.5) / nx) * sx
                    local fy = y + (j + (v + 0.5) / ny) * sy
                    local r1, g1, b1, a1 = self:sample(fx, fy)
                    r, g, b, a = r + r1 * a1, g + g1 * a1, b + b1 * a1, a + a1
                end
            end
            local n = nx * ny
            if a > 0 then o:set(i, j, r / a, g / a, b / a, a / n) else o:set(i, j, 0, 0, 0, 0) end
        end
    end
    return o
end

-- Alpha-composites src over self at (x, y), times an optional mask function
-- mask(i, j) -> 0..1 over src pixels.
function Img:paste(src, x, y, mask, opacity)
    opacity = opacity or 1
    for j = 0, src.h - 1 do
        for i = 0, src.w - 1 do
            local dx, dy = x + i, y + j
            if dx >= 0 and dy >= 0 and dx < self.w and dy < self.h then
                local r, g, b, a = src:get(i, j)
                a = a * opacity * (mask and mask(i, j) or 1)
                if a > 0 then
                    local R, G, B, A = self:get(dx, dy)
                    local oa = a + A * (1 - a)
                    if oa > 0 then
                        self:set(dx, dy, (r * a + R * A * (1 - a)) / oa, (g * a + G * A * (1 - a)) / oa,
                            (b * a + B * A * (1 - a)) / oa, oa)
                    end
                end
            end
        end
    end
end

function Img:map(fn)
    for j = 0, self.h - 1 do
        for i = 0, self.w - 1 do
            self:set(i, j, fn(i, j, self:get(i, j)))
        end
    end
    return self
end

-- Feathered rectangle mask: 1 inside, falling to 0 over `f` px at the edges.
function M.feather(w, h, f)
    return function(i, j)
        local d = math.min(i + 0.5, j + 0.5, w - i - 0.5, h - j - 0.5)
        if d >= f then return 1 end
        local t = math.max(0, d / f)
        return t * t * (3 - 2 * t)
    end
end

function Img:stats(x, y, w, h)
    local r, g, b, n = 0, 0, 0, 0
    for j = y, y + h - 1 do for i = x, x + w - 1 do
        local R, G, B = self:get(i, j); r, g, b, n = r + R, g + G, b + B, n + 1
    end end
    return r / n, g / n, b / n
end

return M
