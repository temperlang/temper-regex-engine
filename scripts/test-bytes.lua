-- Temper source can't spell invalid UTF-8, but Lua strings hold any bytes, so
-- this checks those from Lua. Generated scanners must decode them the way the
-- NFA does. Run on each Lua after `temper build -b lua`, with LUA_PATH as in the
-- README.

local regex = require('std/regex')
local TemperRegexNFA = require('temper-regex-engine/nfa/nfa').TemperRegexNFA

-- Lua 5.1 has a load that takes only functions, and loadstring for text.
local load = loadstring or load

local function compile(node)
    return TemperRegexNFA.fromRegexLua(node, function(str)
        return assert(load(str))()
    end)
end

local function bracket(match)
    return '<' .. match.full.value .. '>'
end

local bad = string.char(0xFF)
local continuation = string.char(0x80)
local truncated = string.char(0xC3)
-- A continuation byte after a character is part of it to string_next, so it
-- only stands alone at the start.
local text = continuation .. 'x' .. bad .. 'a' .. bad .. 'a' .. truncated

do
    local re = compile(regex.CodePoints('a'))
    assert(re:found(text))
    assert(not re:found(continuation .. bad .. 'b' .. truncated))
    assert(re:find(text).full.value == 'a')
    assert(re:replace(text, bracket) == continuation .. 'x' .. bad .. '<a>' .. bad .. '<a>' .. truncated)
    local pieces = re:split(text)
    assert(#pieces == 3)
    assert(pieces[1] == continuation .. 'x' .. bad)
    assert(pieces[2] == bad)
    assert(pieces[3] == truncated)
end

do
    -- A negated set matches undecodable bytes too.
    local re = compile(regex.CodeSet({ regex.CodePoints('x') }, true))
    assert(re:found(bad))
    assert(re:find('x' .. bad).full.value == bad)
end

do
    -- Valid multibyte text still scans by code point.
    local earth = string.char(0xF0, 0x9F, 0x8C, 0x8D)
    local re = compile(regex.CodePoints(earth))
    assert(re:found('a' .. earth))
    assert(not re:found('a'))
end

do
    -- A big range makes a big scanner, which still has to load.
    local re = compile(regex.CodeSet({ regex.CodeRange(0x100, 0xFFFF) }))
    assert(re:found('a' .. string.char(0xE2, 0x98, 0xBA)))
    assert(not re:found('a'))
end

do
    -- So does a long one, which made Lua's load give up when each row was a
    -- local. Only scanners with fewer rows than the DFA's limit get made.
    local re = compile(regex.Repeat(regex.CodePoints('a'), 400, 400, false))
    assert(re:found('b' .. string.rep('a', 400)))
    assert(not re:found('b' .. string.rep('a', 399)))
end

print('ok')
