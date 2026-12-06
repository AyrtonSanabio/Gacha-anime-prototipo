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
M["splitDamage_3"] = function(ctx)
    local target = ctx.target
    local raw = ctx.raw
    local meditating = ctx.meditating
    local function apply()
        if meditating and true then
            local value = meditating.value or .40
                    if value > 0 and value < 1 then
                        target.special.stored = (target.special.stored or 0) + math.floor(raw * value / (1 - value))
                    end
        end
    end
    local result, extra = apply()
    return result, extra
end

M.traits = { monkWard = true }
return M
