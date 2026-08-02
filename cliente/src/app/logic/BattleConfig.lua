-- Numeros de design do combate automatico 6x6. Views nao devem definir
-- coeficientes de balanceamento diretamente.
local M = {
    teamSize = 6,
    maxRounds = 20,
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
    combatHpMultiplier = 1.5,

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

return M
