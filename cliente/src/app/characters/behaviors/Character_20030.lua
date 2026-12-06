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
M["incoming_6"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local unstoppable=ctx.unstoppable
    if not unstoppable and target.id == 20030 and attacker.id ~= 20099 then
        local chance = .50 + stackValue(target, "dodges") * .01
        if BattleRandom.draw(battle) < chance then
            addStack(target, "dodges", 1)
            target.special.dodgedRecently = true
            addSp(target, 15)
            return { prevented = true, reason = "instinto" }
        end
    end
end

M["splitDamage_1"] = function(ctx)
    local target = ctx.target
    local raw = ctx.raw
    local function apply()
        if raw > math.floor((target.maxHp or 1) * .40) then
            target.special = target.special or {}
                    addStack(target, "dodges", 1)
                    target.special.dodgedRecently = true
                    addSp(target, 15)
                    return { targetDamage = 0, dodged = true, reason = "instinto" }
        end
    end
    local result, extra = apply()
    return result, extra
end

M.traits = { ultraInstinct = true }
return M
