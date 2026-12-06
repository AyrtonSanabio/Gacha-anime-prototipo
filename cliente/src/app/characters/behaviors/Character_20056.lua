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
M["incomingArmor_7"] = function(ctx)
    local target = ctx.target
    local attacker = ctx.attacker
    local action = ctx.action
    local actionToken = ctx.actionToken
    local mult = ctx.mult
    local function apply()
        if action ~= "dot" and action ~= "counter" then
            mult = mult * 1.20
                    actionToken = actionToken or {}
                    if attacker and attacker.hp > 0 and not actionToken._wetThorns then
                        actionToken._wetThorns = true
                        Health.set(attacker, math.max(0, attacker.hp - math.floor((target.atk or 0) * .40)))
                    end
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    ctx.actionToken = actionToken
    return result, extra
end

M["splitDamage_2"] = function(ctx)
    local target = ctx.target
    local raw = ctx.raw
    local function apply()
        if raw > 0 then
            target.special = target.special or {}
                    target.special.soakedDamage = (target.special.soakedDamage or 0) + raw
        end
    end
    local result, extra = apply()
    return result, extra
end

M.traits = { soakedRetaliation = true }
return M
