-- Flat style kit shared by every window (Style.lua).
local H = require("harness")
local mock = H.mock
local eq, ok, no = H.eq, H.ok, H.no

return {
    { "an input shows its placeholder only while empty", function()
        local ET, env = H.boot()
        local e = ET.UI.EditBox(env.UIParent, 100, nil, "Search")
        eq(e.placeholder:GetText(), "Search")
        ok(e.placeholder:IsShown())
        e:SetText("Ivan")
        no(e.placeholder:IsShown(), "typed text hides it")
        e:SetText("")
        ok(e.placeholder:IsShown())
    end },

    { "buttons keep the normal button behaviour", function()
        local ET, env = H.boot()
        local clicked = 0
        local b = ET.UI.Button(env.UIParent, "Add", 80, "ETStyleTestButton", "primary")
        b:SetScript("OnClick", function() clicked = clicked + 1 end)
        mock.click(b)
        eq(clicked, 1)
        eq(b:GetText(), "Add")
        b:SetEnabled(false)
        no(b:IsEnabled())
        b:RunScript("OnEnter") -- hover on a disabled button must not error
        H.noErrors(env)
    end },

    { "palette colours render as chat colour codes", function()
        local ET = H.boot()
        eq(ET.UI.Color("muted", "-"), ET.UI.Hex("muted") .. "-|r")
        ok(ET.UI.Hex("accent"):match("^|cff%x%x%x%x%x%x$"))
    end },

    { "the window close button hides the window", function()
        local ET, env = H.boot()
        ET:ShowDashboard()
        local d = env.EnemyTrackerDashboard
        ok(d:IsShown())
        mock.click(d.close)
        no(d:IsShown())
    end },

    { "class icons: our medallion where we have one, else the game's class circles", function()
        local ET, env = H.boot()
        env.CLASS_ICON_TCOORDS = { WARRIOR = { 0, 0.25, 0, 0.25 }, HUNTER = { 0, 0.25, 0.25, 0.5 } }
        local function tex()
            local t = {}
            function t:SetTexture(p) self.path = p end
            function t:SetTexCoord(...) self.tc = { ... } end
            return t
        end
        local t = tex()
        ok(ET.UI.SetClassIcon(t, "HUNTER"))
        ok(t.path:find("Media.ClassHunter$"), "own medallion")
        eq(t.tc[2], 1, "the whole texture")
        t = tex()
        ok(ET.UI.SetClassIcon(t, "WARRIOR"))
        ok(t.path:find("UI%-Classes%-Circles$"), "game circles")
        eq(t.tc[2], 0.25)
        no(ET.UI.SetClassIcon(tex(), nil))
        no(ET.UI.SetClassIcon(tex(), "NOSUCHCLASS"))
    end },
}
