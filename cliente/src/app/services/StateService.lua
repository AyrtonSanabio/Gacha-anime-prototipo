-- Fronteira entre telas e o estado persistente.
--
-- Cenas podem ler o estado para renderizar, mas alteracoes persistentes devem
-- passar por este modulo. Isso mantem validacao e politica de save fora da UI.
local M = {}
local PlayerStatistics = require("app.logic.PlayerStatistics")

local CURRENCIES = {
    coin = true,
    diamond = true,
    energy = true,
    food = true,
}

local function currencyTable(state)
    assert(type(state) == "table", "estado ausente")
    state.playerCurrency = state.playerCurrency or {}
    return state.playerCurrency
end

function M.commit(state)
    assert(type(state) == "table", "estado ausente")
    assert(type(state.save) == "function", "estado sem persistencia")
    state.save()
    return true
end

function M.balance(state, currency)
    assert(CURRENCIES[currency], "moeda invalida: " .. tostring(currency))
    return tonumber(currencyTable(state)[currency]) or 0
end

function M.addCurrency(state, currency, amount)
    assert(CURRENCIES[currency], "moeda invalida: " .. tostring(currency))
    amount = assert(tonumber(amount), "valor de moeda invalido")
    local currencies = currencyTable(state)
    currencies[currency] = math.max(0, (tonumber(currencies[currency]) or 0) + amount)
    return currencies[currency]
end

function M.canAfford(state, currency, amount)
    amount = assert(tonumber(amount), "custo invalido")
    return amount >= 0 and M.balance(state, currency) >= amount
end

function M.spendCurrency(state, currency, amount)
    amount = assert(tonumber(amount), "custo invalido")
    if amount < 0 or not M.canAfford(state, currency, amount) then return false end
    M.addCurrency(state, currency, -amount)
    PlayerStatistics.recordResourceSpent(state, currency, amount)
    return true
end

function M.transaction(state, mutate)
    assert(type(mutate) == "function", "mutacao ausente")
    local ok, result, extra = pcall(mutate, state)
    if not ok then error(result, 2) end
    if result == false then return false, extra end
    M.commit(state)
    return true, result, extra
end

function M.selfTest()
    local saves = 0
    local state = {
        playerCurrency = { coin = 10, diamond = 5 },
        save = function() saves = saves + 1 end,
    }
    assert(M.addCurrency(state, "coin", 7) == 17)
    assert(M.spendCurrency(state, "coin", 12) and state.playerCurrency.coin == 5)
    assert(state.statistics.resourcesSpent.coin == 12)
    assert(not M.spendCurrency(state, "diamond", 6) and state.playerCurrency.diamond == 5)
    assert(M.transaction(state, function(s) M.addCurrency(s, "diamond", 2) end))
    assert(saves == 1 and state.playerCurrency.diamond == 7)
    return true
end

return M
