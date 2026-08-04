local MissionData = require("app.data.EventMissionData")
local CharacterCollectionService = require("app.services.CharacterCollectionService")
local CharacterRegistry = require("app.characters.CharacterRegistry")

local M = {}

local function ensureRoot(shared)
    -- Migracao preguiçosa: saves anteriores nao possuem eventMissions.
    if type(shared.eventMissions) ~= "table" then shared.eventMissions = {} end
    return shared.eventMissions
end

local function ensureEvent(shared, key)
    local root = ensureRoot(shared)
    if type(root[key]) ~= "table" then
        root[key] = { attempts = 0, draws = 0, guaranteeClaimed = false }
    end
    local state = root[key]
    state.attempts = math.max(0, math.floor(tonumber(state.attempts) or 0))
    state.draws = math.max(0, math.floor(tonumber(state.draws) or 0))
    state.guaranteeClaimed = state.guaranteeClaimed == true
    return state
end

local function weightedCharacter(pool, random)
    local total = 0
    for _, entry in ipairs(pool or {}) do
        total = total + math.max(0, tonumber(entry.weight) or 0)
    end
    if total <= 0 then return nil end
    local roll = math.max(0, math.min(0.999999, tonumber(random()) or 0)) * total
    local accumulated = 0
    for _, entry in ipairs(pool) do
        accumulated = accumulated + math.max(0, tonumber(entry.weight) or 0)
        if roll < accumulated then return tonumber(entry.characterId) end
    end
    return tonumber(pool[#pool].characterId)
end

local function grant(shared, source, characterId)
    local character = CharacterRegistry.identity(characterId)
    if not character or character.recruitable == false then return nil end
    local grantType = CharacterCollectionService.grant(shared, characterId)
    if not grantType then return nil end
    return {
        source = source,
        characterId = characterId,
        character = character,
        grantType = grantType,
    }
end

function M.definition(key)
    return MissionData.events[key]
end

function M.progress(shared, key)
    local definition = M.definition(key)
    if not definition then return nil end
    local state = ensureEvent(shared, key)
    local every = definition.draw.everyAttempts
    local remainder = state.attempts % every
    return {
        attempts = state.attempts,
        draws = state.draws,
        guaranteeClaimed = state.guaranteeClaimed,
        untilDraw = remainder == 0 and every or every - remainder,
        guaranteeAt = definition.guarantee.attempts,
        untilGuarantee = math.max(0, definition.guarantee.attempts - state.attempts),
    }
end

function M.recordAttempt(shared, key, random)
    local definition = M.definition(key)
    if not definition then return {} end
    local state = ensureEvent(shared, key)
    local results = {}
    random = random or math.random
    state.attempts = state.attempts + 1

    if state.attempts % definition.draw.everyAttempts == 0 then
        state.draws = state.draws + 1
        local result = grant(shared, "draw", weightedCharacter(definition.draw.pool, random))
        if result then results[#results + 1] = result end
    end

    if not state.guaranteeClaimed and state.attempts >= definition.guarantee.attempts then
        state.guaranteeClaimed = true
        local result = grant(shared, "guarantee", definition.guarantee.characterId)
        if result then results[#results + 1] = result end
    end
    return results
end

function M.validateDefinitions()
    for key, definition in pairs(MissionData.events) do
        assert(type(definition.draw.everyAttempts) == "number" and definition.draw.everyAttempts > 0,
            key .. " sem intervalo de sorteio")
        assert(type(definition.guarantee.attempts) == "number" and definition.guarantee.attempts > 0,
            key .. " sem meta garantida")
        assert(CharacterRegistry.identity(definition.guarantee.characterId),
            key .. " aponta garantia inexistente")
        for _, entry in ipairs(definition.draw.pool or {}) do
            assert(CharacterRegistry.identity(entry.characterId), key .. " aponta personagem inexistente")
            assert((tonumber(entry.weight) or 0) > 0, key .. " tem peso invalido")
        end
    end
    return true
end

return M
