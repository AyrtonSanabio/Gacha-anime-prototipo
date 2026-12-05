local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["turn_4"]=function(ctx)
    local unit=ctx.unit
    local automaticDamage=ctx.automaticDamage
    if unit.id == 20035 then
        unit.hp = math.max(1, unit.hp - math.floor(unit.maxHp * .06))  -- doenca terminal
    end
end
return M
