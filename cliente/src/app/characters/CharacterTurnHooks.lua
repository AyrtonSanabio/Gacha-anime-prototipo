-- Ganchos por unidade: custos, regeneracao, transformacoes e expiracao.
-- Dano indireto usa o callback do executor para preservar autoria/relatorio.
local M = {}
local Utils = require("app.characters.CharacterKitUtils")
local active, effect = Utils.active, Utils.effect
local stackValue, addStack = Utils.stackValue, Utils.addStack

local function tickNewKits(unit, automaticDamage)
    if unit.hp <= 0 then return end
    unit.special = unit.special or {}
    unit.special.healedThisRound = nil
    unit.special.knockedLast = nil
    unit.special.wardUsed = nil
    unit.special.debtPaidThisAction = nil
    if unit.id == 20131 then unit.special.infinityUsed = 0 end
    if unit.id == 20037 then unit.special.lightUsed = nil end
    if unit.id == 20036 then unit.special.visionUsed = nil end

    -- Santuario Malevolente: o dominio corta sozinho, toda rodada, sem acao.
    -- 20% da vida maxima, direto -- nao passa pela formula de defesa nem por
    -- escudo, que e o ponto do dominio "sem barreira".
    local shrine = active(unit, "shrine")
    if shrine then
        automaticDamage(unit, unit.maxHp * .20, 1, shrine.source, "shrine")
    end
    -- Licao de Casa: quem age sem ter estudado, paga na hora de responder.
    local homework = active(unit, "homework")
    if homework then
        automaticDamage(unit, unit.maxHp * .04, 1, homework.source, "homework")
    end

    -- Gojo Onsen: Temperatura queima e o dono se cura de parte
    local temp = stackValue(unit, "temperature")
    if temp > 0 then
        local burn = math.floor(unit.maxHp * .010 * temp)
        local temperature = active(unit, "temperature")
        automaticDamage(unit, burn, 1, temperature and temperature.source, "temperature")
        local battle = unit._battle
        if battle then
            local foes = unit.team == "player" and battle.enemy or battle.player
            for _, foe in ipairs(foes) do
                if foe.id == 20025 and foe.hp > 0 then
                    foe.hp = math.min(foe.maxHp, foe.hp + math.floor(burn * .05)); break
                end
            end
        end
    end
    -- Itachi: Chamas Negras dobram a cada rodada e nao saem
    local flames = stackValue(unit, "amaterasu")
    if flames > 0 then
        local mult = unit.special.amaterasuMult or 1
        local amaterasu = active(unit, "amaterasu")
        automaticDamage(unit, unit.maxHp * .04 * flames * mult, 1,
            amaterasu and amaterasu.source, "amaterasu")
        unit.special.amaterasuMult = math.min(16, mult * 2)
    end
    if unit.id == 20035 then
        unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * .06))  -- doenca terminal
    end
    if unit.id == 20100 and unit.hp / unit.maxHp <= .50 then
        unit.hp = math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .10))
    end
    -- Comeco da Jornada: tres acoes acendem o Gear Second por 2 rodadas. Dentro
    -- dele cada acao sai dobrada e cobra 5% da vida (o custo esta no calculo dos
    -- golpes, junto com os cortes extras do Zoro Pre-Timeskip).
    if unit.id == 20043 and unit.hp > 0 then
        unit.special.gearCount = (unit.special.gearCount or 0) + 1
        if unit.special.gearCount >= 3 and not active(unit, "gear2") then
            unit.special.gearCount = 0
            effect(unit, "gear2", true, 4)
        end
    end
    -- Bastao Climatico: o clima gira por rodada e da identidade a um kit que
    -- se descrevia como "propositalmente simples" e morria em 53% das batalhas
    -- antes da rodada 3.
    if unit.id == 29 and unit.hp > 0 and unit._battle then
        local rodada = unit._battle.round or 1
        if unit.special.climaRodada ~= rodada then
            unit.special.climaRodada = rodada
            local aliados = unit.team == "player" and unit._battle.player or unit._battle.enemy
            local clima = ((rodada - 1) % 3) + 1
            for _, a in ipairs(aliados) do
                if a.hp > 0 then
                    if clima == 1 then
                        a.hp = math.min(a.maxHp, a.hp + math.floor(a.maxHp * .04))
                    elseif clima == 2 then
                        effect(a, "dodgeNext", .35, 1)
                    else
                        effect(a, "crit", .15, 1)
                    end
                end
            end
        end
    end
    -- Bateria da Tripulacao: cada aliado que AGE enquanto o desfile esta ativo
    -- soma 5% ao proprio buff. E a primeira mecanica do jogo em que a escolha de
    -- companheiros muda o resultado -- ate aqui o combate era estritamente
    -- aditivo e nenhuma dupla rendia mais junta.
    if unit.hp > 0 and unit._battle then
        local aliados = unit.team == "player" and unit._battle.player or unit._battle.enemy
        local temDesfile = false
        for _, a in ipairs(aliados) do
            if a.id == 20047 and a.hp > 0 then temDesfile = true; break end
        end
        if temDesfile then
            for _, a in ipairs(aliados) do
                local buff = active(a, "damageBuff")
                if buff then buff.value = math.min(1.0, (buff.value or 0) + .05) end
            end
        end
    end
    -- Kage Bunshin: cada acao soma 1 Clone, ate 3. O clone e um numero, nao uma
    -- unidade em campo -- ao receber um golpe, um clone e gasto e o golpe some.
    -- a vida inflada do Acordo volta quando o efeito cai
    if unit.id == 20012 and unit.special and unit.special.cityHpBonus
            and not active(unit, "cityBoost") then
        local ganho = unit.special.cityHpBonus
        unit.special.cityHpBonus = nil
        unit.maxHp = math.max(1, (unit.maxHp or 1) - ganho)
        unit.hp = math.max(1, math.min(unit.hp or 1, unit.maxHp))
    end
    if unit.id == 20095 and unit.hp > 0 then
        local atual = stackValue(unit, "clones")
        if atual < 3 then addStack(unit, "clones", 1) end
    end
    if unit.id == 20029 then
        if active(unit, "ssjForm") then
            -- Custo escalonado: 8%, 16%, 32%, 64%. Os primeiros turnos sao
            -- baratos e a janela existe de verdade; o fim e insustentavel.
            local rodadas = (unit.special.ssjRounds or 0) + 1
            unit.special.ssjRounds = rodadas
            local custo = .08 * (2 ^ (rodadas - 1))
            unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * custo))
            if rodadas >= 4 then
                -- Exaustao: volta a forma base, perde a acao seguinte e recupera
                -- apenas parte da vida.
                unit.special.ssjForm = nil
                unit.special.ssjRounds = 0
                unit.critRate = unit.special.ssjBaseCrit or .05
                -- duracao 2: o proprio tickUnit decrementa logo abaixo, entao 1 se
                -- cancelaria no mesmo instante. beforeAction limpa o restante.
                effect(unit, "exhausted", true, 2)
                unit.hp = math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .25))
            end
        elseif not active(unit, "exhausted")
                and ((unit.sp or 0) >= math.floor((unit.maxSp or 100) * .60)
                     or unit.hp / unit.maxHp < .70) then
            effect(unit, "ssjForm", true, 99)
            unit.special.ssjRounds = 0
            unit.special.ssjBaseCrit = unit.special.ssjBaseCrit or unit.critRate
            unit.atk = math.floor((unit.special.ssjBaseAtk or unit.atk) * 1)
            unit.critRate = 1.0  -- transformado, todo golpe crita
        end
    end
end

function M.tick(unit, automaticDamage)
    tickNewKits(unit, automaticDamage)
    local fortress = active(unit, "guardianFortress")
    if fortress and fortress.turns == 1 then
        unit.hp = math.min(unit.maxHp, unit.hp + math.floor((fortress.damageReceived or 0) * .30))
        unit._shield = math.max(unit._shield or 0, math.floor(unit.maxHp * .15))
        unit._shieldTurns = math.max(unit._shieldTurns or 0, 2)
    end
    for key, state in pairs(unit.special or {}) do
        if type(state) == "table" and state.turns then
            state.turns = state.turns - 1
            if state.turns <= 0 then unit.special[key] = nil end
        end
    end
end

return M
