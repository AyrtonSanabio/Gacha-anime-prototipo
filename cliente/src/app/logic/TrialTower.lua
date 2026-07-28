--[[
TrialTower.lua

Lógica da Torre de Desafio (espec §7): andares sequenciais cada vez mais fortes.
Vença o andar (poder da equipe vs poder do andar) pra subir e ganhar recompensa.
Andar atual + melhor andar + marcos resgatados moram em shared.trialTower.

CONSERVADOR COM ECONOMIA: a recompensa por andar mantém a curva que a cena já
usava (moedas por andar). Os MARCOS a cada 10 andares dão itens/xp (não mexo no
bônus de diamante a cada 5 andares que a cena já tinha -- pra não alterar economia
existente). Inimigos escalam pela mesma fórmula de poder.
]]

local M = {}

M.BOSS_EVERY = 10  -- andares múltiplos de 10 são "chefes" (mais difíceis)
M.DIAMOND_EVERY = 5
M.DIAMOND_BONUS = 20

-- poder-alvo do andar (curva crescente). Chefe (múltiplo de 10) ganha +35%.
function M.floorPower(floor)
    floor = math.max(1, math.floor(tonumber(floor) or 1))
    local base = math.floor(9000 * (floor ^ 1.18))
    if floor % M.BOSS_EVERY == 0 then base = math.floor(base * 1.35) end
    return base
end

function M.isBossFloor(floor)
    floor = math.max(1, math.floor(tonumber(floor) or 1))
    return floor % M.BOSS_EVERY == 0
end

-- recompensa em moedas por limpar o andar (mesma curva da cena original)
function M.floorCoinReward(floor)
    floor = math.max(1, math.floor(tonumber(floor) or 1))
    return 2000 + floor * 800
end

-- marcos a cada 10 andares -> item/xp único (Events.applyReward)
M.MILESTONES = {
    { floor = 10,  reward = { kind = "item", item = "xp_big",    amount = 2, label = "2x XP Grande" } },
    { floor = 20,  reward = { kind = "item", item = "xp_giant",  amount = 1, label = "XP Gigante" } },
    { floor = 30,  reward = { kind = "item", item = "stamina_2", amount = 3, label = "3x Stamina média" } },
    { floor = 50,  reward = { kind = "item", item = "xp_ultra",  amount = 1, label = "XP Ultra" } },
    { floor = 75,  reward = { kind = "coin", amount = 500000,           label = "500.000 moedas" } },
    { floor = 100, reward = { kind = "item", item = "xp_ultra",  amount = 3, label = "3x XP Ultra" } },
}

function M.ensure(shared)
    shared.trialTower = shared.trialTower or {}
    local t = shared.trialTower
    t.floor = math.max(1, math.floor(tonumber(t.floor) or 1))
    t.best = math.max(t.best or 1, t.floor)
    t.milestonesClaimed = t.milestonesClaimed or {}
    return t
end

-- tenta subir o andar atual com o poder da equipe. Devolve
-- { won, floor, coin, diamondBonus, milestone } -- milestone = índice do marco
-- recém-liberado (ou nil). Avanco e recompensas sao creditados antes do mesmo
-- save, evitando andar consumido sem premio se o app fechar no meio.
function M.challenge(shared, teamPower)
    M.ensure(shared)
    if type(teamPower) ~= "number" or teamPower ~= teamPower or teamPower < 0 then
        return { won = false, floor = shared.trialTower.floor, invalid = true }
    end
    local floor = shared.trialTower.floor
    local fp = M.floorPower(floor)
    if teamPower < fp then
        return { won = false, floor = floor, needed = fp }
    end
    shared.trialTower.floor = floor + 1
    shared.trialTower.best = math.max(shared.trialTower.best or 1, floor + 1)

    local coin = M.floorCoinReward(floor)
    local diamondBonus = floor % M.DIAMOND_EVERY == 0 and M.DIAMOND_BONUS or 0
    shared.playerCurrency.coin = shared.playerCurrency.coin + coin
    shared.playerCurrency.diamond = shared.playerCurrency.diamond + diamondBonus

    -- marco recém-alcançado (o andar RECÉM-limpo)
    local milestoneIdx
    for i, ms in ipairs(M.MILESTONES) do
        if ms.floor == floor and not shared.trialTower.milestonesClaimed[i] then
            require("app.logic.Events").applyReward(shared, ms.reward, true)
            shared.trialTower.milestonesClaimed[i] = true
            milestoneIdx = i
        end
    end
    shared.save()
    return { won = true, floor = floor, coin = coin, diamondBonus = diamondBonus,
        isBoss = M.isBossFloor(floor), milestone = milestoneIdx }
end

-- próximo marco ainda não alcançado (pra mostrar a meta)
function M.nextMilestone(shared)
    local floor = shared.trialTower.floor
    for i, ms in ipairs(M.MILESTONES) do
        if ms.floor >= floor then return i, ms end
    end
    return nil
end

function M.selfTest()
    print("=== TrialTower.selfTest ===")
    print("poder andar 1,5,10(chefe),20(chefe):",
        M.floorPower(1), M.floorPower(5), M.floorPower(10), M.floorPower(20))
    local shared = {
        trialTower = { floor = 9, best = 9, milestonesClaimed = {} },
        playerCurrency = { coin = 0 }, inventory = {},
        save = function() end,
    }
    -- poder alto o suficiente pra passar o andar 9 e o 10 (chefe/marco)
    local r9 = M.challenge(shared, M.floorPower(9))
    print(string.format("andar 9: won=%s coin=%d -> floor agora %d", tostring(r9.won), r9.coin or -1, shared.trialTower.floor))
    local r10 = M.challenge(shared, M.floorPower(10))
    print(string.format("andar 10 (chefe): won=%s isBoss=%s milestone=%s xp_big no inv=%s",
        tostring(r10.won), tostring(r10.isBoss), tostring(r10.milestone), tostring(shared.inventory.xp_big)))
    local fail = M.challenge(shared, 1)
    print("andar 11 com poder 1: won=", fail.won, " precisa=", fail.needed)
    print("=== fim ===")
end

if not cc and (arg or _G.arg == nil) then
    M.selfTest()
end

return M
