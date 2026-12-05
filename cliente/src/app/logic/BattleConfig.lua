-- Numeros de design do combate automatico 6x6. Views nao devem definir
-- coeficientes de balanceamento diretamente.
local M = {
    teamSize = 6,
    -- Subiu de 20 para 32 junto com combatHpMultiplier = 3.0. Medido: com HP x3
    -- e teto 20, 95% das lutas de chefe batiam no limite e eram decididas por
    -- comparacao de vida em vez de terminarem de verdade (duracao real: 22,9).
    maxRounds = 32,
    actionInterval = 1.65,
    fastActionInterval = 0.75,
    feedbackDuration = 1.45,
    cinematicActionInterval = 4.65,
    cinematicFastActionInterval = 4.65,
    cinematicFeedbackDuration = 4.25,

    -- Quais acoes tiram a camera do palco e vao para a cinematica de tela cheia.
    -- Com os personagens grandes no palco (BattleStage), mandar TODO ataque para
    -- a cinematica escondia justamente a luta entre eles: ataque comum e carga
    -- resolvem no palco, a ultimate continua ganhando a apresentacao dedicada.
    -- Por aqui da pra devolver qualquer acao para a cinematica.
    cinematicActions = { ultimate = true },

    -- O HP de ficha deixava alvos morrerem sob foco de seis atacantes antes
    -- de completar o ciclo de SP. Este multiplicador vale igualmente para
    -- jogadores, IA e chefes e nao altera o poder relativo das equipes.
    -- 2026-08-03: de 1.5 para 3.0. A telemetria mostrou que 71,5% das mortes
    -- aconteciam entre as rodadas 2 e 4 e a partida media durava 7,2 rodadas,
    -- curto demais para qualquer mecanica de acumulo pagar o investimento.
    -- Com 3.0 a partida vai para ~12,5 rodadas. Vale igual para jogador, IA e chefe.
    combatHpMultiplier = 3.0,

    -- SP inicial de toda unidade, aplicado depois de CharacterKits.prepareBattle
    -- para também cobrir kits com custo de ultimate personalizado.
    -- Estava em 90 (valor de TESTE, a 10 SP da ultimate): com maxSp 100 os dois
    -- times soltavam ultimate já na rodada 2 e o combate virava só cinemática.
    -- Com 0, a ultimate chega por volta da 4ª ação (24 + 24 + 34 de spPerCharged).
    -- Pra voltar ao modo de teste rápido é só devolver 90 aqui.
    initialSp = 50,
    initialSpRatio = 0.50,

    basicRatio = 100,
    chargedRatio = 165,
    chargeMax = 100,
    chargePerBasic = 50,
    spPerBasic = 24,
    spPerCharged = 34,
    spWhenHit = 10,
    maxDirectDamagePct = 0.55,
    quickFightPower = 90000,
    quickRewards = { coinBase = 500, coinPerRound = 50, xpBase = 300, xpPerRound = 40 },
    statusCosts = { devilContract = { charged = .08, ultimate = .15 }, giftTrap = .12 },

    formationRowOrder = { "front", "back" },
    formationRows = {
        front = {
            label = "FRENTE",
            firstSlot = 1,
            lastSlot = 3,
            effectText = "ALVO PRIORITARIO - PROTEGE A RETAGUARDA",
        },
        back = {
            label = "RETAGUARDA",
            firstSlot = 4,
            lastSlot = 6,
            effectText = "PROTEGIDA ENQUANTO A FRENTE RESISTIR",
        },
    },

    enemy = {
        minDifficulty = 0.55,
        maxDifficulty = 1.75,
        minStatScale = 0.05,
        maxStatScale = 20.0,
        bossMinionDifficultyFactor = 0.73,
        normal = { hp = 0.88, atk = 0.66, defPhysical = 0.80, defMagical = 0.80 },
        boss = { hp = 0.94, atk = 0.69, defPhysical = 0.87, defMagical = 0.87 },
    },

    ai = {
        lowHealthPct = 0.38,
        criticalHealthPct = 0.22,
        assassinAnyRow = true,
    },

    bossPhases = {
        { phase = 2, hpPct = 0.60, atkBuff = 0.12, critBuff = 0.08, spGain = 20 },
        { phase = 3, hpPct = 0.30, atkBuff = 0.20, critBuff = 0.12, spGain = 35 },
    },
}

function M.rowForSlot(slot)
    slot = tonumber(slot) or 1
    for _, key in ipairs(M.formationRowOrder) do
        local row = M.formationRows[key]
        if slot >= row.firstSlot and slot <= row.lastSlot then return key end
    end
    return "front"
end

function M.isFrontSlot(slot)
    return M.rowForSlot(slot) == "front"
end

function M.pairedFormationSlot(slot)
    local front = M.formationRows.front
    local back = M.formationRows.back
    if M.rowForSlot(slot) == "front" then
        return back.firstSlot + (slot - front.firstSlot)
    end
    return front.firstSlot + (slot - back.firstSlot)
end

return M
