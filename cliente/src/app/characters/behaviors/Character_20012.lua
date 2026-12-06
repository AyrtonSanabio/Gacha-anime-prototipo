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
M["after_hit_4"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local sk=ctx.sk
    local event=ctx.event
    local Effects=ctx.Effects
    local combat=ctx.combat
    if sk.cityBoost and attacker.id == 20012 then
        if not active(attacker, "cityBoost") then
            local ganho = math.floor((attacker.maxHp or 0) * .10)
            attacker.special.cityHpBonus = ganho
            attacker.maxHp = (attacker.maxHp or 0) + ganho
            Health.set(attacker, (attacker.hp or 0) + ganho)
        end
        effect(attacker, "cityBoost", true, 2)
    end
end
M["turn_8"]=function(ctx)
    local unit=ctx.unit
    local automaticDamage=ctx.automaticDamage
    if unit.id == 20012 and unit.special and unit.special.cityHpBonus
            and not active(unit, "cityBoost") then
        local ganho = unit.special.cityHpBonus
        unit.special.cityHpBonus = nil
        unit.maxHp = math.max(1, (unit.maxHp or 1) - ganho)
        Health.set(unit, math.max(1, math.min(unit.hp or 1, unit.maxHp)))
    end
end
M.traits = { debtCollector = true }
return M
