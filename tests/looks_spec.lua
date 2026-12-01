-- Level, class and guild of listed players, as last seen.
local H = require("harness")
local mock = H.mock
local eq, ok, no = H.eq, H.ok, H.no

local function gorbash(extra)
    local u = { name = "Gorbash", surname = "Grimfang", faction = "Horde", guid = "Player-gorbash",
        level = 58, class = "WARRIOR", guild = "Iron Horde", race = "Orc" }
    for k, v in pairs(extra or {}) do u[k] = v end
    return u
end

local function rowText(env)
    for _, w in ipairs(env._state.widgets) do
        local t = w._kind == "FontString" and w:GetText()
        if type(t) == "string" and t:find("Gorbash Grimfang|r", 1, true) and w:IsVisible() then return t end
    end
end

return {
    { "remembers level, class and guild of a listed player, across a reload", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        H.target(env, gorbash())
        local l = ET:LooksOf("gorbash grimfang")
        eq(l.level, 58)
        eq(l.class, "WARRIOR")
        eq(l.guild, "Iron Horde")
        eq(l.race, "Orc", "race, for the portrait")
        local ET2 = H.reboot(env)
        eq(ET2:LooksOf("gorbash grimfang").guild, "Iron Horde", "kept")
    end },

    { "keeps nothing about players who are not listed", function()
        local ET, env = H.boot()
        H.target(env, gorbash())
        no(ET:LooksOf("gorbash grimfang"))
    end },

    { "hidden values are ignored, and a missing guild does not erase a known one", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        H.target(env, gorbash())
        H.target(env, nil)
        H.target(env, gorbash({ guild = false, level = 60 }))
        eq(ET:LooksOf("gorbash grimfang").guild, "Iron Horde", "guild kept")
        eq(ET:LooksOf("gorbash grimfang").level, 60, "level updated")
        H.target(env, nil)
        H.target(env, gorbash({ secretLooks = true }))
        eq(ET:LooksOf("gorbash grimfang").class, "WARRIOR")
        H.noErrors(env)
    end },

    { "a skull-level player is kept as ??", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        H.target(env, gorbash({ level = -1 }))
        eq(ET:LooksOf("gorbash grimfang").level, -1)
    end },

    { "the dashboard shows the name in class colour with the level", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        H.target(env, gorbash())
        ET:ShowDashboard()
        local t = rowText(env)
        ok(t, "row shown")
        ok(t:find("|c" .. ET.UI.Ink("ffc69b6d") .. "Gorbash Grimfang|r", 1, true), "class colour: " .. tostring(t))
        ok(t:find("58", 1, true), "level")
    end },

    { "the nearby list shows names in class colour", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        H.target(env, gorbash())
        mock.click(env.EnemyTrackerCounter)
        local found = false
        for _, w in ipairs(env._state.widgets) do
            local t = w._kind == "FontString" and w:GetText()
            if type(t) == "string" and t == "|c" .. ET.UI.Ink("ffc69b6d") .. "Gorbash Grimfang|r" then found = true end
        end
        ok(found)
    end },

    { "a shared player from a group is coloured too", function()
        local ET, env = H.boot()
        ET:JoinGroup("7KQMX2PV9HRB")
        ET:MergeGroupRecord("7KQMX2PV9HRB", "gorbash grimfang", { name = "Gorbash Grimfang", faction = "Horde",
            description = "", at = env.time(), by = "Anna Kova" })
        mock.advance(env, 1)
        H.target(env, gorbash())
        eq(ET:LooksOf("gorbash grimfang").class, "WARRIOR")
    end },
}
