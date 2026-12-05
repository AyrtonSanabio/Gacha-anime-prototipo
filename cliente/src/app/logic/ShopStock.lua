--[[
ShopStock.lua

Loja com REFRESH (números reais do jogo-fonte, seção 8 da eng. reversa):
- a loja mostra um subconjunto rolado do catálogo;
- até 20 refreshes/dia, custo crescente em diamante: 20/30/50/50/80/80/100
  (a última faixa repete 100);
- reseta e re-rola sozinho quando a data real muda.

Estado em shared.shopStock = { date, count, items = { chaves } }.
]]

local M = {}
local StateService = require("app.services.StateService")

M.REFRESH_COSTS = { 20, 30, 50, 50, 80, 80, 100 }
M.SLOTS = 12
M.MAX_REFRESHES = 20

function M.refreshCost(count)
    count = math.max(0, math.floor(tonumber(count) or 0))
    if count >= M.MAX_REFRESHES then return nil end
    return M.REFRESH_COSTS[count + 1] or 100
end

local function reroll(shared, ITEMS)
    local idx = {}
    for i = 1, #ITEMS do idx[i] = i end
    for i = #idx, 2, -1 do
        local j = math.random(i)
        idx[i], idx[j] = idx[j], idx[i]
    end
    local picked = {}
    for i = 1, math.min(M.SLOTS, #idx) do
        picked[i] = ITEMS[idx[i]].key
    end
    shared.shopStock.items = picked
    shared.save()
end
M.reroll = reroll

-- reseta/re-rola na virada do dia (ou se ainda não tem estoque)
function M.ensureDay(shared, ITEMS)
    local today = os.date("%Y-%m-%d")
    if shared.shopStock.date ~= today or not shared.shopStock.items or #shared.shopStock.items == 0 then
        shared.shopStock.date = today
        shared.shopStock.count = 0
        reroll(shared, ITEMS)
    end
end

-- refresh manual: cobra diamante e re-rola. Devolve (ok, custo).
function M.doRefresh(shared, ITEMS)
    if (shared.shopStock.count or 0) >= M.MAX_REFRESHES then
        return false, nil, "limit"
    end
    local cost = M.refreshCost(shared.shopStock.count)
    if shared.playerCurrency.diamond < cost then
        return false, cost, "currency"
    end
    StateService.spendCurrency(shared, "diamond", cost)
    shared.shopStock.count = shared.shopStock.count + 1
    reroll(shared, ITEMS)
    return true, cost
end


local PersistedActions = require("app.services.PersistedActions")
PersistedActions.wrap(M, "reroll")
PersistedActions.wrap(M, "ensureDay")
PersistedActions.wrap(M, "doRefresh")
return M
