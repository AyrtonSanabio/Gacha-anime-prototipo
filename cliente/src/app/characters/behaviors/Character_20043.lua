local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["turn_6"]=function(ctx)
    local unit=ctx.unit
    local automaticDamage=ctx.automaticDamage
    if unit.id == 20043 and unit.hp > 0 then
        unit.special.gearCount = (unit.special.gearCount or 0) + 1
        if unit.special.gearCount >= 3 and not active(unit, "gear2") then
            unit.special.gearCount = 0
            effect(unit, "gear2", true, 4)
        end
    end
end
return M
