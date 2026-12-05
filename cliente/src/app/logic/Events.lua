--[[
Events.lua

Definições e lógica dos 3 minijogos de evento (roleta, ovos com martelo, achar
o prêmio), mais o crédito de recompensa compartilhado (usado também pelo login
diário). Referência estrutural: categoria `activity` do jogo-fonte (201 telas
de evento/login). As tabelas de prêmio são calibradas pra economia deste
protótipo (moedas/diamante/stamina/baús já usados no resto do jogo) -- os
minijogos específicos (roleta/ovos) não têm config numérica extraída da
engenharia reversa, então os pesos abaixo são de design, não copiados.
]]

local M = {}
local StateService = require("app.services.StateService")
local EventMissions = require("app.logic.EventMissions")

-- ############################################################
-- Crédito de recompensa (fonte única -- login e eventos usam)
-- ############################################################
-- reward = { kind = "coin"|"diamond"|"energy"|"item", amount = n, item = "chave" }
local function validReward(reward)
    if type(reward) ~= "table" then return false end
    local amount = tonumber(reward.amount or 1)
    if not amount or amount ~= amount or amount <= 0 then return false end
    if reward.kind == "item" then
        return type(reward.item) == "string" and reward.item ~= ""
    end
    return reward.kind == "coin" or reward.kind == "diamond" or reward.kind == "energy"
end

function M.applyReward(shared, reward, deferSave)
    if not validReward(reward) then return false end
    local amount = math.floor(tonumber(reward.amount or 1))
    if reward.kind == "coin" then
        shared.playerCurrency.coin = shared.playerCurrency.coin + amount
    elseif reward.kind == "diamond" then
        shared.playerCurrency.diamond = shared.playerCurrency.diamond + amount
    elseif reward.kind == "energy" then
        shared.playerCurrency.energy = shared.playerCurrency.energy + amount
    elseif reward.kind == "item" then
        local EquipmentInstances = require("app.logic.EquipmentInstances")
        if not EquipmentInstances.grant(shared, reward.item, amount) then
            shared.inventory[reward.item] = (shared.inventory[reward.item] or 0) + amount
        end
    end
    if not deferSave then shared.save() end
    return true
end

function M.applyRewards(shared, rewards, deferSave)
    if type(rewards) ~= "table" then return false end
    for _, reward in ipairs(rewards) do
        if not validReward(reward) then return false end
    end
    for _, reward in ipairs(rewards) do
        M.applyReward(shared, reward, true)
    end
    if not deferSave then shared.save() end
    return true
end

-- sorteio ponderado numa lista de prêmios (campo .weight, default 1)
function M.weightedPick(prizes)
    if type(prizes) ~= "table" or #prizes == 0 then return nil end
    local total = 0
    for _, p in ipairs(prizes) do total = total + math.max(0, tonumber(p.weight) or 1) end
    if total <= 0 then return nil end
    local roll = math.random() * total
    local acc = 0
    for i, p in ipairs(prizes) do
        acc = acc + math.max(0, tonumber(p.weight) or 1)
        if roll <= acc then return p, i end
    end
    return prizes[#prizes], #prizes
end

-- ############################################################
-- Tentativas grátis por dia (resetam quando a data real muda)
-- ############################################################
M.FREE_PER_DAY = { roulette = 1, eggs = 3, find = 1, rps = 5,
    dice = 3, hammer = 3, luckycat = 1, treasure = 1, hilo = 5 }
M.EXTRA_COST   = { roulette = 20, eggs = 15, find = 30, rps = 5,
    dice = 10, hammer = 15, luckycat = 25, treasure = 30, hilo = 5 } -- diamantes por tentativa extra

local function ensureEventKey(shared, key)
    shared.eventState[key] = shared.eventState[key] or { used = 0 }
end

-- reseta as tentativas se virou o dia
function M.ensureDay(shared)
    local today = os.date("%Y-%m-%d")
    for key, _ in pairs(M.FREE_PER_DAY) do ensureEventKey(shared, key) end
    if shared.eventState.date ~= today then
        shared.eventState.date = today
        for key, _ in pairs(M.FREE_PER_DAY) do
            shared.eventState[key].used = 0
        end
        shared.save()
    end
end

-- quantas tentativas grátis restam pra um evento
function M.freeLeft(shared, key)
    if M.FREE_PER_DAY[key] == nil then return 0 end
    ensureEventKey(shared, key)
    local reserved = shared._pendingEventAttempt
        and shared._pendingEventAttempt.key == key
        and shared._pendingEventAttempt.free and 1 or 0
    return math.max(0, M.FREE_PER_DAY[key] - shared.eventState[key].used - reserved)
end

-- Reserva uma tentativa sem alterar o estado persistido. A cena chama
-- commitAttempt ao definir o resultado; tentativa e premio sao salvos juntos.
function M.spendAttempt(shared, key, confirmedPaid)
    if M.FREE_PER_DAY[key] == nil or M.EXTRA_COST[key] == nil then
        return false, false, "unknown_event"
    end
    if shared._pendingEventAttempt then
        return false, false, "attempt_pending"
    end
    if M.freeLeft(shared, key) > 0 then
        shared._pendingEventAttempt = { key = key, free = true, cost = 0 }
        return true, true
    end
    local cost = M.EXTRA_COST[key]
    if shared.playerCurrency.diamond < cost then
        return false, false, "currency", cost
    end
    if confirmedPaid ~= true then
        return false, false, "confirmation_required", cost
    end
    shared._pendingEventAttempt = { key = key, free = false, cost = cost }
    return true, false
end

function M.commitAttempt(shared, reward)
    local pending = shared._pendingEventAttempt
    if not pending then return false, "no_pending_attempt" end
    if reward and not validReward(reward) then return false, "invalid_reward" end

    local eventState = shared.eventState[pending.key]
    if not eventState then return false, "unknown_event" end
    if not pending.free then
        if shared.playerCurrency.diamond < pending.cost then return false, "currency" end
        StateService.spendCurrency(shared, "diamond", pending.cost)
    end
    eventState.used = eventState.used + 1
    if reward then M.applyReward(shared, reward, true) end
    local missionRewards = EventMissions.recordAttempt(shared, pending.key)
    shared._pendingEventAttempt = nil
    shared.save()
    return true, missionRewards
end

function M.cancelAttempt(shared)
    shared._pendingEventAttempt = nil
end

-- ############################################################
-- Tabelas de prêmio
-- ############################################################

-- Roleta: 8 fatias (o desenho da roda usa exatamente estas, na ordem)
M.ROULETTE_PRIZES = {
    { kind = "coin",    amount = 5000,           weight = 30, label = "5.000\nmoedas" },
    { kind = "energy",  amount = 50,             weight = 20, label = "50\nstamina" },
    { kind = "diamond", amount = 20,             weight = 15, label = "20\ndiamantes" },
    { kind = "coin",    amount = 20000,          weight = 12, label = "20.000\nmoedas" },
    { kind = "item",    item = "stamina_1",   amount = 1, weight = 10, label = "Poção\nStamina" },
    { kind = "diamond", amount = 50,             weight = 6,  label = "50\ndiamantes" },
    { kind = "item",    item = "stone_purple1", amount = 1, weight = 4,  label = "Pedra\nRoxa" },
    { kind = "diamond", amount = 100,            weight = 3,  label = "100\ndiamantes" },
}

-- Ovos: prêmio sorteado por ovo quebrado
M.EGG_PRIZES = {
    { kind = "coin",    amount = 3000,           weight = 30, label = "3.000 moedas" },
    { kind = "energy",  amount = 40,             weight = 22, label = "40 stamina" },
    { kind = "diamond", amount = 15,             weight = 20, label = "15 diamantes" },
    { kind = "coin",    amount = 10000,          weight = 14, label = "10.000 moedas" },
    { kind = "diamond", amount = 40,             weight = 9,  label = "40 diamantes" },
    { kind = "item",    item = "xp_big",       amount = 1, weight = 5,  label = "Essência de XP (Grande)" },
}

-- Achar o prêmio: 1 caixa premiada (grande) + 2 de consolação
M.FIND_GRAND       = { kind = "diamond", amount = 100,  label = "100 diamantes!" }
M.FIND_CONSOLATION = { kind = "coin",    amount = 5000, label = "5.000 moedas" }

-- ############################################################
-- EVENTOS NOVOS (2026-07-11) -- reusam assets já existentes (op_coin/diamond,
-- chest_bronze, icon_lucky_cat, glow_sparkle, fx_destruction). Números de DESIGN,
-- calibrados na mesma escala dos minijogos acima; não mexem em economia global.
-- ############################################################

-- 1) DADOS: o jogador e a "casa" rolam 2d6. Ganha quem tiver a maior soma.
--    Prêmio proporcional à soma; empate devolve consolação.
M.DICE = {
    perPip = 1200,        -- moedas por ponto da soma quando VENCE
    tieCoin = 3000,       -- empate
    bonusDouble = 6000,   -- bônus se tirar dupla (dois dados iguais)
    loseConsolation = 1000,
}
function M.diceRoll()
    return math.random(1, 6), math.random(1, 6)
end
-- resolve uma rodada de dados. Devolve (resultado, reward) onde resultado é
-- "win"|"tie"|"lose" e reward é uma tabela {kind,amount,label} pra applyReward.
function M.diceResolve(a1, a2, h1, h2)
    local ps, hs = a1 + a2, h1 + h2
    local isDouble = (a1 == a2)
    if ps > hs then
        local amt = ps * M.DICE.perPip + (isDouble and M.DICE.bonusDouble or 0)
        return "win", { kind = "coin", amount = amt, label = amt .. " moedas" }
    elseif ps == hs then
        return "tie", { kind = "coin", amount = M.DICE.tieCoin, label = M.DICE.tieCoin .. " moedas" }
    else
        return "lose", { kind = "coin", amount = M.DICE.loseConsolation, label = M.DICE.loseConsolation .. " moedas" }
    end
end

-- 2) MARTELO (whack): N alvos aparecem, o jogador esmaga UM. Prêmio sorteado.
M.HAMMER_TARGETS = 6
M.HAMMER_PRIZES = {
    { kind = "coin",    amount = 4000,          weight = 30, label = "4.000 moedas" },
    { kind = "energy",  amount = 45,            weight = 22, label = "45 stamina" },
    { kind = "diamond", amount = 18,            weight = 20, label = "18 diamantes" },
    { kind = "coin",    amount = 12000,         weight = 14, label = "12.000 moedas" },
    { kind = "diamond", amount = 45,            weight = 9,  label = "45 diamantes" },
    { kind = "item",    item = "xp_big",     amount = 1, weight = 5,  label = "Essência de XP (Grande)" },
}

-- 3) GATO DA SORTE (maneki-neko): toca o gato, recebe uma "fortuna" aleatória.
M.LUCKYCAT_PRIZES = {
    { kind = "coin",    amount = 8000,          weight = 28, label = "Boa sorte: 8.000 moedas" },
    { kind = "diamond", amount = 30,            weight = 22, label = "Fortuna: 30 diamantes" },
    { kind = "energy",  amount = 60,            weight = 20, label = "Vigor: 60 stamina" },
    { kind = "item",    item = "stamina_2",  amount = 1, weight = 14, label = "Poção de Stamina (média)" },
    { kind = "diamond", amount = 80,            weight = 10, label = "Grande fortuna: 80 diamantes" },
    { kind = "item",    item = "stone_purple1", amount = 1, weight = 6, label = "Pedra Roxa" },
}

-- 4) CAÇA AO TESOURO (press-your-luck): abre baús em sequência; cada baú soma
--    moedas crescentes, mas há chance crescente de BOMBA que zera a rodada.
--    Parar a qualquer momento garante o acumulado. Config de design:
M.TREASURE = {
    base = 2500,            -- moedas do 1º baú
    growth = 1.7,           -- multiplicador por baú aberto
    bombChanceStart = 0.08, -- chance de bomba no 1º baú
    bombChanceGrowth = 0.09,-- +chance por baú
    maxChests = 6,          -- teto de baús na rodada
}
-- chance de bomba no baú de índice i (1-based)
function M.treasureBombChance(i)
    return math.min(0.85, M.TREASURE.bombChanceStart + (i - 1) * M.TREASURE.bombChanceGrowth)
end
-- moedas do baú de índice i
function M.treasureChestValue(i)
    return math.floor(M.TREASURE.base * (M.TREASURE.growth ^ (i - 1)))
end

-- 5) MAIOR OU MENOR (hi-lo): carta de 1..13; adivinhe se a próxima é maior ou
--    menor. Acertar multiplica o pote; errar zera. Sacar garante o pote.
M.HILO = {
    startPot = 2500,
    winMult = 1.8,     -- pote × 1.8 a cada acerto
    maxStreak = 6,
    cardMin = 1, cardMax = 13,
}
function M.hiloCard()
    return math.random(M.HILO.cardMin, M.HILO.cardMax)
end

function M.hiloGuess(currentCard, nextCard, higher)
    currentCard = tonumber(currentCard)
    nextCard = tonumber(nextCard)
    if not currentCard or not nextCard then return false end
    if nextCard == currentCard then return true end
    if higher then return nextCard > currentCard end
    return nextCard < currentCard
end

-- Texto de orientacao derivado das mesmas tabelas que pagam a recompensa.
-- Cenas apenas apresentam este contrato; valores nunca sao redigitados nelas.
M.PRESENTATION = {
    dice = { rule = "Maior soma vence; uma dupla acrescenta bonus." },
    hammer = { rule = "Escolha um bau: cada martelada revela um premio." },
    luckycat = { rule = "Toque no gato uma vez para receber uma fortuna." },
    treasure = { rule = "Abra para aumentar o pote ou saque antes da bomba." },
    hilo = { rule = "Adivinhe se a proxima carta sera maior ou menor." },
}

local function rewardLabel(reward)
    local amount = tostring(math.floor(tonumber(reward.amount) or 1))
    if reward.kind == "coin" then return amount .. " moedas" end
    if reward.kind == "diamond" then return amount .. " diamantes" end
    if reward.kind == "energy" then return amount .. " stamina" end
    return reward.label or ((reward.item or "item") .. " x" .. amount)
end

local function uniqueRewardLabels(prizes)
    local out, seen = {}, {}
    for _, prize in ipairs(prizes or {}) do
        local label = rewardLabel(prize):gsub("\n", " ")
        if not seen[label] then seen[label] = true; out[#out + 1] = label end
    end
    return out
end

function M.presentationFor(key)
    local definition = M.PRESENTATION[key]
    if not definition then return nil end
    local prizes = {}
    if key == "dice" then
        local maximum = 12 * M.DICE.perPip + M.DICE.bonusDouble
        prizes = { M.DICE.loseConsolation .. " a " .. maximum .. " moedas" }
    elseif key == "hammer" then
        prizes = uniqueRewardLabels(M.HAMMER_PRIZES)
    elseif key == "luckycat" then
        prizes = uniqueRewardLabels(M.LUCKYCAT_PRIZES)
    elseif key == "treasure" then
        for index = 1, M.TREASURE.maxChests do
            prizes[#prizes + 1] = M.treasureChestValue(index) .. " moedas"
        end
    elseif key == "hilo" then
        prizes = { "pote inicial " .. M.HILO.startPot .. " moedas",
            "ate " .. M.HILO.maxStreak .. " acertos" }
    end
    return { rule = definition.rule, prizes = prizes }
end


local PersistedActions = require("app.services.PersistedActions")
PersistedActions.wrap(M, "applyReward", {deferArgument=2})
PersistedActions.wrap(M, "applyRewards", {deferArgument=2})
PersistedActions.wrap(M, "ensureDay")
PersistedActions.wrap(M, "commitAttempt")
return M
