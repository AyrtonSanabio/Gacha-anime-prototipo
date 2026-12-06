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
M["incoming_5"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local unstoppable=ctx.unstoppable
    if not unstoppable and target.id == 20036 and not (target.special or {}).visionUsed then
        target.special = target.special or {}
        target.special.visionUsed = true
        target.special.dodgedRecently = true
        addStack(target, "visions", 1)
        Health.set(target, math.min(target.maxHp, target.hp + math.floor(target.maxHp * .05)))
        return { prevented = true, reason = "presciencia" }
    end
end
M["turn_3"]=function(ctx)
    local unit=ctx.unit
    local automaticDamage=ctx.automaticDamage
    if unit.id == 20036 then unit.special.visionUsed = nil end

end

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

M.traits = { venomOnDeath = true }
return M
