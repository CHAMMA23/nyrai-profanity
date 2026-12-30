-- NYRA-I Profanity Filter Server
-- Case-insensitive matching that also catches common obfuscation (f.u.c.k, fuuuck, f*ck, sh1t).
local config = require 'config.server'

Profanity = {}

local MAX_BYTES = config.maximumBytes or 2000

local leet = { ['0'] = 'o', ['1'] = 'i', ['3'] = 'e', ['4'] = 'a', ['5'] = 's', ['7'] = 't', ['@'] = 'a', ['$'] = 's', ['!'] = 'i', ['*'] = '*' }

local words = {}
for _, word in ipairs(config.words or {}) do
    if type(word) == 'string' and word ~= '' then
        words[#words + 1] = word:lower()
    end
end

--- Builds a normalized copy of `text` plus, for every normalized char, the index of its source char.
local function normalize(text)
    local chars, map = {}, {}
    local last
    for i = 1, #text do
        local c = text:sub(i, i):lower()
        c = leet[c] or c
        if c:match('[%a*]') then
            -- Collapse repeated letters ("fuuuck") so a single pattern covers stretched spellings.
            if c ~= last or c == '*' then
                chars[#chars + 1] = c
                map[#chars] = i
            else
                map[#chars] = map[#chars] -- keep start index of the run
            end
            last = c
        end
    end
    return table.concat(chars), map
end

local function collapse(word)
    return (word:gsub('(%a)%1+', '%1'))
end

local function wordPattern(word)
    -- '*' in the input may stand in for any single letter of the word.
    local parts = {}
    for i = 1, #word do
        parts[#parts + 1] = '[' .. word:sub(i, i) .. '*]'
    end
    return table.concat(parts)
end

local patterns = {}
for _, word in ipairs(words) do
    patterns[#patterns + 1] = { pattern = wordPattern(collapse(word)), length = #collapse(word) }
end

--- Returns the source character ranges that contain profanity.
local function findMatches(text)
    local normalized, map = normalize(text)
    local ranges = {}
    for _, entry in ipairs(patterns) do
        local init = 1
        while true do
            local s, e = normalized:find(entry.pattern, init)
            if not s then break end
            -- Require at least one real letter so "****" is not treated as a match.
            if normalized:sub(s, e):find('%a') then
                local startIndex = map[s]
                local endIndex = (map[e + 1] and map[e + 1] - 1) or #text
                -- Trim trailing non-letters that belong to the gap after the word.
                while endIndex > startIndex and not text:sub(endIndex, endIndex):match('[%w*@$!]') do
                    endIndex = endIndex - 1
                end
                ranges[#ranges + 1] = { startIndex, endIndex }
            end
            init = e + 1
        end
    end
    return ranges
end

---@param text string
---@return string
function Profanity.Filter(text)
    if type(text) ~= 'string' then return '' end
    if #text > MAX_BYTES then text = text:sub(1, MAX_BYTES) end
    local ranges = findMatches(text)
    if #ranges == 0 then return text end
    local masked = {}
    for i = 1, #text do masked[i] = text:sub(i, i) end
    for _, range in ipairs(ranges) do
        for i = range[1], range[2] do
            if masked[i]:match('%S') then masked[i] = '*' end
        end
    end
    return table.concat(masked)
end

---@param text string
---@return boolean
function Profanity.IsClean(text)
    if type(text) ~= 'string' then return true end
    return #findMatches(text) == 0
end

exports('Filter', Profanity.Filter)
exports('IsClean', Profanity.IsClean)
