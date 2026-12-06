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
M["deathRule_1"] = function(ctx)
    local unit = ctx.unit
    local function apply()
        if true then
            unit.special.cheatedDeath = true
                                Health.set(unit, 1)
        end
    end
    local result, extra = apply()
    return result, extra
end

M.traits = { deathUlt = true }
M.rowRule="back"
return M
