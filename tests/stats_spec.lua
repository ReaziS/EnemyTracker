-- Kills and deaths without the combat log: PARTY_KILL and the death recap.
local H = require("harness")
local mock = H.mock
local eq, ok, no = H.eq, H.ok, H.no

local GORBASH_GUID = "Player-1-0001"

local function gorbash()
    return { name = "Gorbash", surname = "Grimfang", faction = "Horde", guid = GORBASH_GUID }
end

-- We saw Gorbash (target), then the target is cleared.
local function see(env)
    H.target(env, gorbash())
    H.target(env, nil)
end

-- Dies in a fight to `name` (with `guid`), and lets the recap resolve.
local function die(env, name, guid, opts)
    opts = opts or {}
    local s = env._state
    if not opts.outOfFight then
        s.combat = true
        mock.fire(env, "PLAYER_REGEN_DISABLED")
    end
    s.recapN = (s.recapN or 0) + 1
    s.recaps = s.recaps or {}
    s.recaps[s.recapN] = { { sourceName = "Wolf", overkill = -1 }, { sourceName = name, sourceGUID = guid, overkill = 120 } }
    mock.fire(env, "PLAYER_DEAD")
    mock.fire(env, "CHAT_MSG_SYSTEM", "You died. |Hdeath:" .. s.recapN .. "|h[Death Recap]|h")
    s.combat = false
    if not opts.outOfFight then mock.fire(env, "PLAYER_REGEN_ENABLED") end
    mock.advance(env, 2)
end

return {
    { "my killing blow on a listed player counts as a kill", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        see(env)
        mock.fire(env, "PARTY_KILL", "Player-1", GORBASH_GUID)
        eq(ET:GetEnemy("Gorbash Grimfang").stats.iKilled, 1)
        ok(H.chatContains(env, "Gorbash Grimfang"))
    end },

    { "my pet's killing blow counts; a groupmate's does not", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        H.setUnit(env, "pet", { name = "Fluffy", player = false, guid = "Pet-0-99" })
        see(env)
        mock.fire(env, "PARTY_KILL", "Player-2", GORBASH_GUID)
        eq(ET:GetEnemy("Gorbash Grimfang").stats.iKilled, 0, "groupmate")
        mock.fire(env, "PARTY_KILL", "Pet-0-99", GORBASH_GUID)
        eq(ET:GetEnemy("Gorbash Grimfang").stats.iKilled, 1, "pet")
    end },

    { "a death recap naming a listed player we saw counts as their kill", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        see(env)
        die(env, "Gorbash Grimfang", GORBASH_GUID)
        eq(ET:GetEnemy("Gorbash Grimfang").stats.killedMe, 1)
    end },

    { "the recap may name only the first name", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        see(env)
        die(env, "Gorbash", nil)
        eq(ET:GetEnemy("Gorbash Grimfang").stats.killedMe, 1)
    end },

    { "a death out of a fight, or by a mob, counts for nobody", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        see(env)
        die(env, "Gorbash Grimfang", GORBASH_GUID, { outOfFight = true })
        mock.advance(env, 10)
        die(env, "Gorbash Grimfang", "Creature-0-1")
        eq(ET:GetEnemy("Gorbash Grimfang").stats.killedMe, 0)
        H.noErrors(env)
    end },

    { "two deaths to an unlisted player ask to add them; yes adds them with their faction", function()
        local ET, env = H.boot()
        see(env)
        die(env, "Gorbash Grimfang", GORBASH_GUID)
        eq(#env._state.popups, 0, "one death: no question")
        mock.advance(env, 60)
        die(env, "Gorbash Grimfang", GORBASH_GUID)
        eq(env._state.popups[1].which, "ENEMYTRACKER_ADD_KILLER")
        mock.acceptPopup(env)
        local e = ET:GetEnemy("Gorbash Grimfang")
        ok(e, "added")
        eq(e.faction, "Horde")
    end },

    { "deaths far apart do not ask, and a declined player is not asked again this session", function()
        local ET, env = H.boot()
        see(env)
        die(env, "Gorbash Grimfang", GORBASH_GUID)
        mock.advance(env, 31 * 60)
        see(env)
        die(env, "Gorbash Grimfang", GORBASH_GUID)
        eq(#env._state.popups, 0, "31 minutes apart")
        die(env, "Gorbash Grimfang", GORBASH_GUID)
        eq(#env._state.popups, 1, "now two within the window")
        mock.declinePopup(env)
        die(env, "Gorbash Grimfang", GORBASH_GUID)
        eq(#env._state.popups, 0, "not again")
    end },

    { "a player already on the list is not asked about", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        see(env)
        die(env, "Gorbash Grimfang", GORBASH_GUID)
        die(env, "Gorbash Grimfang", GORBASH_GUID)
        eq(#env._state.popups, 0)
        eq(ET:GetEnemy("Gorbash Grimfang").stats.killedMe, 2)
    end },

    { "hidden values in the recap or the kill are ignored", function()
        local ET, env = H.boot()
        ET:AddEnemy("Gorbash Grimfang")
        see(env)
        mock.fire(env, "PARTY_KILL", mock.SECRET, GORBASH_GUID)
        die(env, mock.SECRET, nil)
        eq(ET:GetEnemy("Gorbash Grimfang").stats.iKilled, 0)
        eq(ET:GetEnemy("Gorbash Grimfang").stats.killedMe, 0)
        H.noErrors(env)
    end },
}
