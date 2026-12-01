-- Swear words in descriptions are masked (they travel as logged messages).
local H = require("harness")
local mock = H.mock
local eq, ok, no = H.eq, H.ok, H.no

local function filter(s)
    local ET = H.boot()
    return ET.FilterProfanity(s)
end

return {
    { "masks Russian swear words, keeping the first letter", function()
        local out, changed = filter("Этот пидорас камперит, сука")
        eq(out, "Этот п****** камперит, с***")
        ok(changed)
    end },

    { "masks whatever the case, and ё as е", function()
        eq((filter("ЁБАНЫЙ ганкер")), "Ё***** ганкер")
        eq((filter("Хуйло")), "Х****")
    end },

    { "masks English swear words", function()
        eq((filter("what a FUCKING bitch")), "what a F****** b****")
        eq((filter("a dick")), "a d***")
    end },

    { "leaves innocent words with the same letters alone", function()
        for _, s in ipairs({ "Должен 100 рублей", "гребля на лодке", "сукно и небо", "хлеб", "Dickens",
            "оскорбляет всех", "педикюр" }) do
            local out, changed = filter(s)
            eq(out, s)
            no(changed, s)
        end
    end },

    { "keeps punctuation, quotes and dashes around a word", function()
        eq((filter("«сука» — ганкер!")), "«с***» — ганкер!")
    end },

    { "a saved description is masked", function()
        local ET = H.boot()
        ET:AddEnemy("Ivan Petrov")
        ET:SetDescription("Ivan Petrov", "блядский камп у грифона")
        eq(ET:GetEnemy("Ivan Petrov").description, "б******* камп у грифона")
    end },

    { "a description received from a group is masked", function()
        local ET, env = H.boot()
        ET:JoinGroup("7KQMX2PV9HRB")
        ET.db.groups["7KQMX2PV9HRB"].verified = nil
        mock.advance(env, 2)
        local body = "1S" .. table.concat({ env.time() - 5, 0, "H", "Boris Lebed", "Boris Lebed", env.time() - 5,
            "Ivan Petrov", "fucking camper" }, "^")
        mock.fire(env, "CHAT_MSG_ADDON", "ETG2", body, "CHANNEL", "Boris-Lebed", "", 0,
            ET.groupRuntime["7KQMX2PV9HRB"].index, "ET7KQMX2PV9HRB")
        local r = ET.db.groups["7KQMX2PV9HRB"].records["ivan petrov"]
        ok(r, "record received")
        eq(r.description, "f****** camper")
    end },
}
