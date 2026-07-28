--[[
WorldBoss.lua

Lógica do World Boss (espec §6): chefe compartilhado com HP enorme que reseta
por dia; cada ataque tira HP proporcional ao poder da equipe. Além do reset
diário, guarda o DANO ACUMULADO (lifetime) e libera MARCOS de recompensa única
conforme o total sobe -- progressão de longo prazo.

CONSERVADOR COM ECONOMIA: os marcos dão moedas/itens/xp (nada de diamante nem
mudança de gacha/pity/preço). bossHp/attacksToday moram em shared.worldBoss e
resetam por data; totalDamage/milestonesClaimed acumulam.
]]

local M = {}

M.BOSS_MAX = 50000000
M.FREE_ATTACKS = 5
M.KILL_BONUS_COIN = 200000

-- marcos de DANO ACUMULADO (lifetime) -> recompensa única (Events.applyReward)
M.MILESTONES = {
    { dmg = 5000000,   reward = { kind = "coin",   amount = 100000,          label = "100.000 moedas" } },
    { dmg = 20000000,  reward = { kind = "item",   item = "xp_giant", amount = 1, label = "XP Gigante" } },
    { dmg = 50000000,  reward = { kind = "coin",   amount = 400000,          label = "400.000 moedas" } },
    { dmg = 120000000, reward = { kind = "item",   item = "stamina_3", amount = 2, label = "2x Stamina (grande)" } },
    { dmg = 300000000, reward = { kind = "item",   item = "xp_ultra", amount = 1, label = "XP Ultra" } },
}

-- reset diário do HP e dos ataques grátis (por data real)
function M.ensureDay(shared)
    local today = os.date("%Y-%m-%d")
    local wb = shared.worldBoss
    wb.totalDamage = wb.totalDamage or 0
    wb.milestonesClaimed = wb.milestonesClaimed or {}
    if wb.date ~= today then
        wb.date = today
        wb.bossHp = M.BOSS_MAX
        wb.attacksToday = 0
        shared.save()
    end
end

function M.attacksLeft(shared)
    return math.max(0, M.FREE_ATTACKS - (shared.worldBoss.attacksToday or 0))
end

-- aplica um ataque: tira HP do boss, credita dano acumulado, devolve
-- { dmg, coin, bonus, killed }. Tentativa, dano e moedas sao persistidos na
-- mesma transacao para nao gastar o ataque sem entregar a recompensa.
function M.attack(shared, teamPower)
    local wb = shared.worldBoss
    if wb.bossHp <= 0 then return nil, "dead" end
    if M.attacksLeft(shared) <= 0 then return nil, "no_attacks" end
    if type(teamPower) ~= "number" or teamPower ~= teamPower or teamPower <= 0 then
        return nil, "invalid_power"
    end
    wb.attacksToday = (wb.attacksToday or 0) + 1
    local dmg = math.max(1, math.floor(teamPower * (0.8 + math.random() * 0.8)))
    dmg = math.min(dmg, math.max(0, wb.bossHp))
    wb.bossHp = math.max(0, wb.bossHp - dmg)
    wb.totalDamage = (wb.totalDamage or 0) + dmg
    local coin = math.floor(dmg / 20)
    local killed = wb.bossHp <= 0
    local bonus = killed and M.KILL_BONUS_COIN or 0
    shared.playerCurrency.coin = shared.playerCurrency.coin + coin + bonus
    shared.save()
    return { dmg = dmg, coin = coin, bonus = bonus, killed = killed }
end

-- estado dos marcos: lista { index, dmg, reward, reached, claimed }
function M.milestoneState(shared)
    local total = shared.worldBoss.totalDamage or 0
    local claimed = shared.worldBoss.milestonesClaimed or {}
    local out = {}
    for i, ms in ipairs(M.MILESTONES) do
        out[i] = { index = i, dmg = ms.dmg, reward = ms.reward,
            reached = total >= ms.dmg, claimed = claimed[i] == true }
    end
    return out
end

-- próximo marco não alcançado (pra barra de progresso), ou nil se todos batidos
function M.nextMilestone(shared)
    local total = shared.worldBoss.totalDamage or 0
    for i, ms in ipairs(M.MILESTONES) do
        if total < ms.dmg then return i, ms end
    end
    return nil
end

-- resgata um marco alcançado e não resgatado. Devolve (ok, reward).
function M.claimMilestone(shared, index)
    local ms = M.MILESTONES[index]
    if not ms then return false end
    local total = shared.worldBoss.totalDamage or 0
    shared.worldBoss.milestonesClaimed = shared.worldBoss.milestonesClaimed or {}
    if total < ms.dmg or shared.worldBoss.milestonesClaimed[index] then return false end
    require("app.logic.Events").applyReward(shared, ms.reward, true)
    shared.worldBoss.milestonesClaimed[index] = true
    shared.save()
    return true, ms.reward
end

function M.selfTest()
    print("=== WorldBoss.selfTest ===")
    local shared = {
        worldBoss = { date = "", bossHp = M.BOSS_MAX, attacksToday = 0, totalDamage = 0, milestonesClaimed = {} },
        playerCurrency = { coin = 0 }, inventory = {},
        save = function() end,
    }
    -- simula dano acumulado até bater o 1º marco
    shared.worldBoss.totalDamage = 6000000
    local st = M.milestoneState(shared)
    print("marco 1 alcancado?", st[1].reached, " marco 2?", st[2].reached)
    local ok, rw = M.claimMilestone(shared, 1)
    print("resgatou marco 1?", ok, "->", rw and rw.label, "coin agora", shared.playerCurrency.coin)
    print("resgatar de novo?", (M.claimMilestone(shared, 1)))
    local ni = M.nextMilestone(shared)
    print("proximo marco index:", ni)
    print("=== fim ===")
end

if not cc and (arg or _G.arg == nil) then
    M.selfTest()
end

return M
