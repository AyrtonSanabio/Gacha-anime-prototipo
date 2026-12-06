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
M["hitSequence_1"] = function(ctx)
    local attacker = ctx.attacker
    local action = ctx.action
    local ratios = ctx.ratios
    local comExtras = ctx.comExtras
    local function apply()
        if action == "basic" then
            local perdido = 1 - (attacker.hp / math.max(1, attacker.maxHp))
                    ratios = comExtras(ratios, math.min(3, math.floor(perdido / .25)), 35)
        end
    end
    local result, extra = apply()
    ctx.ratios = ratios
    return result, extra
end

M.traits = { missingHpHits = true }
return M
