local M = {}

M.FREE_PER_DAY = 10
M.EXTRA_COST = 5

function M.ensureDay(shared, now)
    shared.explore = shared.explore or {}
    local today = os.date("%Y-%m-%d", now)
    if shared.explore.date ~= today then
        shared.explore.date = today
        shared.explore.searchesUsed = 0
        shared.explore.pending = nil
        shared.save()
    end
end

function M.freeLeft(shared)
    M.ensureDay(shared)
    return math.max(0, M.FREE_PER_DAY - (shared.explore.searchesUsed or 0))
end

function M.begin(shared, confirmedPaid)
    M.ensureDay(shared)
    if shared.explore.pending then return false, "pending" end
    local paid = M.freeLeft(shared) <= 0
    if paid and shared.playerCurrency.diamond < M.EXTRA_COST then
        return false, "currency"
    end
    if paid and confirmedPaid ~= true then return false, "confirm" end
    shared.explore.pending = { paid = paid, cost = paid and M.EXTRA_COST or 0 }
    shared.save()
    return true
end

function M.targetPower(shared, teamPower)
    local used = tonumber(shared.explore and shared.explore.searchesUsed or 0)
    return math.max(9000, math.floor(teamPower * math.min(1.08, 0.72 + used * 0.035)))
end

function M.cancel(shared)
    if shared.explore then shared.explore.pending = nil end
end

function M.resolveBattle(shared, won, opts)
    opts=opts or {}
    local rng=opts.random or math.random
    M.ensureDay(shared, opts.now)
    local pending = shared.explore.pending
    if not pending then return { won = won == true, kind="explore", code="empty" } end
    if pending.paid then
        shared.playerCurrency.diamond = math.max(0,
            shared.playerCurrency.diamond - (pending.cost or M.EXTRA_COST))
    end
    shared.explore.searchesUsed = (shared.explore.searchesUsed or 0) + 1
    shared.explore.pending = nil
    if not won then
        shared.save()
        return { won = false, kind="explore", code="retreat" }
    end

    local roll = rng()
    local result={kind="explore",won=true}
    if roll < 0.48 then
        local coin = rng(6000, 16000)
        shared.playerCurrency.coin = shared.playerCurrency.coin + coin
        result.code, result.coin = "coin", coin
    elseif roll < 0.76 then
        local colors = { "green", "blue", "purple", "yellow", "red" }
        local key = "stone_" .. colors[rng(#colors)] .. tostring(rng(1, 3))
        shared.inventory[key] = (shared.inventory[key] or 0) + 1
        result.code, result.item = "stone", key
    else
        local got = require("app.logic.Economy").grantResource(
            shared.playerCurrency, "food", 20)
        result.code, result.food = got > 0 and "food" or "conversion", got
        if got <= 0 then
            shared.playerCurrency.coin = shared.playerCurrency.coin + 8000
        end
    end
    shared.save()
    return result
end


local PersistedActions = require("app.services.PersistedActions")
PersistedActions.wrap(M, "ensureDay")
PersistedActions.wrap(M, "begin")
PersistedActions.wrap(M, "resolveBattle", {nilFailure=true})
return M
