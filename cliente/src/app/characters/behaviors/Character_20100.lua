local U=require("app.characters.CharacterKitUtils")
local BattleRandom=require("app.logic.BattleRandom")
local active,effect,addSp,addStack,clearStack=U.active,U.effect,U.addSp,U.addStack,U.clearStack
local stackValue,applyShield=U.stackValue,U.applyShield
local M={}
M["turn_5"]=function(ctx)
    local unit=ctx.unit
    local automaticDamage=ctx.automaticDamage
    if unit.id == 20100 and unit.hp / unit.maxHp <= .50 then
        unit.hp = math.min(unit.maxHp, unit.hp + math.floor(unit.maxHp * .10))
    end
end
return M
