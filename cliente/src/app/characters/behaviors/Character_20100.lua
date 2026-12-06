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
M["turn_5"]=function(ctx)
    local unit=ctx.unit
    local automaticDamage=ctx.automaticDamage
    if unit.id == 20100 and unit.hp / unit.maxHp <= .50 then
        Health.set(unit, math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .10)))
    end
end

M["outgoingPrimary_1"] = function(ctx)
    local attacker = ctx.attacker
    local target = ctx.target
    local mult = ctx.mult
    local function apply()
        if true then
            mult = mult * (attacker.hp / attacker.maxHp > .50 and 1.30 or 1)
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    return result, extra
end

M.traits = { healthyFinisher = true }
return M
