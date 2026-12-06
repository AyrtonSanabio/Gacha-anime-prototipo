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
M["outgoingPrimary_6"] = function(ctx)
    local attacker = ctx.attacker
    local mult = ctx.mult
    local function apply()
        if active(attacker, "sageMode") then
            mult = mult * 1.25
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    return result, extra
end

M["outgoingPrimary_7"] = function(ctx)
    local target = ctx.target
    local mult = ctx.mult
    local function apply()
        if true then
            mult = mult * ((target._shield or 0) > 0 and 1.35 or 1.12)
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    return result, extra
end

M["incomingArmor_11"] = function(ctx)
    local target = ctx.target
    local attacker = ctx.attacker
    local action = ctx.action
    local actionToken = ctx.actionToken
    local function apply()
        if active(target, "sageMode") and attacker and attacker.hp > 0
            and action ~= "counter" and action ~= "dot" then
            actionToken = actionToken or {}
                    if not actionToken._sageCounter then
                        actionToken._sageCounter = true
                        Health.set(attacker, math.max(0, attacker.hp - math.floor((target.atk or 0) * .80)))
                    end
        end
    end
    local result, extra = apply()
    ctx.actionToken = actionToken
    return result, extra
end

M.traits = { sage = true }
return M
