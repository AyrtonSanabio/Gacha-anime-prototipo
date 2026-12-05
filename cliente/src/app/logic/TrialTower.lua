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
local Config = require("app.logic.TrialTowerConfig")

M.BOSS_EVERY = 10  -- andares múltiplos de 10 são "chefes" (mais difíceis)
M.DIAMOND_EVERY = 5
M.DIAMOND_BONUS = 20

M.BLESSING_EVERY = 3
M.BLESSINGS = {
    { id = "fury", name = "Furia", desc = "+15% ATK na Torre", atk = 0.15 },
    { id = "precision", name = "Precisao", desc = "+8% de critico", crit = 0.08 },
    { id = "bulwark", name = "Muralha", desc = "+18% de defesa", def = 0.18 },
    { id = "vitality", name = "Vitalidade", desc = "+15% de vida", hp = 0.15 },
    { id = "reserve", name = "Reserva", desc = "+15 de SP inicial", sp = 15 },
}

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
    t.blessings = t.blessings or {}
    t.pendingBlessing = t.pendingBlessing == true
    if type(t.pendingContinuation) ~= "table" then t.pendingContinuation = nil end
    return t
end

local function copyBlessings(blessings)
    local copy = {}
    for id, stacks in pairs(blessings or {}) do
        copy[id] = math.max(0, math.floor(tonumber(stacks) or 0))
    end
    return copy
end

function M.continuationCost(floor)
    local cfg = Config.CONTINUATION
    floor = math.max(1, math.floor(tonumber(floor) or 1))
    return math.max(0, math.floor(cfg.baseCost + (floor - 1) * cfg.costPerFloor))
end

function M.activeBlessings(shared)
    local t = M.ensure(shared)
    local active = {}
    for _, blessing in ipairs(M.BLESSINGS) do
        local stacks = math.max(0, math.floor(tonumber(t.blessings[blessing.id]) or 0))
        if stacks > 0 then
            active[#active + 1] = {
                id = blessing.id, name = blessing.name, desc = blessing.desc, stacks = stacks,
            }
        end
    end
    return active
end

function M.continueAfterLoss(shared)
    local t = M.ensure(shared)
    local pending = t.pendingContinuation
    if not pending then return false, "Nenhuma continuacao pendente" end
    local cost = M.continuationCost(pending.floor)
    local diamonds = tonumber(shared.playerCurrency.diamond) or 0
    if diamonds < cost then return false, "Diamantes insuficientes" end
    shared.playerCurrency.diamond = diamonds - cost
    t.blessings = copyBlessings(pending.blessings)
    t.floor = pending.floor
    t.pendingContinuation = nil
    shared.save()
    return true, cost
end

function M.declineContinuation(shared)
    local t = M.ensure(shared)
    if not t.pendingContinuation then return false end
    t.pendingContinuation = nil
    shared.save()
    return true
end

function M.applyBlessings(shared, stats)
    local t = M.ensure(shared)
    for _, blessing in ipairs(M.BLESSINGS) do
        local stacks = tonumber(t.blessings[blessing.id] or 0)
        if stacks > 0 then
            if blessing.atk then stats.atk = stats.atk * (1 + blessing.atk * stacks) end
            if blessing.hp then stats.hp = stats.hp * (1 + blessing.hp * stacks) end
            if blessing.def then
                stats.defPhysical = stats.defPhysical * (1 + blessing.def * stacks)
                stats.defMagical = stats.defMagical * (1 + blessing.def * stacks)
            end
            if blessing.crit then stats.critRate = math.min(0.85,
                (stats.critRate or 0) + blessing.crit * stacks) end
        end
    end
    return stats
end

function M.startingSpBonus(shared)
    local t = M.ensure(shared)
    return math.min(45, (t.blessings.reserve or 0) * 15)
end

function M.chooseBlessing(shared, id)
    local t = M.ensure(shared)
    if not t.pendingBlessing then return false end
    for _, blessing in ipairs(M.BLESSINGS) do
        if blessing.id == id then
            t.blessings[id] = (t.blessings[id] or 0) + 1
            t.pendingBlessing = false
            shared.save()
            return true, blessing
        end
    end
    return false
end

function M.resolveBattle(shared, won)
    local t = M.ensure(shared)
    local floor = t.floor
    if not won then
        t.pendingContinuation = { floor = floor, blessings = copyBlessings(t.blessings) }
        t.blessings = {}
        t.pendingBlessing = false
        shared.save()
        return { won = false, floor = floor, continueCost = M.continuationCost(floor) }
    end
    t.pendingContinuation = nil
    t.floor = floor + 1
    t.best = math.max(t.best or 1, floor + 1)
    local coin = M.floorCoinReward(floor)
    local diamondBonus = floor % M.DIAMOND_EVERY == 0 and M.DIAMOND_BONUS or 0
    shared.playerCurrency.coin = shared.playerCurrency.coin + coin
    shared.playerCurrency.diamond = shared.playerCurrency.diamond + diamondBonus
    if floor % M.BLESSING_EVERY == 0 then t.pendingBlessing = true end
    local milestoneIdx
    for i, ms in ipairs(M.MILESTONES) do
        if ms.floor == floor and not t.milestonesClaimed[i] then
            require("app.logic.Events").applyReward(shared, ms.reward, true)
            t.milestonesClaimed[i] = true
            milestoneIdx = i
        end
    end
    shared.save()
    return { won = true, floor = floor, coin = coin, diamondBonus = diamondBonus,
        isBoss = M.isBossFloor(floor), milestone = milestoneIdx,
        blessing = t.pendingBlessing }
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


local PersistedActions = require("app.services.PersistedActions")
PersistedActions.wrap(M, "continueAfterLoss")
PersistedActions.wrap(M, "declineContinuation")
PersistedActions.wrap(M, "chooseBlessing")
PersistedActions.wrap(M, "resolveBattle", {nilFailure=true})
PersistedActions.wrap(M, "challenge", {nilFailure=true})
return M
