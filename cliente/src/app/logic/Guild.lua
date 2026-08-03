--[[

Guild.lua

Sistemas avancados de guilda: masmorra, casa de energia (renda idle),
envelope vermelho, guerra de guildas. Numeros reais extraidos de
union_config.txt (projeto irmao gacha-engenharia-reversa,
SESSAO_COMPLETA_ENGENHARIA_REVERSA.md secao 11).

IMPORTANTE: o jogo original usa relógio de servidor (masmorra às 5h,
envelope às 19h etc.). Sem backend, este protótipo usa a data local e persiste
o reset; a hora exata do servidor continua sendo uma limitação conhecida.

]]

local M = {}
local PlayerStatistics = require("app.logic.PlayerStatistics")

-- ---------------------------------------------------------------------
-- Masmorra de guilda ("副本")
-- ---------------------------------------------------------------------
M.DUNGEON_FREE_ATTEMPTS_PER_DAY = 3 -- real (union_config.txt)
M.DUNGEON_KILL_REWARD_COIN = 50000 -- placeholder -- recompensa de abate real documentada só como "1x/mês", valor exato não capturado

-- tenta 1 vez a masmorra, consumindo 1 das tentativas gratis da sessão.
-- retorna sucesso, e a recompensa (ou motivo da falha)
function M.attemptDungeon(guildState)
    if guildState.dungeonAttemptsUsed >= M.DUNGEON_FREE_ATTEMPTS_PER_DAY then
        return false, "sem tentativas restantes"
    end
    guildState.dungeonAttemptsUsed = guildState.dungeonAttemptsUsed + 1
    -- bônus de dano especial ao boss por faixa de vida (20/40/60/80/100%,
    -- documentado no material de origem) simplificado aqui pra sucesso
    -- automático com recompensa fixa -- simular o combate golpe-a-golpe
    -- reusaria DamageFormula, mas está fora do escopo desta tela
    return true, M.DUNGEON_KILL_REWARD_COIN
end

-- ---------------------------------------------------------------------
-- Casa de energia (idle/offline gain)
-- ---------------------------------------------------------------------
M.ENERGY_SLOTS_MAX = 8 -- real
M.ENERGY_UNLOCK_COST_DIAMOND = { 0, 28, 68, 88, 188, 188, 288, 288 } -- real, custo pra desbloquear o slot N
M.ENERGY_TICK_SECONDS = 60 -- real ("tique de XP a cada 60s em tela, senão calculado por tempo decorrido")
M.ENERGY_HELP_REWARD_COIN = 20000 -- real ("ajudar outro dá 20000 de ouro")
M.ENERGY_PER_SLOT_PER_TICK = 500 -- placeholder -- valor de renda por slot/tique não documentado
-- Teto de acúmulo offline (12h de tiques). Sem teto a renda crescia com o tempo
-- real sem limite: 8 slots x 500 x 1440 tiques = 5,76M de moedas por dia parado,
-- e bastava adiantar o relógio do sistema pra gerar moeda infinita. O excedente
-- é DESCARTADO (energyLastCollect avança o período inteiro), não fica bancado.
M.ENERGY_MAX_ACCUM_TICKS = 720

-- renda idle acumulada desde a última coleta, baseada no tempo real
-- decorrido (os.time()), em "tiques" completos de 60s
function M.collectEnergyIncome(guildState, now)
    now = now or os.time()
    if not guildState.energyLastCollect then
        guildState.energyLastCollect = now
        return 0, true
    end
    local elapsed = now - guildState.energyLastCollect
    if elapsed < 0 then
        guildState.energyLastCollect = now
        return 0, true
    end
    local ticks = math.floor(elapsed / M.ENERGY_TICK_SECONDS)
    if ticks <= 0 then return 0, false end
    local paidTicks = math.min(ticks, M.ENERGY_MAX_ACCUM_TICKS)
    local income = paidTicks * guildState.energySlotsUnlocked * M.ENERGY_PER_SLOT_PER_TICK
    -- Avança o período INTEIRO (não só o pago): o que passou do teto é perdido,
    -- não fica acumulado pra próxima coleta. Preserva os segundos que ainda não
    -- completaram um tique.
    guildState.energyLastCollect = guildState.energyLastCollect + ticks * M.ENERGY_TICK_SECONDS
    return income, true
end

-- ---------------------------------------------------------------------
-- Envelope vermelho (presente/gift)
-- ---------------------------------------------------------------------
M.RED_ENVELOPE_MAX_SENDS_PER_DAY = 3 -- real
M.RED_ENVELOPE_REWARD_DIAMOND = 10 -- placeholder -- valor do resgate não documentado

-- 1 resgate por sessão (jogo real reseta às 19h/24h por relógio de
-- servidor -- ver nota de limitação no topo do arquivo)
function M.claimRedEnvelope(guildState)
    if guildState.redEnvelopeClaimed then
        return false, "já resgatado nesta sessão"
    end
    guildState.redEnvelopeClaimed = true
    return true, M.RED_ENVELOPE_REWARD_DIAMOND
end

-- ---------------------------------------------------------------------
-- Guerra de guildas ("公会战")
-- ---------------------------------------------------------------------
M.WAR_MAX_ROUNDS = 20 -- real
M.WAR_WIN_POINTS = 2 -- real
M.WAR_LOSE_POINTS = 1 -- real
M.WAR_MIN_LEVEL = 35 -- real
M.WAR_MIN_GUILD_LEVEL = 3 -- real

-- simulação única de confronto em massa (poder agregado do jogador vs poder
-- de um rival gerado) -- não chama DamageFormula golpe-a-golpe porque é um
-- confronto de guildas inteiras, não um duelo (isso é BattleScene)
function M.simulateWar(playerPower, rivalPower)
    local won = playerPower >= rivalPower
    local points = won and M.WAR_WIN_POINTS or M.WAR_LOSE_POINTS
    return won, points
end

function M.attemptWar(guildState, playerPower, rivalPower)
    guildState.warRoundsUsed = math.max(0, math.floor(tonumber(guildState.warRoundsUsed) or 0))
    if guildState.warRoundsUsed >= M.WAR_MAX_ROUNDS then
        return false, "sem rodadas restantes"
    end
    local won, points = M.simulateWar(playerPower, rivalPower)
    guildState.warRoundsUsed = guildState.warRoundsUsed + 1
    guildState.warPoints = math.max(0, math.floor(tonumber(guildState.warPoints) or 0)) + points
    return true, won, points, M.WAR_MAX_ROUNDS - guildState.warRoundsUsed
end

-- ---------------------------------------------------------------------
-- Reset diário por DATA real (masmorra + envelope)
-- ---------------------------------------------------------------------
function M.ensureDay(guildState)
    local today = os.date("%Y-%m-%d")
    local changed = false
    if guildState.warRoundsUsed == nil then
        guildState.warRoundsUsed = 0
        changed = true
    end
    if guildState.date ~= today then
        guildState.date = today
        guildState.dungeonAttemptsUsed = 0
        guildState.redEnvelopeClaimed = false
        guildState.warRoundsUsed = 0
        changed = true
    end
    return changed
end

-- custo pra desbloquear o PRÓXIMO slot da casa de energia (nil = já no máximo)
function M.unlockEnergyCost(guildState)
    local nextSlot = guildState.energySlotsUnlocked + 1
    if nextSlot > M.ENERGY_SLOTS_MAX then return nil end
    return M.ENERGY_UNLOCK_COST_DIAMOND[nextSlot] or 288
end

-- desbloqueia o próximo slot cobrando diamante. Devolve (ok, custo/motivo).
function M.unlockEnergySlot(guildState, playerCurrency, accountState)
    local cost = M.unlockEnergyCost(guildState)
    if not cost then return false, "máximo (8 slots)" end
    if playerCurrency.diamond < cost then return false, cost end
    playerCurrency.diamond = playerCurrency.diamond - cost
    if accountState then
        PlayerStatistics.recordResourceSpent(accountState, "diamond", cost)
    end
    guildState.energySlotsUnlocked = guildState.energySlotsUnlocked + 1
    return true, cost
end

function M.selfTest()
    print("== Guild.selfTest ==")
    local state = {
        dungeonAttemptsUsed = 0,
        energySlotsUnlocked = 4,
        energyLastCollect = nil,
        redEnvelopeClaimed = false,
    }
    for i = 1, 4 do
        local ok, reward = M.attemptDungeon(state)
        print(string.format("dungeon tentativa %d: ok=%s reward=%s", i, tostring(ok), tostring(reward)))
    end
    print(string.format("primeira coleta de energia (deve ser 0): %d", M.collectEnergyIncome(state)))
    local ok1, reward1 = M.claimRedEnvelope(state)
    local ok2, reward2 = M.claimRedEnvelope(state)
    print(string.format("envelope 1a vez: ok=%s reward=%s | 2a vez: ok=%s reward=%s",
        tostring(ok1), tostring(reward1), tostring(ok2), tostring(reward2)))
    local won, points = M.simulateWar(50000, 42000)
    print(string.format("guerra (jogador 50000 vs rival 42000): won=%s points=%d", tostring(won), points))
    print("== selfTest concluido ==")
end

if not cc and (arg or _G.arg == nil) then
    M.selfTest()
end

return M
