local M = {}

M.FREE_PER_DAY = 5
M.RANK_WIN_MIN = 50
M.RANK_WIN_MAX = 250
M.RANK_LOSS_MIN = 10
M.RANK_LOSS_MAX = 60
M.COIN_MIN = 3000
M.COIN_MAX = 12000
M.RISKS = {
    { multiplier = 0.78, label = "Acessivel" },
    { multiplier = 0.98, label = "Equilibrado" },
    { multiplier = 1.16, label = "Alto risco" },
}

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

function M.resolveBattle(shared, rival, won, rng, deferSave)
    local arena = M.ensureDay(shared)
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

return M
