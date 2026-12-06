local Health = require("app.logic.BattleHealth")
local Behaviors=require("app.characters.CharacterBehaviorRegistry")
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
    Behaviors.dispatch("turn_1", unit, {unit=unit, automaticDamage=automaticDamage})
    Behaviors.dispatch("turn_2", unit, {unit=unit, automaticDamage=automaticDamage})
    Behaviors.dispatch("turn_3", unit, {unit=unit, automaticDamage=automaticDamage})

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
                if Behaviors.hasTrait(foe,"temperatureOwner") and foe.hp > 0 then
                    Health.set(foe, math.min(foe.maxHp, foe.hp + math.floor(burn * .05))); break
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
    Behaviors.dispatch("turn_4", unit, {unit=unit, automaticDamage=automaticDamage})
    Behaviors.dispatch("turn_5", unit, {unit=unit, automaticDamage=automaticDamage})
    -- Comeco da Jornada: tres acoes acendem o Gear Second por 2 rodadas. Dentro
    -- dele cada acao sai dobrada e cobra 5% da vida (o custo esta no calculo dos
    -- golpes, junto com os cortes extras do Zoro Pre-Timeskip).
    Behaviors.dispatch("turn_6", unit, {unit=unit, automaticDamage=automaticDamage})
    -- Bastao Climatico: o clima gira por rodada e da identidade a um kit que
    -- se descrevia como "propositalmente simples" e morria em 53% das batalhas
    -- antes da rodada 3.
    Behaviors.dispatch("turn_7", unit, {unit=unit, automaticDamage=automaticDamage})
    -- Bateria da Tripulacao: cada aliado que AGE enquanto o desfile esta ativo
    -- soma 5% ao proprio buff. E a primeira mecanica do jogo em que a escolha de
    -- companheiros muda o resultado -- ate aqui o combate era estritamente
    -- aditivo e nenhuma dupla rendia mais junta.
    if unit.hp > 0 and unit._battle then
        local aliados = unit.team == "player" and unit._battle.player or unit._battle.enemy
        local temDesfile = false
        for _, a in ipairs(aliados) do
            if Behaviors.hasTrait(a,"paradeSource") and a.hp > 0 then temDesfile = true; break end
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
    Behaviors.dispatch("turn_8", unit, {unit=unit, automaticDamage=automaticDamage})
    Behaviors.dispatch("turn_9", unit, {unit=unit, automaticDamage=automaticDamage})
    Behaviors.dispatch("turn_10", unit, {unit=unit, automaticDamage=automaticDamage})
end

function M.tick(unit, automaticDamage)
    Behaviors.dispatch("onTurn",unit,{unit=unit,automaticDamage=automaticDamage})
    tickNewKits(unit, automaticDamage)
    local fortress = active(unit, "guardianFortress")
    if fortress and fortress.turns == 1 then
        Health.set(unit, math.min(unit.maxHp, unit.hp + math.floor((fortress.damageReceived or 0) * .30)))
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
