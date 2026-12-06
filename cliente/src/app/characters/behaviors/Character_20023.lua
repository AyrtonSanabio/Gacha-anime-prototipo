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
M["incomingArmor_10"] = function(ctx)
    local attacker = ctx.attacker
    local function apply()
        if attacker and attacker.hp > 0 then
            effect(attacker, "contract", true, 3)
        end
    end
    local result, extra = apply()
    return result, extra
end

M.traits = { contractSource = true }
return M
