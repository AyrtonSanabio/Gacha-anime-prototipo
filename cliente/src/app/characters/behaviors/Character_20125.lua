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
M["incomingArmor_2"] = function(ctx)
    local target = ctx.target
    local mult = ctx.mult
    local enemyCount = ctx.enemyCount
    local function apply()
        if target._battle then
            for _, unit in ipairs(target.team == "player" and target._battle.enemy or target._battle.player) do
                        if unit.hp > 0 then enemyCount = enemyCount + 1 end
                    end
                    mult = mult * math.max(.72, 1 - math.max(0, enemyCount - 1) * .03)
        end
    end
    local result, extra = apply()
    ctx.mult = mult
    ctx.enemyCount = enemyCount
    return result, extra
end

M.traits = { crowdDefense = true }
return M
