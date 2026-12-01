-- Know Your Enemy: profanity filter for descriptions.
-- Group descriptions travel as logged addon messages, which Blizzard keeps
-- like chat and can act on when reported, so swear words are masked before
-- a description is saved or shown: the first letter stays, the rest become
-- "*". Russian and English; whole words are checked after lowercasing (with
-- "ё" read as "е"), so "рубля" or "гребля" are left alone.
local _, ET = ...

-- Roots that mark a swear word wherever they appear in it.
local ANYWHERE = {
    "хуй", "хуе", "хуя", "пизд", "ебан", "ебат", "ебал", "ебуч", "ебну", "бляд", "блят",
    "мудак", "мудил", "пидор", "пидар", "гандон", "залуп", "шлюх", "дроч",
    "уеб", "долбоеб", "выеб", "заеб", "наеб", "отъеб", "съеб", "разъеб", "проеб", "поеб", "въеб",
    "fuck", "shit", "cunt", "bitch", "nigg", "fagg", "whore", "asshole", "retard", "slut",
}
-- Roots that count only at the start of a word (inside one they are innocent).
local START = {
    "бля", "ебл", "ебу", "ебе", "ебн", "ебош", "мраз", "сучк", "сучар",
}
-- Whole words only.
local EXACT = {
    ["сука"] = true, ["суки"] = true, ["суку"] = true, ["суке"] = true, ["сукой"] = true,
    ["еб"] = true, ["педик"] = true, ["педики"] = true,
    ["dick"] = true, ["dicks"] = true, ["dickhead"] = true,
}

-- Lowercases Cyrillic and Latin in UTF-8 and reads "ё" as "е".
local function lower(word)
    word = word:lower()
    word = word:gsub("\208([\144-\175])", function(c)
        local b = c:byte()
        if b <= 159 then return "\208" .. string.char(b + 32) end -- А-П -> а-п
        return "\209" .. string.char(b - 32)                       -- Р-Я -> р-я
    end)
    return (word:gsub("\208\129", "\208\181"):gsub("\209\145", "\208\181")) -- Ё, ё -> е
end

local function isProfane(word)
    local w = lower(word)
    if EXACT[w] then return true end
    for _, r in ipairs(ANYWHERE) do
        if w:find(r, 1, true) then return true end
    end
    for _, r in ipairs(START) do
        if w:sub(1, #r) == r then return true end
    end
    return false
end

-- First UTF-8 character kept, every other one replaced by "*".
local function mask(word)
    local first = word:match("^[%z\1-\127\194-\244][\128-\191]*")
    local rest = #word:sub(#first + 1):gsub("[\128-\191]", "")
    return first .. string.rep("*", rest)
end

-- Returns the text with swear words masked, and whether anything was.
function ET.FilterProfanity(text)
    if type(text) ~= "string" or text == "" then return text or "", false end
    local changed, out, word = false, {}, {}
    local function flush()
        if #word == 0 then return end
        local w = table.concat(word)
        word = {}
        if isProfane(w) then
            changed = true
            w = mask(w)
        end
        out[#out + 1] = w
    end
    -- A word: ASCII letters and Cyrillic letters (two bytes led by 0xD0/0xD1).
    for ch in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        local b = ch:byte()
        if ch:match("^%a$") or ((b == 208 or b == 209) and #ch == 2) then
            word[#word + 1] = ch
        else
            flush()
            out[#out + 1] = ch
        end
    end
    flush()
    return table.concat(out), changed
end
