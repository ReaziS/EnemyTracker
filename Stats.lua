-- Know Your Enemy: PvP kill statistics, without the combat log.
--
-- Forever keeps the combat log from addons, so kills and deaths come from
-- what the client still hands over:
--  * "I killed X":  PARTY_KILL (attacker GUID, victim GUID) with the attacker
--                   being me or my pet. The victim is named from the players
--                   we saw (their GUID is remembered when we see them).
--  * "X killed me": on PLAYER_DEAD, the death recap (its id comes in the
--                   "You died" system message) names whoever landed the
--                   killing blow. It counts only for a player we saw, and
--                   only for a death in a fight: out of one (a fall, lava)
--                   the recap may still hold an old fight's hits.
-- Two deaths to the same player within REPEAT_WINDOW, who is not on your
-- list yet, bring up a question whether to add them.
--
-- The combat log itself, where a client still gives it, is only used as a
-- detection source.
local _, ET = ...
local L = ET.L

local RESOLVE_AFTER = 1.5        -- the recap and its chat line land just after the death
local FIGHT_GRACE = 5            -- dying ends the fight a moment before PLAYER_DEAD
local REPEAT_WINDOW = 30 * 60    -- two deaths to one player within this ask to add them
local REPEAT_DEATHS = 2
local MAX_GUIDS = 2000
local PLAYER_FLAG = _G.COMBATLOG_OBJECT_TYPE_PLAYER or 0x00000400
local band = bit.band

-------------------------------------------------------------------------------
-- Players seen, by GUID: kills and the recap name players by GUID or name.
-------------------------------------------------------------------------------
local byGuid, guidCount = {}, 0

function ET:RememberGuid(guid, name, faction)
    if type(guid) ~= "string" or ET.IsSecret(guid) or not guid:find("^Player%-") then return end
    if not byGuid[guid] then
        if guidCount >= MAX_GUIDS then wipe(byGuid); guidCount = 0 end
        guidCount = guidCount + 1
    end
    byGuid[guid] = { name = name, faction = faction, t = GetTime() }
end

function ET:SeenByGuid(guid) return guid and byGuid[guid] or nil end

-- The player we saw under a recap's name: the exact full name, else the one
-- whose first name it is (the recap may leave the surname off). nil when no
-- player we saw goes by it, or when several do.
local function seenByName(name)
    local key = ET.NameKey(name)
    if not key then return nil end
    local loose, several
    for _, s in pairs(byGuid) do
        local k = ET.NameKey(s.name)
        if k == key then return s end
        if k and k:match("^(%S+) ") == key then
            several = several or (loose ~= nil and loose.name ~= s.name)
            loose = s
        end
    end
    if several then return nil end
    return loose
end

local function myGuid(guid)
    if guid == nil or ET.IsSecret(guid) then return false end
    local me, pet = UnitGUID("player"), UnitGUID("pet")
    return guid == me or (pet ~= nil and not ET.IsSecret(pet) and guid == pet)
end

-------------------------------------------------------------------------------
-- Kills
-------------------------------------------------------------------------------
function ET:OnPartyKill(attacker, victim)
    if ET.IsSecret(attacker) or ET.IsSecret(victim) or type(victim) ~= "string" then return end
    if not myGuid(attacker) then return end
    local s = byGuid[victim]
    if not s then
        self:Debug("kill: victim not a player we saw", victim)
        return
    end
    local key = ET.NameKey(s.name)
    local e = key and self.db.enemies[key]
    if not e then return end
    e.stats.iKilled = e.stats.iKilled + 1
    self:Print(string.format(L.YOU_KILLED, e.name))
    self:Fire("BLACKLIST_CHANGED", key, "stats")
end

-------------------------------------------------------------------------------
-- Deaths
-------------------------------------------------------------------------------
local recapId, deathPending
local inFight, fightEndedAt, diedInFight = false, nil, false
local deathsBy = {}              -- key -> { GetTime() of deaths to them }
local asked = {}                 -- key -> true: asked this session already

-- Who landed the killing blow, by the death recap: name and GUID.
local function fromRecap(id)
    if not (C_DeathRecap and C_DeathRecap.GetRecapEvents) then return nil end
    local ok, events = pcall(C_DeathRecap.GetRecapEvents, id)
    if not ok or ET.IsSecret(events) or type(events) ~= "table" or #events == 0 then return nil end
    -- The blow that killed is the one that overkilled; the first when none says so.
    local blow = events[1]
    for _, e in ipairs(events) do
        if type(e) == "table" and not ET.IsSecret(e.overkill) and type(e.overkill) == "number" and e.overkill > 0 then
            blow = e
            break
        end
    end
    if type(blow) ~= "table" or ET.IsSecret(blow.sourceName) or type(blow.sourceName) ~= "string" then return nil end
    local guid = blow.sourceGUID
    if ET.IsSecret(guid) or type(guid) ~= "string" or guid == "" then guid = nil end
    return blow.sourceName, guid
end

local function killerOf(name, guid)
    if guid then
        if not guid:find("^Player%-") then return nil end -- a pet, a mob, a guard
        if byGuid[guid] then return byGuid[guid] end
    end
    return seenByName(name)
end

-- Asks whether to add a player who killed us repeatedly.
function ET:AskAddKiller(name, faction, deaths)
    self:ShowPopup("ENEMYTRACKER_ADD_KILLER", string.format(L.KILLER_ASK, name, deaths), nil,
        { name = name, faction = faction })
end

function ET:ResolveDeath()
    deathPending = false
    local id = recapId
    recapId = nil
    if not diedInFight then
        self:Debug("death out of a fight: not counted")
        return
    end
    local name, guid = fromRecap(id)
    if not name and id then name, guid = fromRecap(nil) end
    if not name then
        self:Debug("death: the recap names nobody")
        return
    end
    local who = killerOf(name, guid)
    if not who then
        self:Debug("death: killing blow by", name, "- not a player we saw")
        return
    end
    local key = ET.NameKey(who.name)
    if not key then return end
    local e = self.db.enemies[key]
    if e then
        e.stats.killedMe = e.stats.killedMe + 1
        self:Print(string.format(L.KILLED_BY, e.name))
        self:Fire("BLACKLIST_CHANGED", key, "stats")
        return
    end
    -- Not on the list: two deaths to them in a short time ask to add them.
    local now = GetTime()
    local list = deathsBy[key] or {}
    deathsBy[key] = list
    for i = #list, 1, -1 do
        if now - list[i] > REPEAT_WINDOW then table.remove(list, i) end
    end
    list[#list + 1] = now
    if #list >= REPEAT_DEATHS and not asked[key] then
        asked[key] = true
        self:AskAddKiller(who.name, who.faction, #list)
    end
end

local function onMyDeath()
    if deathPending then return end
    deathPending = true
    diedInFight = (inFight or InCombatLockdown() or (fightEndedAt ~= nil and GetTime() - fightEndedAt <= FIGHT_GRACE))
        and true or false
    C_Timer.After(RESOLVE_AFTER, function() ET:ResolveDeath() end)
end

StaticPopupDialogs["ENEMYTRACKER_ADD_KILLER"] = {
    text = "%s",
    OnAccept = function(_, data)
        if ET:AddEnemy(data.name) then
            local e = ET:GetEnemy(data.name)
            if e and data.faction and not e.faction then e.faction = data.faction end
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-------------------------------------------------------------------------------
-- Combat log: a detection source only, where the client still gives it.
-------------------------------------------------------------------------------
local myGUID
local function isPlayer(flags) return flags and band(flags, PLAYER_FLAG) ~= 0 end

local function onCombatLog()
    local _, _, _, srcGUID, srcName, srcFlags, _, dstGUID, dstName, dstFlags = CombatLogGetCurrentEventInfo()
    if ET.IsSecret(srcGUID) or ET.IsSecret(dstGUID) or ET.IsSecret(srcFlags) or ET.IsSecret(dstFlags) then
        return
    end
    if ET.db.settings.useCombatLog then
        if srcName and isPlayer(srcFlags) and srcGUID ~= myGUID then ET:ObserveName(srcName, "combatlog") end
        if dstName and isPlayer(dstFlags) and dstGUID ~= myGUID then ET:ObserveName(dstName, "combatlog") end
    end
end

-- The combat log is unavailable to addons on Forever (Midnight-era
-- restriction). We try once; if the client refuses, the combat-log
-- detection source is switched off and the options say so.
ET.combatLogAvailable = nil -- nil = not checked yet

ET:On("LOGIN", function()
    myGUID = UnitGUID("player")
    ET:RegisterEvent("PLAYER_DEAD", onMyDeath)
    ET:RegisterEvent("PARTY_KILL", function(_, attacker, victim) ET:OnPartyKill(attacker, victim) end)
    ET:RegisterEvent("CHAT_MSG_SYSTEM", function(_, text)
        if type(text) ~= "string" or ET.IsSecret(text) then return end
        local id = text:match("|Hdeath:(%d+)|h")
        if id then recapId = tonumber(id) end
    end)
    ET:RegisterEvent("PLAYER_REGEN_DISABLED", function() inFight = true end)
    ET:RegisterEvent("PLAYER_REGEN_ENABLED", function() inFight, fightEndedAt = false, GetTime() end)
    local available = CombatLogGetCurrentEventInfo ~= nil
        and ET:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED", onCombatLog)
    ET.combatLogAvailable = available and true or false
    if not available then ET:Debug("combat log unavailable: not used for detection") end
    ET:Fire("COMBATLOG_STATUS", ET.combatLogAvailable)
end)
