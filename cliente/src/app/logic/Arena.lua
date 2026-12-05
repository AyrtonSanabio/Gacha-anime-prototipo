local M = {}
local Config = require("app.logic.ArenaConfig")

M.FREE_PER_DAY = 5
M.RANK_WIN_MIN = 50
M.RANK_WIN_MAX = 250
M.RANK_LOSS_MIN = 10
M.RANK_LOSS_MAX = 60
M.COIN_MIN = 3000
M.COIN_MAX = 12000
M.RISKS = Config.DIFFICULTIES

function M.difficulty(key)
    for _, difficulty in ipairs(Config.DIFFICULTIES) do
        if difficulty.key == key then return difficulty end
    end
    return nil
end

function M.challengePower(teamPower, difficultyKey)
    local difficulty = M.difficulty(difficultyKey)
    if not difficulty then return nil end
    teamPower = math.max(1, math.floor(tonumber(teamPower) or 1))
    return math.max(1, math.floor(teamPower * difficulty.multiplier))
end

function M.ensureDay(shared, now)
    shared.arena = shared.arena or {}
    local today = os.date("%Y-%m-%d", now)
    if shared.arena.date ~= today then
        shared.arena.date = today
        shared.arena.attemptsToday = 0
    elseif shared.arena.winsToday ~= nil then
        shared.arena.attemptsToday = math.max(
            tonumber(shared.arena.attemptsToday) or 0,
            tonumber(shared.arena.winsToday) or 0)
    elseif shared.arena.attemptsToday == nil then
        shared.arena.attemptsToday = 0
    end
    shared.arena.winsToday = nil
    shared.arena.rank = math.max(1, math.floor(tonumber(shared.arena.rank) or 5000))
    return shared.arena
end

function M.remaining(shared)
    local arena = M.ensureDay(shared)
    return math.max(0, M.FREE_PER_DAY - arena.attemptsToday)
end

function M.canChallenge(shared)
    return M.remaining(shared) > 0
end

function M.resolveBattle(shared, rival, won, rng, deferSave, now)
    local arena = M.ensureDay(shared, now)
    if arena.attemptsToday >= M.FREE_PER_DAY then return false, "limit" end
    rng = rng or math.random
    arena.attemptsToday = arena.attemptsToday + 1
    local result = { won = won == true, rivalName = rival and rival.name or "Rival" }
    if result.won then
        result.rankChange = rng(M.RANK_WIN_MIN, M.RANK_WIN_MAX)
        result.coin = rng(M.COIN_MIN, M.COIN_MAX)
        arena.rank = math.max(1, arena.rank - result.rankChange)
        shared.playerCurrency.coin = shared.playerCurrency.coin + result.coin
    else
        result.rankChange = rng(M.RANK_LOSS_MIN, M.RANK_LOSS_MAX)
        result.coin = 0
        arena.rank = arena.rank + result.rankChange
    end
    if not deferSave then shared.save() end
    return true, result
end


local PersistedActions = require("app.services.PersistedActions")
PersistedActions.wrap(M, "resolveBattle", {deferArgument=4})
return M
