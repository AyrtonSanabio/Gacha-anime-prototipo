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
M["effectWard_2"] = function(ctx)
    local target = ctx.target
    local key = ctx.key
    local opts = ctx.opts
    local function apply()
        if (active(target, "guardianWall") or active(target, "guardianFortress"))
            and (key == "stun" or key == "silence" or key == "control") then
            return "__blocked", opts
        end
    end
    local result, extra = apply()
    return result, extra
end

M.traits = { fortress = true }
return M
