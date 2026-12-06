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
M["outgoingPrimary_4"] = function(ctx)
    local target = ctx.target
    local mult = ctx.mult
    local function apply()
        if active(target, "soaked") then
            mult = mult * 1.30
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    return result, extra
end

M.traits = { soakedDamage = true }
return M
