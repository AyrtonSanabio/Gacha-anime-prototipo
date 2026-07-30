local M = {}

local cached
local compiledCache = {}
local Compiler = require("app.logic.CombatMoveCompiler")
local Scheduler = require("app.logic.CombatTimelineScheduler")

local function emptyDefinitions()
    return {
        version = 4,
        characters = {},
    }
end

local function decode(value)
    if json and json.decode then return json.decode(value) end
    local ok, module = pcall(require, "json")
    if ok and module and module.decode then return module.decode(value) end
    error("JSON decoder unavailable for combat move timelines")
end

local function data()
    if cached then return cached end
    local path = "data/combat_move_timelines.json"
    local source = cc.FileUtils:getInstance():getStringFromFile(path)
    if not source or source == "" then
        print("[combat timeline] Missing " .. path .. "; using legacy animations")
        cached = emptyDefinitions()
        return cached
    end

    local ok, decoded = pcall(decode, source)
    if not ok or type(decoded) ~= "table" then
        print("[combat timeline] Invalid " .. path .. "; using legacy animations")
        cached = emptyDefinitions()
        return cached
    end

    cached = decoded
    cached.characters = cached.characters or {}
    return cached
end

local function actionOf(event)
    local action = event and event.action or "basic"
    if action == "counter" or action == "followup" then return "basic" end
    return action
end

function M.forUnit(unit, event)
    local characters = data().characters or {}
    local characterId = tostring(unit and unit.id or event and event.actorId)
    local action = actionOf(event)
    local key = characterId .. "." .. action
    if compiledCache[key] ~= nil then return compiledCache[key] or nil end
    local character = characters[characterId]
    local definition = character and character[action] or nil
    if not definition then
        compiledCache[key] = false
        return nil
    end
    local compiled, errors = Compiler.compile(definition, key)
    if not compiled then
        print("[combat timeline] " .. table.concat(errors or { "compile failed" }, "; "))
        compiledCache[key] = false
        return nil
    end
    compiledCache[key] = compiled
    return compiled
end

function M.primaryImpactTime(definition)
    local fallback = nil
    local events = {}
    for index, event in ipairs(definition and definition.events or {}) do
        events[index] = event
    end
    table.sort(events, function(left, right)
        return tonumber(left.time or 0) < tonumber(right.time or 0)
    end)
    for _, event in ipairs(events) do
        if event.type == "contact" then
            local visibleTime = Scheduler.playbackTime(definition, event.time, 1, false,
                event.timeDomain or "animation")
            fallback = fallback or visibleTime
            if event.primary then return visibleTime end
        end
    end
    return fallback
end

-- Evita que o primeiro ataque da batalha pague a leitura do JSON e a
-- compilacao dos movimentos no instante em que o jogador acabou de tocar.
-- Compila apenas as unidades presentes, nao o catalogo inteiro.
function M.preloadForTeams(battleTeams)
    local compiled = 0
    for _, team in ipairs(battleTeams or {}) do
        for _, unit in ipairs(team or {}) do
            for _, action in ipairs({ "basic", "charged", "ultimate" }) do
                if M.forUnit(unit, { action = action }) then compiled = compiled + 1 end
            end
        end
    end
    return compiled
end

function M.raw()
    return data()
end

return M
