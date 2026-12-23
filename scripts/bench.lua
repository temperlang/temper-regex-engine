-- To measure another build of the engine, pass its bundled regex/runtime.lua.
-- Its preloaded modules take the place of the ones on LUA_PATH.
if arg[1] ~= nil then
    dofile(arg[1])
end

local RegexBench = require('temper-regex-engine/bench').RegexBench
local regexToString = require('temper-regex-engine/util').regexToString

local start = os.clock()
local clock = function()
    return (os.clock() - start) * 1000
end

local bench = RegexBench(clock);

bench:addRegexDefaults();
bench:addCheckDefaults();

-- Lua 5.1 has a load that takes only functions, and loadstring for text.
local load = loadstring or load

bench:addEngineTemper();
bench:addEngineLua(function(str)
    local loader, err = load(str)
    if loader == nil then
        print(err)
        error(err)
    end
    return loader()
end);
-- bench:addEngineNFA();
-- bench:addEngineDFA();

local found

local check = false

bench:onEngineResult(function (result)
    if check and found then
        local errors = {}
        do
            local missing = {}
            for i=1, #found do
                missing[found[i].value] = found[i]
            end
            for i=1, #result.passed do
                missing[result.passed[i].value] = nil
            end
            for k, v in pairs(missing) do
                errors[#errors+1] = 'wanted: /' .. regexToString(v.key) .. '/.found("' .. k .. '")'
            end
        end
        do
            local extra = {}
            for i=1, #result.passed do
                extra[result.passed[i].value] = result.passed[i]
            end
            for i=1, #found do
                extra[found[i].value] = nil
            end
            for k, v in pairs(extra) do
                errors[#errors+1] = 'not wanted: /' .. regexToString(v.key) .. '/.found("' .. k .. '")'
            end
        end
        if #errors ~= 0 then
            local rest = table.concat(errors, '\n\t')
            error('engine ' .. result.engine .. ' failed with ' .. tostring(#errors) .. ' errors:\n\t' .. rest)
        end
    else
        found = result.passed
    end
    print(result:toString());
end);

bench:run();
