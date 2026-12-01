-- Loads a 32-bit uncompressed TGA (top-left or bottom-left origin) into img.
local ffi = require("ffi")
local I = require("img")
return function(path)
    local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close()
    local p = ffi.cast("const uint8_t*", s)
    local w, h = p[12] + p[13] * 256, p[14] + p[15] * 256
    local top = bit.band(p[17], 0x20) ~= 0
    local im = I.new(w, h)
    local base = 18 + p[0]
    for j = 0, h - 1 do
        local row = top and j or (h - 1 - j)
        for i = 0, w - 1 do
            local q = base + (row * w + i) * 4
            im:set(i, j, p[q + 2] / 255, p[q + 1] / 255, p[q] / 255, p[q + 3] / 255)
        end
    end
    return im
end
