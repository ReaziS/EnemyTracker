-- The ledger look (default) and the old flat interface behind a setting.
local H = require("harness")
local mock = H.mock
local eq, ok, no = H.eq, H.ok, H.no

return {
    { "the ledger look is the default: a leather-bound window in nine pieces", function()
        local ET, env = H.boot()
        eq(ET.UI.Theme(), "ledger")
        eq(ET.db.settings.oldInterface, false)
        local w = ET.UI.Window("EnemyTrackerThemeTest", 300, 200, "T", nil, { page = true })
        eq(#w.etParts, 9, "frame slices")
        ok(w.page and w.page.etParts, "parchment page")
        local b = ET.UI.Button(w, "Go", 100, nil, "primary")
        eq(#b.etParts, 3, "button caps")
        local c = ET.UI.C.text
        ok(c[1] < 0.5 and c[2] < 0.5 and c[3] < 0.5, "dark ink text")
        H.noErrors(env)
    end },

    { "the old interface setting brings back the flat windows after a reload", function()
        local ET, env = H.boot()
        ET.db.settings.oldInterface = true
        local ET2 = H.reboot(env)
        eq(ET2.UI.Theme(), "flat")
        local w = ET2.UI.Window("EnemyTrackerThemeTest2", 300, 200, "T")
        no(w.etParts, "no textures")
        local c = ET2.UI.C.text
        ok(c[1] > 0.8, "light text")
        H.noErrors(env)
    end },

    { "class colours are darkened to ink on parchment, kept on the flat look", function()
        local ET = H.boot()
        eq(ET.UI.Ink("ffc69b6d"), "ff6c553b")
        ET.UI.ApplyTheme("flat")
        eq(ET.UI.Ink("ffc69b6d"), "ffc69b6d")
        ET.UI.ApplyTheme("ledger")
    end },

    { "every texture the style uses exists as a 32-bit TGA file", function()
        local ET = H.boot()
        local names = {}
        for n, path in pairs(ET.UI.TEX) do
            ok(path:find("AddOns.EnemyTracker.Media." .. n .. "$"), n .. " path")
            names[#names + 1] = n
        end
        ok(#names >= 20, "the whole kit")
        for _, n in ipairs(names) do
            local f = io.open("Media/" .. n .. ".tga", "rb")
            ok(f, n .. ".tga")
            local hdr = f:read(18)
            f:close()
            eq(hdr:byte(3), 2, n .. ": uncompressed true-colour")
            eq(hdr:byte(17), 32, n .. ": 32 bits")
            local w = hdr:byte(13) + hdr:byte(14) * 256
            local h = hdr:byte(15) + hdr:byte(16) * 256
            ok(w > 0 and w % 2 == 0 and h > 0 and h % 2 == 0 and bit.band(w, w - 1) == 0 and bit.band(h, h - 1) == 0,
                n .. ": power-of-two size")
        end
    end },
}
