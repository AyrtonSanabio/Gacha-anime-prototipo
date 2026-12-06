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
M["incoming_1"]=function(ctx)
    local battle=ctx.battle
    local attacker=ctx.attacker
    local target=ctx.target
    local action=ctx.action
    local unstoppable=ctx.unstoppable
    if not unstoppable and target.id == 20095 and stackValue(target, "clones") > 0 then
        addStack(target, "clones", -1)
        return { prevented = true, reason = "clone" }
    end
end
M["turn_9"]=function(ctx)
    local unit=ctx.unit
    local automaticDamage=ctx.automaticDamage
    if unit.id == 20095 and unit.hp > 0 then
        local atual = stackValue(unit, "clones")
        if atual < 3 then addStack(unit, "clones", 1) end
    end
end
return M
