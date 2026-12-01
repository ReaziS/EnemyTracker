-- A flag over the nameplates of listed players.
local H = require("harness")
local mock = H.mock
local eq, ok, no = H.eq, H.ok, H.no

local function unit(full, faction)
    local first, surname = full:match("^(%S+) (%S+)$")
    return { name = first, surname = surname, faction = faction or "Horde", guid = "Player-" .. full }
end

local function plate(env, i, full, faction)
    H.setUnit(env, "nameplate" .. i, unit(full, faction))
    mock.fire(env, "NAME_PLATE_UNIT_ADDED", "nameplate" .. i)
end

return {
    { "a listed enemy's nameplate gets the red flag; others none", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        plate(env, 1, "Gorbash Grimfang")
        plate(env, 2, "Random Orc")
        local m = ET:PlateMark("nameplate1")
        ok(m, "marked")
        no(m.quiet, "full colour for an enemy")
        no(ET:PlateMark("nameplate2"), "not listed")
    end },

    { "a listed player of your own faction gets a grey flag", function()
        local ET, env = H.boot()
        ET:AddEnemy("Anna Lightway")
        plate(env, 1, "Anna Lightway", "Alliance")
        ok(ET:PlateMark("nameplate1").quiet)
    end },

    { "the flag goes when the plate goes, or the player is removed", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        plate(env, 1, "Gorbash Grimfang")
        mock.fire(env, "NAME_PLATE_UNIT_REMOVED", "nameplate1")
        no(ET:PlateMark("nameplate1"), "plate removed")
        plate(env, 1, "Gorbash Grimfang")
        env._state.plates = { "nameplate1" }
        ET:RemoveEnemy("Gorbash Grimfang")
        no(ET:PlateMark("nameplate1"), "player removed")
    end },

    { "adding a player marks a plate already on screen", function()
        local ET, env = H.boot()
        plate(env, 1, "Gorbash Grimfang")
        env._state.plates = { "nameplate1" }
        ET:AddEnemy("Gorbash Grimfang")
        ok(ET:PlateMark("nameplate1"))
    end },

    { "players shared by a group are marked too", function()
        local ET, env = H.boot()
        ET:JoinGroup("7KQMX2PV9HRB")
        ET:MergeGroupRecord("7KQMX2PV9HRB", "gorbash grimfang", { name = "Gorbash Grimfang", faction = "Horde",
            description = "", at = env.time(), by = "Anna Kova" })
        mock.advance(env, 1)
        plate(env, 1, "Gorbash Grimfang")
        ok(ET:PlateMark("nameplate1"))
    end },

    { "the option turns the flags off and on", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        plate(env, 1, "Gorbash Grimfang")
        env._state.plates = { "nameplate1" }
        ET.db.settings.plateMarks = false
        ET:Fire("SETTINGS_CHANGED", "plateMarks")
        no(ET:PlateMark("nameplate1"))
        ET.db.settings.plateMarks = true
        ET:Fire("SETTINGS_CHANGED", "plateMarks")
        ok(ET:PlateMark("nameplate1"))
    end },

    { "a nameplate kept from addons is left alone", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        local u = unit("Gorbash Grimfang")
        u.forbiddenPlate = true
        H.setUnit(env, "nameplate1", u)
        mock.fire(env, "NAME_PLATE_UNIT_ADDED", "nameplate1")
        no(ET:PlateMark("nameplate1"))
        H.noErrors(env)
    end },
}
