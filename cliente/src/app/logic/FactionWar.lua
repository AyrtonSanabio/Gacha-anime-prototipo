--[[
FactionWar.lua

Guerra de facções / 国战 (warfare_config.txt, seção 11 da eng. reversa):
- NPC guardião fixo (id 1793), respawn custa 500 de suprimento;
- suprimento inicial 6000; comprar 1000 de suprimento custa 100 diamantes;
- vitória de jogador dá honra base; recompensa de abate ESCALA por faixa de
  kills: 1 kill = 300 honra ... 501+ = 50 honra/kill;
- evento roda quarta e sábado 20:00 por 900s (15 min) -- aqui, como não há
  relógio de servidor, é jogável a qualquer hora (limitação conhecida do protótipo).
]]

local M = {}
local PlayerStatistics = require("app.logic.PlayerStatistics")

M.GUARDIAN_ID = 1793
M.RESPAWN_COST = 500                -- suprimento gasto por ataque (respawn do guardião)
M.SUPPLY_BUY_AMOUNT = 1000          -- suprimento comprado
M.SUPPLY_BUY_COST_DIAMOND = 100
M.START_SUPPLY = 6000

-- honra por abate, por faixa de kills (real: 1 kill 300 -> 501+ 50/kill)
function M.killHonor(kills)
    if kills <= 10 then return 300
    elseif kills <= 50 then return 200
    elseif kills <= 100 then return 150
    elseif kills <= 200 then return 100
    elseif kills <= 500 then return 75
    else return 50 end
end

-- ataca o guardião: gasta suprimento, +1 kill, ganha honra da faixa atual.
-- Devolve (ok, honraGanha/motivo).
function M.attack(state)
    if (state.supply or 0) < M.RESPAWN_COST then
        return false, "suprimento insuficiente"
    end
    state.supply = state.supply - M.RESPAWN_COST
    state.kills = (state.kills or 0) + 1
    local h = M.killHonor(state.kills)
    state.honor = (state.honor or 0) + h
    return true, h
end

-- compra suprimento com diamante. Devolve (ok, custo).
function M.buySupply(state, playerCurrency, accountState)
    if playerCurrency.diamond < M.SUPPLY_BUY_COST_DIAMOND then
        return false, M.SUPPLY_BUY_COST_DIAMOND
    end
    playerCurrency.diamond = playerCurrency.diamond - M.SUPPLY_BUY_COST_DIAMOND
    if accountState then
        PlayerStatistics.recordResourceSpent(accountState, "diamond",
            M.SUPPLY_BUY_COST_DIAMOND)
    end
    state.supply = (state.supply or 0) + M.SUPPLY_BUY_AMOUNT
    return true, M.SUPPLY_BUY_COST_DIAMOND
end

return M
