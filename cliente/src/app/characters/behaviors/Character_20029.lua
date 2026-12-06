local Health = require("app.logic.BattleHealth")
local KitUtils = require("app.characters.CharacterKitUtils")
local U = KitUtils
local BattleRandom = require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack = U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield,removeNegatives = U.stackValue,U.applyShield,U.removeNegatives
local alive,lowest,fallenEnemies = U.alive,U.lowest,U.fallenEnemies
local function bluePressure(unit)
    local state=unit.special and unit.special.bluePressure
    return state and state.value or 0
end
local M={}
M["initialize_16"]=function(ctx)
    local battle=ctx.battle
    local unit=ctx.unit
    local custom=ctx.custom
    if unit.id == 20029 then
        -- Lenda dos Saiyajins: comeca 15% mais fraco, fora de forma
        unit.special.ssjBaseAtk = unit.atk or 0
        unit.atk = math.floor((unit.atk or 0) * 1)
    end
end
M["after_hit_3"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local sk=ctx.sk
    local event=ctx.event
    local Effects=ctx.Effects
    local combat=ctx.combat
    if sk.ssjTrigger and attacker.id == 20029 and target and target.hp > 0 then
        if not active(attacker, "ssjForm") and not active(attacker, "exhausted") then
            effect(attacker, "ssjForm", true, 99)
            attacker.special.ssjRounds = 0
            attacker.special.ssjBaseCrit = attacker.special.ssjBaseCrit or attacker.critRate
            attacker.critRate = 1.0
            local extra = combat.strike(attacker, target, sk.ratio or 335, sk.magic,
                { battle = battle, action = action, actionToken = event })
            event.hits[#event.hits + 1] = extra
            event.damage = (event.damage or 0) + (extra.damage or 0)
            event.ssjBurst = true
        end
    end
end
M["after_hit_7"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local sk=ctx.sk
    local event=ctx.event
    local Effects=ctx.Effects
    local combat=ctx.combat
    local dealt=ctx.dealt
    if attacker.id == 20029 and active(attacker, "ssjForm") and dealt > 0 then
        Health.set(attacker, math.min(attacker.maxHp, attacker.hp + math.floor(dealt * .05)))
    end
end
M["turn_10"]=function(ctx)
    local unit=ctx.unit
    local automaticDamage=ctx.automaticDamage
    if unit.id == 20029 then
        if active(unit, "ssjForm") then
            -- Custo escalonado: 8%, 16%, 32%, 64%. Os primeiros turnos sao
            -- baratos e a janela existe de verdade; o fim e insustentavel.
            local rodadas = (unit.special.ssjRounds or 0) + 1
            unit.special.ssjRounds = rodadas
            local custo = .08 * (2 ^ (rodadas - 1))
            Health.set(unit, math.max(1, unit.hp - math.floor(unit.maxHp * custo)))
            if rodadas >= 4 then
                -- Exaustao: volta a forma base, perde a acao seguinte e recupera
                -- apenas parte da vida.
                unit.special.ssjForm = nil
                unit.special.ssjRounds = 0
                unit.critRate = unit.special.ssjBaseCrit or .05
                -- duracao 2: o proprio tickUnit decrementa logo abaixo, entao 1 se
                -- cancelaria no mesmo instante. beforeAction limpa o restante.
                effect(unit, "exhausted", true, 2)
                Health.set(unit, math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .25)))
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

M["outgoingPrimary_2"] = function(ctx)
    local attacker = ctx.attacker
    local mult = ctx.mult
    local function apply()
        if active(attacker, "ssjForm") then
            mult = mult * 4.0
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    return result, extra
end

M.traits = { superSaiyan = true }
return M
