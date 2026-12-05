--[[

DamageFormula.lua

Modulo de logica pura de calculo de dano. Nenhuma dependencia de engine/view --
so numeros e tabelas Lua, pra poder ser testado isolado (inclusive fora do
Cocos, ex: `lua DamageFormula.lua`) e depois plugado manualmente na tela de
batalha.

Todas as 9 variantes abaixo compartilham o mesmo "esqueleto" de calculo de
poder de ataque/defesa (P1/P2) e os mesmos multiplicadores globais de
config (coeficientes A-F e o piso "lvf"), extraidos por engenharia reversa
legitima do motor gacha estudado no projeto irmao. Nomenclatura 100% generica:
nao ha nome de personagem/franquia em lugar nenhum deste arquivo -- so
"attacker"/"defender"/stats numericos.

]]

local M = {}

-- ===========================================================================
-- Coeficientes globais de balanceamento (equivalente a fight_config.txt no
-- jogo original: frA..frF sao globais de servidor, nao por personagem/skill).
-- Valores default abaixo sao placeholders razoaveis para o self-test; no jogo
-- real esses numeros devem vir de um arquivo de config externo (nunca
-- hardcoded em definitivo -- ver convencao do projeto).
-- ===========================================================================
M.defaultConfig = {
    coefA = 0.5,   -- coeficiente de perfuracao de armadura (frA)
    coefB = 1.5,   -- coeficiente base de dano critico (frB)
    coefC = 0.01,  -- coeficiente de intensidade critica (frC)
    coefD = 0.5,   -- coeficiente base de reducao por bloqueio (frD)
    coefE = 0.01,  -- coeficiente de intensidade de bloqueio (frE)
    randomMin = 95,  -- frF1 -- fator aleatorio de dano, extremo inferior (/100)
    randomMax = 105, -- frF2 -- fator aleatorio de dano, extremo superior (/100)
    floorMin = 0.1,  -- lvf -- piso minimo aplicado a qualquer multiplicador "max(lvf, ...)"
}

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------

local function clampFloor(value, floorMin)
    return math.max(floorMin, value)
end

local function randomFactor(cfg, rng)
    -- FatorAleatorio = random(frF1,frF2)/100, tipicamente 0.95-1.05
    return (rng or math.random)(cfg.randomMin, cfg.randomMax) / 100
end

-- Poder de ataque efetivo (P1) e poder de defesa efetivo (P2), conforme
-- fórmula-mae documentada na secao 6. Ambos atacante e defensor recebem um
-- conjunto pequeno de campos "externos"/percentuais alem dos stats base,
-- porque o motor original separa stat base de bonus de equipamento/buff.
local function computeAttackPower(attacker)
    -- P1 = Ataque_base - ReducaoAtaque + AtaquePainelExterno * (%AumentoAtaque - %ReducaoAtaque)
    local baseAtk = attacker.atk or 0
    local atkReduction = attacker.atkReduction or 0
    local externalAtk = attacker.externalAtk or 0
    local atkIncreasePct = attacker.atkIncreasePct or 0
    local atkDecreasePct = attacker.atkDecreasePct or 0
    return baseAtk - atkReduction + externalAtk * (atkIncreasePct - atkDecreasePct)
end

local function computeDefensePower(defender)
    -- P2 = Defesa_base - ReducaoDefesa + DefesaPainelExterno * (%AumentoDefesa - %ReducaoDefesa)
    local baseDef = defender.def or 0
    local defReduction = defender.defReduction or 0
    local externalDef = defender.externalDef or 0
    local defIncreasePct = defender.defIncreasePct or 0
    local defDecreasePct = defender.defDecreasePct or 0
    return baseDef - defReduction + externalDef * (defIncreasePct - defDecreasePct)
end

-- Dano-base do esqueleto P1-P14, compartilhado pelas variantes que usam a
-- formula-mae (comum, especial, mini-skill).
--
-- CORRECAO (auditoria): o codigo antigo escolhia entre o piso de perfuracao
-- (P1 * coefA) e o dano da skill comparando o piso com `p1 - p2`, que e o dano
-- da skill so quando skillRatioPct == 100. Com um ratio maior (ultimate usa
-- 220-308%) contra um alvo de defesa alta, a condicao dava verdadeira e o golpe
-- caia no piso mesmo quando a formula da skill entregaria muito mais -- ex.:
-- p1=1000, p2=600, ratio=300% dava 500 em vez de 2400, o mesmo dano de um
-- ataque basico. A semantica pretendida (e o comportamento identico no caso
-- ratio=100 do original) e simplesmente pegar o MAIOR dos dois.
local function baseDamageFor(p1, p2, skillRatioPct, cfg)
    local floorDamage = p1 * cfg.coefA
    local skillDamage = p1 * (skillRatioPct / 100) - p2
    return math.max(floorDamage, skillDamage)
end

-- Aplica os dois multiplicadores globais de bonus/reducao de dano + vantagem
-- de tipo + fator aleatorio. Reaproveitado por toda variante que usa o
-- esqueleto P1-P14 completo (comum, especial, mini-skill).
local function applyGlobalMultipliers(baseDamage, mods, cfg)
    mods = mods or {}
    local m1 = clampFloor(
        1 + (mods.damageBonusPct or 0) - (mods.damageReductionPct or 0) - (mods.directDamageReductionPct or 0),
        cfg.floorMin)
    local m2 = clampFloor(
        1 + (mods.typeAdvantageBonusPct or 0) - (mods.typeAdvantageReductionPct or 0) + (mods.damageIncreasePct or 0),
        cfg.floorMin)
    return baseDamage * m1 * m2 * randomFactor(cfg, mods.random)
end

local function applyCritical(damage, isCritical, mods, cfg)
    if not isCritical then return damage end
    mods = mods or {}
    local critIntensity = mods.critIntensity or 0
    local critBonusPct = mods.critDamageBonusPct or 0
    local critReductionPct = mods.critDamageReductionPct or 0
    return damage * (1 + (cfg.coefB + critIntensity * cfg.coefC) * (1 + critBonusPct - critReductionPct))
end

local function applyBlock(damage, isBlocked, mods, cfg)
    if not isBlocked then return damage end
    mods = mods or {}
    local blockIntensity = mods.blockIntensity or 0
    return damage * clampFloor(1 - cfg.coefD - blockIntensity * cfg.coefE, cfg.floorMin)
end

-- ===========================================================================
-- 1) Dano comum (fórmula-mae) -- secao 6, FightUtil.computeCommonDamage
-- ===========================================================================
-- skillRatioPct: "%Habilidade" (0-100+), multiplicador de dano da skill usada.
-- mods: tabela opcional com os campos de bonus/reducao percentuais (ver
--       applyGlobalMultipliers/applyCritical/applyBlock acima).
function M.computeCommonDamage(attacker, defender, skillRatioPct, mods, isCritical, isBlocked, cfg)
    cfg = cfg or M.defaultConfig
    local p1 = computeAttackPower(attacker)
    local p2 = computeDefensePower(defender)
    local baseDamage = baseDamageFor(p1, p2, skillRatioPct, cfg)

    local finalDamage = applyGlobalMultipliers(baseDamage, mods, cfg)
    finalDamage = applyCritical(finalDamage, isCritical, mods, cfg)
    finalDamage = applyBlock(finalDamage, isBlocked, mods, cfg)

    return math.floor(finalDamage)
end

-- ===========================================================================
-- 2) Dano especial / ultimate (gasto de pontos de furia) -- secao 6.1,
--    FightUtil.computeSpecialDamage (linha 1780 no original)
-- ===========================================================================
-- BUG DO ORIGINAL (documentado na sessao de engenharia reversa): o jogo
-- calcula "%Habilidade" como random(min,min) -- min e max do range sao o
-- MESMO valor, ou seja a "rolagem" e falsa, sempre cai no minimo. Aqui
-- corrigimos para uma rolagem real random(min,max), preservando a interface
-- (skillRatioMin/skillRatioMax) para quem quiser fixar min==max de proposito
-- (ainda funciona, so deixa de ser Silenciosamente quebrado por acidente).
function M.computeSpecialDamage(attacker, defender, skillRatioMin, skillRatioMax, rageCost, mods, isCritical, isBlocked, cfg)
    cfg = cfg or M.defaultConfig
    skillRatioMax = skillRatioMax or skillRatioMin

    local p1 = computeAttackPower(attacker)
    local p2 = computeDefensePower(defender)

    -- corrigido: rolagem real entre min e max (original tinha min==max hardcoded)
    local skillRatioPct = skillRatioMin
    if skillRatioMax > skillRatioMin then
        skillRatioPct = skillRatioMin + math.random() * (skillRatioMax - skillRatioMin)
    end

    local baseDamage = baseDamageFor(p1, p2, skillRatioPct, cfg)

    local finalDamage = applyGlobalMultipliers(baseDamage, mods, cfg)
    finalDamage = applyCritical(finalDamage, isCritical, mods, cfg)
    finalDamage = applyBlock(finalDamage, isBlocked, mods, cfg)

    return math.floor(finalDamage), rageCost or 0
end

-- ===========================================================================
-- 3) Dreno de pontos de habilidade (SP) -- secao 6.1, computeDamageSkillPoint
-- ===========================================================================
-- Nao ha dano numerico de HP aqui -- so reduz o SP do alvo. skillPointInfluence
-- pode ser um numero fixo ou uma tabela {min, max} pra rolagem.
function M.computeSkillPointDrain(defender, skillPointInfluence)
    local drained
    if type(skillPointInfluence) == "table" then
        local min, max = skillPointInfluence[1], skillPointInfluence[2]
        drained = min + math.random() * (max - min)
    else
        drained = skillPointInfluence
    end
    local currentSp = defender.sp or 0
    return math.max(0, currentSp - drained)
end

-- ===========================================================================
-- 4) Escudo / invulnerabilidade total temporaria -- secao 6.1, computeLessenDamage
-- ===========================================================================
-- No original isso so seta uma flag (isNoDamage) checada no topo de toda
-- funcao de dano do arquivo. Replicamos a mesma semantica: retorna o estado
-- resultante do defensor (para o caller aplicar), e uma funcao auxiliar pra
-- qualquer outra formula deste modulo consultar antes de calcular dano.
function M.computeLessenDamage(defender, durationRounds)
    defender.isNoDamage = true
    defender.noDamageRoundsLeft = durationRounds or 1
    return defender
end

-- Gate universal: toda variante de dano acima deveria checar isso primeiro
-- no fluxo real do jogo (assim como no original). Deixado explicito e
-- separado para nao esconder a regra dentro de cada funcao de dano.
function M.isImmuneToDamage(defender)
    return defender.isNoDamage == true
end

-- ===========================================================================
-- 5) Buff/debuff percentual de dano -- secao 6.1, computeAddDamage
-- ===========================================================================
-- BUG DO ORIGINAL: a funcao usava o indice effectArray[4] pra checar "falhou"
-- (miss/resist), enquanto quase toda outra funcao do arquivo usa o indice
-- padrao [3] pra essa mesma checagem -- inconsistencia entre funcoes irmas,
-- quase certamente um copy-paste errado em uma delas. Aqui usamos uma chave
-- nomeada (`effect.failed`) em vez de indice magico de array, o que elimina
-- a classe inteira desse bug (nao ha "indice certo vs errado" pra confundir).
function M.computeAddDamage(effect)
    if effect.failed then
        return 0
    end
    -- effectValue = valorAleatorio * 100 (percentual, ex 0.15 -> 15)
    local roll
    if type(effect.range) == "table" then
        local min, max = effect.range[1], effect.range[2]
        roll = min + math.random() * (max - min)
    else
        roll = effect.range or 0
    end
    return roll * 100
end

-- ===========================================================================
-- 6) Dano em respingo / cadeia -- secao 6.1, computeReanaAttackDamage
-- ===========================================================================
-- DanoRespingo = ultimoDanoCausado(travado) * taxaAleatoria
-- lastLockedDamage e o dano do golpe anterior (ja resolvido, "travado" --
-- nao recalcula a formula-mae do zero).
function M.computeSplashDamage(lastLockedDamage, splashRateMin, splashRateMax)
    splashRateMax = splashRateMax or splashRateMin
    local rate = splashRateMin
    if splashRateMax > splashRateMin then
        rate = splashRateMin + math.random() * (splashRateMax - splashRateMin)
    end
    return math.floor(lastLockedDamage * rate)
end

-- ===========================================================================
-- 7) Mini-skill / habilidade auxiliar -- secao 6.1, computeNormalSkillDamage
-- ===========================================================================
-- Mesmo esqueleto P1-P14, mas SEM critico nem bloqueio (o original marca
-- isso explicitamente como "nao tratado" em comentario). Termo exclusivo:
-- multiplicador extra (1 + extraDamageBonusPct) sobre o bonus de dano geral.
function M.computeNormalSkillDamage(attacker, defender, skillRatioPct, extraDamageBonusPct, mods, cfg)
    cfg = cfg or M.defaultConfig
    local p1 = computeAttackPower(attacker)
    local p2 = computeDefensePower(defender)
    local baseDamage = baseDamageFor(p1, p2, skillRatioPct, cfg)

    baseDamage = baseDamage * (1 + (extraDamageBonusPct or 0))

    local finalDamage = applyGlobalMultipliers(baseDamage, mods, cfg)
    -- sem critico, sem bloqueio -- fiel ao original
    return math.floor(finalDamage)
end

-- ===========================================================================
-- 8) Reflexao de dano (contra-ataque passivo) -- secao 6.1, computeDamageRebound
-- ===========================================================================
-- Nao recalcula nada: e um acumulador incrementado a cada golpe sofrido.
-- accumulatedRebound e o valor acumulado ate agora (0 na primeira chamada);
-- retorna o novo total acumulado.
function M.computeDamageRebound(accumulatedRebound, incomingDamage, reboundRate)
    accumulatedRebound = accumulatedRebound or 0
    return accumulatedRebound + (incomingDamage * reboundRate)
end

-- ===========================================================================
-- 9) Queimadura por % de vida maxima, com teto -- secao 6.1,
--    computeFiringDamageUpperLimit
-- ===========================================================================
-- DanoPorTurno = min(vidaMaximaAlvo * percentual, ataqueDoLancador * 0.4)
-- O teto de 40% do ataque do lancador evita que DoT percentual escale sem
-- limite contra alvos de vida muito alta -- numero de balanceamento direto,
-- preservado tal como documentado.
local BURN_ATTACKER_CAP_RATIO = 0.4

function M.computeBurnDamage(attacker, defender, hpPercentPerTurn)
    local uncapped = (defender.maxHp or 0) * hpPercentPerTurn
    local cap = (attacker.atk or 0) * BURN_ATTACKER_CAP_RATIO
    return math.floor(math.min(uncapped, cap))
end

-- ===========================================================================
-- Self-test -- roda alguns calculos de exemplo e imprime via print().
-- Chame M.selfTest() manualmente, ou rode este arquivo direto num
-- interpretador Lua (bloco abaixo so executa se o arquivo for o "main").
-- ===========================================================================
function M.selfTest()
    math.randomseed(42)

    print("== DamageFormula selfTest ==")

    local attacker = { atk = 500, externalAtk = 100, atkIncreasePct = 0.2, def = 200, hp = 3000, maxHp = 3000, sp = 2, critRate = 0.25 }
    local defender  = { atk = 300, def = 250, externalDef = 50, defIncreasePct = 0.1, hp = 2500, maxHp = 2500, sp = 3 }

    local common = M.computeCommonDamage(attacker, defender, 120, { damageBonusPct = 0.1 }, false, false)
    print(string.format("computeCommonDamage (sem crit/bloqueio): %d", common))

    local commonCrit = M.computeCommonDamage(attacker, defender, 120, { damageBonusPct = 0.1, critIntensity = 5 }, true, false)
    print(string.format("computeCommonDamage (com critico): %d", commonCrit))

    local special, rageSpent = M.computeSpecialDamage(attacker, defender, 150, 180, 100, { critIntensity = 3 }, true, false)
    print(string.format("computeSpecialDamage (range 150-180 corrigido): %d (custo raiva: %d)", special, rageSpent))

    local newSp = M.computeSkillPointDrain(defender, { 1, 2 })
    print(string.format("computeSkillPointDrain: SP do alvo %d -> %.2f", defender.sp, newSp))

    M.computeLessenDamage(defender, 2)
    print(string.format("computeLessenDamage: defender.isNoDamage=%s, isImmuneToDamage=%s",
        tostring(defender.isNoDamage), tostring(M.isImmuneToDamage(defender))))
    defender.isNoDamage = nil -- reset pro resto do teste

    local addDmg = M.computeAddDamage({ range = { 0.1, 0.3 } })
    print(string.format("computeAddDamage (buff percentual, sem 'failed'): %.2f%%", addDmg))
    local addDmgFailed = M.computeAddDamage({ range = { 0.1, 0.3 }, failed = true })
    print(string.format("computeAddDamage (failed=true): %.2f%%", addDmgFailed))

    local splash = M.computeSplashDamage(common, 0.3, 0.5)
    print(string.format("computeSplashDamage (baseado no dano comum travado=%d): %d", common, splash))

    local miniSkill = M.computeNormalSkillDamage(attacker, defender, 80, 0.15, { damageBonusPct = 0.05 })
    print(string.format("computeNormalSkillDamage (sem crit/bloqueio): %d", miniSkill))

    local rebound = M.computeDamageRebound(0, common, 0.1)
    rebound = M.computeDamageRebound(rebound, miniSkill, 0.1)
    print(string.format("computeDamageRebound (acumulado apos 2 golpes): %.2f", rebound))

    local burn = M.computeBurnDamage(attacker, defender, 0.05)
    print(string.format("computeBurnDamage (5%% da vida max do alvo, com teto de 40%% do atk do atacante): %d", burn))

    print("== selfTest concluido ==")
end

if not cc and (arg or _G.arg == nil) then
    -- Fora do runtime Cocos (ex: `lua DamageFormula.lua` puro): roda o
    -- self-test automaticamente. Dentro do jogo, `cc` sempre existe como
    -- global do binding do Cocos2d-x, entao este bloco fica inerte.
    M.selfTest()
end

return M
